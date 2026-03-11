#!/bin/zsh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ENV_FILE="${WIDGET_ENV_FILE:-$SCRIPT_DIR/.env}"

if [[ -f "$ENV_FILE" ]]; then
  set -a
  source "$ENV_FILE"
  set +a
fi

export LC_ALL=en_US.UTF-8

json_escape() {
  /usr/bin/python3 -c 'import json,sys; print(json.dumps(sys.stdin.read()))'
}

load_github_stats() {
  if [[ -z "${GITHUB_TOKEN:-}" || -z "${GITHUB_USERNAME:-}" ]]; then
    echo '{"count": null, "meta": "Missing configuration", "error": "GitHub 未配置：请在 .env 中填写 GITHUB_TOKEN 和 GITHUB_USERNAME。"}'
    return
  fi

  /usr/bin/python3 <<'PY'
import datetime
import json
import os
import sys
import urllib.request

username = os.environ["GITHUB_USERNAME"]
token = os.environ["GITHUB_TOKEN"]

now = datetime.datetime.now().astimezone()
start = now.replace(hour=0, minute=0, second=0, microsecond=0)
end = start + datetime.timedelta(days=1)

query = """
query($login: String!, $from: DateTime!, $to: DateTime!) {
  user(login: $login) {
    contributionsCollection(from: $from, to: $to) {
      contributionCalendar {
        totalContributions
      }
    }
  }
}
"""

payload = json.dumps(
    {
        "query": query,
        "variables": {
            "login": username,
            "from": start.isoformat(),
            "to": end.isoformat(),
        },
    }
).encode("utf-8")

request = urllib.request.Request(
    "https://api.github.com/graphql",
    data=payload,
    headers={
        "Authorization": f"Bearer {token}",
        "Content-Type": "application/json",
        "User-Agent": "desk-stats-widget",
    },
)

  try:
    with urllib.request.urlopen(request, timeout=15) as response:
        data = json.loads(response.read().decode("utf-8"))
except Exception as exc:
    print(json.dumps({"count": None, "meta": "Request failed", "error": f"GitHub 请求失败: {exc}"}))
    sys.exit(0)

if data.get("errors"):
    print(json.dumps({"count": None, "meta": "Request failed", "error": f"GitHub API 返回错误: {data['errors'][0].get('message', 'unknown')}"}))
    sys.exit(0)

calendar = data["data"]["user"]["contributionsCollection"]["contributionCalendar"]
print(
    json.dumps(
        {
            "count": calendar["totalContributions"],
            "meta": "Today contributions",
            "error": None,
        }
    )
)
PY
}

load_wakatime_stats() {
  if [[ -z "${WAKATIME_API_KEY:-}" ]]; then
    echo '{"text": "--", "seconds": null, "meta": "Missing configuration", "error": "WakaTime 未配置：请在 .env 中填写 WAKATIME_API_KEY。"}'
    return
  fi

  local basic_auth
  basic_auth="$(printf '%s' "$WAKATIME_API_KEY" | /usr/bin/base64)"

  local response
  if ! response="$(curl -fsS \
    -H "Authorization: Basic $basic_auth" \
    -H "User-Agent: desk-stats-widget" \
    "https://wakatime.com/api/v1/users/current/status_bar/today" 2>&1)"; then
    RESPONSE_ERROR="$response" /usr/bin/python3 -c 'import json,os; print(json.dumps({"text": "--", "seconds": None, "meta": "Request failed", "error": "WakaTime 请求失败：" + os.environ["RESPONSE_ERROR"]}))'
    return
  fi

  RESPONSE_JSON="$response" /usr/bin/python3 <<'PY'
import json
import os
import sys

try:
    payload = json.loads(os.environ["RESPONSE_JSON"])
except Exception as exc:
    print(json.dumps({"text": "--", "seconds": None, "meta": "Request failed", "error": f"WakaTime 返回解析失败: {exc}"}))
    sys.exit(0)

grand_total = payload.get("data", {}).get("grand_total", {})
print(
    json.dumps(
        {
            "text": grand_total.get("text") or "--",
            "seconds": grand_total.get("total_seconds"),
            "meta": "Today's coding time",
            "error": None,
        }
    )
)
PY
}

github_json="$(load_github_stats)"
wakatime_json="$(load_wakatime_stats)"

title="${WIDGET_TITLE:-Joye Daily Stats}"
updated_at="$(date '+%H:%M')"

ERRORS_JSON="$(
  GITHUB_JSON="$github_json" WAKATIME_JSON="$wakatime_json" /usr/bin/python3 <<'PY'
import json
import os

errors = []
for raw in (os.environ["GITHUB_JSON"], os.environ["WAKATIME_JSON"]):
    item = json.loads(raw)
    if item.get("error"):
        errors.append(item["error"])

print(json.dumps(errors))
PY
)"

TITLE_JSON="$(printf '%s' "$title" | json_escape)"
UPDATED_JSON="$(printf '更新于 %s' "$updated_at" | json_escape)"

cat <<EOF
{
  "ok": true,
  "title": $TITLE_JSON,
  "updated_at": $UPDATED_JSON,
  "items": [
    {
      "id": "wakatime",
      "label": "WakaTime",
      "value": $(printf '%s' "$wakatime_json" | /usr/bin/python3 -c 'import json,sys; print(json.dumps(json.load(sys.stdin)["text"]))'),
      "numeric_value": $(printf '%s' "$wakatime_json" | /usr/bin/python3 -c 'import json,sys; data=json.load(sys.stdin); print("null" if data["seconds"] is None else json.dumps(round(float(data["seconds"])/3600, 2)))'),
      "meta": $(printf '%s' "$wakatime_json" | /usr/bin/python3 -c 'import json,sys; print(json.dumps(json.load(sys.stdin)["meta"]))')
    },
    {
      "id": "github",
      "label": "GitHub",
      "value": $(printf '%s' "$github_json" | /usr/bin/python3 -c 'import json,sys; data=json.load(sys.stdin); print(json.dumps("--" if data["count"] is None else str(data["count"])))'),
      "numeric_value": $(printf '%s' "$github_json" | /usr/bin/python3 -c 'import json,sys; data=json.load(sys.stdin); print("null" if data["count"] is None else json.dumps(data["count"]))'),
      "meta": $(printf '%s' "$github_json" | /usr/bin/python3 -c 'import json,sys; print(json.dumps(json.load(sys.stdin)["meta"]))')
    }
  ],
  "errors": $ERRORS_JSON
}
EOF
