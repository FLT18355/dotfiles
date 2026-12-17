import fs from "node:fs";
import path from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const CONFIG_PATH = path.join(process.env.HOME ?? "", ".pi", "agent", "kitty-header.json");

interface HeaderConfig {
  logoPath: string;
  cols: number;
  cellAspect: number; // 单个终端字符的 宽/高 像素比
}

const defaultConfig: HeaderConfig = {
  logoPath: path.join(process.env.HOME ?? "", ".pi", "agent", "logo.png"),
  cols: 42, // 默认放大到 42 列
  cellAspect: 0.48, // 终端字符实际偏瘦高，约 0.45~0.52
};

function loadConfig(): HeaderConfig {
  try {
    if (fs.existsSync(CONFIG_PATH)) {
      return { ...defaultConfig, ...JSON.parse(fs.readFileSync(CONFIG_PATH, "utf8")) };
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

function kittyImage(pngBuffer: Buffer, cols: number, rows: number): string {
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
      config.logoPath = parts[0].replace(/^~/, process.env.HOME ?? "");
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

        // 以终端实际宽度为准，避免手机竖屏超界折行
        const safeWidth = Math.max(20, width - 4);
        let cols = Math.min(config.cols, safeWidth);

        // 终端单格像素宽高比约 1:2，按原图长宽比推导行数
        const aspect = imgW / imgH;
        let rows = Math.max(1, Math.round(cols * config.cellAspect / aspect));

        // 宽图不该被行数上限压得太小；只有竖长图才限制最大高度
        const MAX_ROWS = 16;
        if (rows > MAX_ROWS && aspect < 1.6) {
          rows = MAX_ROWS;
          cols = Math.max(12, Math.round(rows * aspect / config.cellAspect));
        }

        // 水平居中
        const leftPad = Math.max(0, Math.floor((width - cols) / 2));
        const rightPad = Math.max(0, width - leftPad - cols);
        const seq = kittyImage(logoBuffer, cols, rows);

        const firstLine = " ".repeat(leftPad) + seq + " ".repeat(cols) + " ".repeat(rightPad);
        const lines = [firstLine];
        for (let i = 1; i < rows; i++) {
          lines.push(" ".repeat(width));
        }
        return lines;
      },
      invalidate() {},
    }));
  });
}