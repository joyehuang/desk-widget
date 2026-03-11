# macOS Desktop Stats Widget

这是一个给 [Übersicht](https://tracesof.net/uebersicht/) 用的桌面 widget，会在 mac 桌面上显示：

- WakaTime 今日 coding time
- GitHub 今日 contributions 次数

## 为什么选 Übersicht

原生 macOS WidgetKit 更适合通知中心和桌面小组件，但开发、签名、调试都更重。
如果你的目标是“快速做一个长期挂在桌面上的信息面板”，Übersicht 更直接：

- 用 HTML/CSS/JS 写
- 可以直接跑 shell 脚本
- 非常适合个人数据面板

## 文件结构

```text
desk-stats.widget/
  index.jsx
  fetch-stats.sh
  .env.example
```

## 使用方法

1. 安装 Übersicht。
2. 把整个仓库放进 Übersicht 的 widgets 目录，或者把 `desk-stats.widget` 拖进去。
3. 复制一份配置：

```bash
cp /Users/joye/Documents/code/weiget/desk-stats.widget/.env.example /Users/joye/Documents/code/weiget/desk-stats.widget/.env
```

4. 编辑 `.env`，填入：

- `GITHUB_USERNAME`
- `GITHUB_TOKEN`
- `WAKATIME_API_KEY`

## Token 说明

### GitHub

建议创建一个 Personal Access Token，用来请求 GraphQL API。

- 用途：读取你当天 contribution 数
- 如果你希望把 private contributions 也统计进去，通常还需要允许读取用户信息

### WakaTime

这里直接使用你的 WakaTime API Key，请只保存在本地 `.env` 里，不要提交到 git。

## 刷新频率

默认每 60 秒刷新一次。你可以修改 [index.jsx](/Users/joye/Documents/code/weiget/desk-stats.widget/index.jsx) 里的 `refreshFrequency`。

## 可扩展方向

你后面可以继续往这个 widget 里加：

- 今日 GitHub commit 数
- 当前 streak
- 今天做了多少 PR / review
- 今日待办
- 天气、日历、番茄钟
