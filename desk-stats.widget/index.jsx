export const refreshFrequency = 60 * 1000;

export const command = "bash ./desk-stats.widget/fetch-stats.sh";

export const className = `
  top: 48px;
  right: 36px;
  width: 320px;
  color: #f4efe6;
  font-family: "SF Pro Display", "PingFang SC", sans-serif;
`;

const parseOutput = (output) => {
  try {
    return JSON.parse(output);
  } catch (error) {
    return {
      ok: false,
      title: "Desk Stats",
      updated_at: "",
      items: [],
      errors: ["Widget 返回了无效 JSON。"],
    };
  }
};

const statusTone = (value, fallback) => {
  if (typeof value === "number") {
    return value > 0 ? "#f6c177" : fallback;
  }

  return fallback;
};

export const render = ({ output, error }) => {
  if (error) {
    return <div style={styles.error}>脚本执行失败：{String(error)}</div>;
  }

  const data = parseOutput(output);

  return (
    <div style={styles.shell}>
      <div style={styles.header}>
        <div>
          <div style={styles.eyebrow}>Desktop Widget</div>
          <div style={styles.title}>{data.title || "Desk Stats"}</div>
        </div>
        <div style={styles.updated}>{data.updated_at || ""}</div>
      </div>

      <div style={styles.cardGrid}>
        {(data.items || []).map((item) => (
          <div key={item.id} style={styles.card}>
            <div style={styles.cardLabel}>{item.label}</div>
            <div
              style={{
                ...styles.cardValue,
                color: statusTone(item.numeric_value, "#fff7ec"),
              }}
            >
              {item.value}
            </div>
            <div style={styles.cardMeta}>{item.meta}</div>
          </div>
        ))}
      </div>

      {data.errors && data.errors.length > 0 ? (
        <div style={styles.errorList}>
          {data.errors.map((message, index) => (
            <div key={`${message}-${index}`} style={styles.errorItem}>
              {message}
            </div>
          ))}
        </div>
      ) : null}
    </div>
  );
};

const styles = {
  shell: {
    background:
      "linear-gradient(160deg, rgba(23, 27, 33, 0.88), rgba(59, 42, 24, 0.78))",
    border: "1px solid rgba(255, 244, 230, 0.12)",
    borderRadius: "24px",
    boxShadow: "0 18px 60px rgba(0, 0, 0, 0.28)",
    backdropFilter: "blur(20px)",
    WebkitBackdropFilter: "blur(20px)",
    padding: "18px",
  },
  header: {
    display: "flex",
    justifyContent: "space-between",
    gap: "12px",
    alignItems: "flex-start",
    marginBottom: "14px",
  },
  eyebrow: {
    fontSize: "11px",
    letterSpacing: "0.14em",
    textTransform: "uppercase",
    color: "#c7b8a3",
    marginBottom: "4px",
  },
  title: {
    fontSize: "24px",
    fontWeight: 700,
    lineHeight: 1.05,
  },
  updated: {
    fontSize: "11px",
    color: "#cfbea9",
    textAlign: "right",
    paddingTop: "2px",
  },
  cardGrid: {
    display: "grid",
    gridTemplateColumns: "1fr 1fr",
    gap: "12px",
  },
  card: {
    background: "rgba(255, 248, 238, 0.08)",
    border: "1px solid rgba(255, 248, 238, 0.08)",
    borderRadius: "18px",
    padding: "14px",
    minHeight: "112px",
  },
  cardLabel: {
    fontSize: "12px",
    color: "#d8cab7",
    marginBottom: "10px",
  },
  cardValue: {
    fontSize: "28px",
    fontWeight: 700,
    lineHeight: 1.05,
    marginBottom: "8px",
  },
  cardMeta: {
    fontSize: "12px",
    lineHeight: 1.4,
    color: "#b7ab9d",
    whiteSpace: "pre-line",
  },
  errorList: {
    marginTop: "12px",
    display: "grid",
    gap: "8px",
  },
  errorItem: {
    background: "rgba(122, 41, 41, 0.35)",
    border: "1px solid rgba(255, 156, 156, 0.18)",
    borderRadius: "14px",
    padding: "10px 12px",
    fontSize: "12px",
    color: "#ffd8d8",
    lineHeight: 1.45,
  },
  error: {
    background: "rgba(122, 41, 41, 0.8)",
    borderRadius: "16px",
    padding: "12px 14px",
    fontSize: "13px",
  },
};
