import fs from "node:fs";
import path from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const CONFIG_PATH = path.join(process.env.HOME ?? "", ".pi", "agent", "kitty-header.json");

interface HeaderConfig {
  logoPath: string;
  cols: number;
  cellAspect: number;
}

const defaultConfig: HeaderConfig = {
  logoPath: path.join(process.env.HOME ?? "", ".pi", "agent", "logo.png"),
  cols: 42,
  cellAspect: 0.48,
};

function expandHome(p: string): string {
  return p.replace(/^~(?=$|[\\/])/, process.env.HOME ?? "");
}

function loadConfig(): HeaderConfig {
  try {
    if (fs.existsSync(CONFIG_PATH)) {
      const cfg = { ...defaultConfig, ...JSON.parse(fs.readFileSync(CONFIG_PATH, "utf8")) };
      // 配置里写 ~/... 也能用，跨机器不用改绝对路径喵~
      cfg.logoPath = expandHome(cfg.logoPath);
      return cfg;
    }
  } catch {}
  return { ...defaultConfig };
}

function saveConfig(cfg: HeaderConfig) {
  try {
    fs.mkdirSync(path.dirname(CONFIG_PATH), { recursive: true });
    fs.writeFileSync(CONFIG_PATH, JSON.stringify(cfg, null, 2));
  } catch {}
}

function getPngSize(buf: Buffer): { width: number; height: number } {
  if (buf.length >= 24 && buf.toString("ascii", 1, 4) === "PNG") {
    const width = buf.readUInt32BE(16);
    const height = buf.readUInt32BE(20);
    if (width > 0 && height > 0) return { width, height };
  }
  return { width: 1, height: 1 };
}

function kittySendImage(pngBuffer: Buffer, cols: number, rows: number): string {
  const b64 = pngBuffer.toString("base64");
  const chunks = b64.match(/.{1,4096}/g) ?? [];
  let seq = "";
  chunks.forEach((chunk, i) => {
    const isLast = i === chunks.length - 1;
    const more = isLast ? "0" : "1";
    if (i === 0) {
      seq += `\x1b_Ga=T,f=100,t=d,i=100,c=${cols},r=${rows},q=2,m=${more};${chunk}\x1b\\`;
    } else {
      seq += `\x1b_Gm=${more},q=2;${chunk}\x1b\\`;
    }
  });
  return seq;
}

export default function (pi: ExtensionAPI) {
  let config = loadConfig();
  let logoBuffer: Buffer | null = null;
  let imgW = 1;
  let imgH = 1;

  function loadLogo(): boolean {
    try {
      if (fs.existsSync(config.logoPath)) {
        logoBuffer = fs.readFileSync(config.logoPath);
        const size = getPngSize(logoBuffer);
        imgW = size.width;
        imgH = size.height;
        return true;
      }
    } catch {}
    logoBuffer = null;
    return false;
  }

  pi.registerCommand("kitty-logo", {
    description: "Set Kitty header logo: /kitty-logo <png-path> [cols=42] [cellAspect=0.48]",
    handler: async (args, ctx) => {
      const parts = (args ?? "").trim().split(/\s+/).filter(Boolean);
      if (!parts[0]) {
        ctx.ui.notify("用法: /kitty-logo /path/to/logo.png [列数=42] [字符宽高比=0.48]", "info");
        return;
      }
      config.logoPath = expandHome(parts[0]);
      if (parts[1]) config.cols = Number(parts[1]) || config.cols;
      if (parts[2]) config.cellAspect = Number(parts[2]) || config.cellAspect;
      saveConfig(config);

      if (loadLogo()) {
        ctx.ui.notify(`Logo loaded: ${config.logoPath} (${imgW}x${imgH}px)`, "info");
      } else {
        ctx.ui.notify(`Logo 不存在: ${config.logoPath}`, "error");
      }
    },
  });

  pi.on("session_start", async (_event, ctx) => {
    loadLogo();

    ctx.ui.setHeader(() => ({
      render(width: number): string[] {
        if (!logoBuffer) return [" ".repeat(width)];

        const safeWidth = Math.max(20, width - 4);
        const aspect = imgW / imgH;
        let cols = Math.min(config.cols, safeWidth);
        let rows = Math.max(1, Math.round(cols * config.cellAspect / aspect));

        const MAX_ROWS = 16;
        if (rows > MAX_ROWS && aspect < 1.6) {
          rows = MAX_ROWS;
          cols = Math.max(12, Math.round(rows * aspect / config.cellAspect));
        }

        // 目标起始列（1-based ANSI 绝对定位）
        const startCol = Math.max(1, Math.floor((width - cols) / 2) + 1);
        const imgSeq = kittySendImage(logoBuffer, cols, rows);

        // 第一行：光标跳到居中位置，输出图像
        const firstLine = `\x1b[${startCol}G` + imgSeq;
        const out: string[] = [firstLine];

        // 补充后面空行，让 header 盒子高度 = rows 行，包住图像
        for (let i = 1; i < rows; i++) {
          out.push(" ".repeat(width));
        }
        return out;
      },
      invalidate() {},
    }));
  });
}
