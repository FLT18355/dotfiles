import fs from "node:fs";
import path from "node:path";
import { allocateImageId, renderImage } from "@earendil-works/pi-tui";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";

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

/**
 * 画 logo：走 pi-tui 的 renderImage，它会把图像元数据注册进终端图像表，
 * 这样全屏滚动时 pi 才能裁剪出可见部分、并在滚回来时重新放置图像喵~
 * （自己手搓 `\x1b_G` 序列不会注册元数据，图像一滚出窗口就再也不见了）
 */
function kittySendImage(
  pngBuffer: Buffer,
  cols: number,
  rows: number,
  imageId: number,
  imgW: number,
  imgH: number,
): { sequence: string; cols: number; rows: number } | null {
  const result = renderImage(
    pngBuffer.toString("base64"),
    { widthPx: imgW, heightPx: imgH },
    { maxWidthCells: cols, maxHeightCells: rows, imageId, moveCursor: false },
  );
  if (!result) return null;
  return { sequence: result.sequence, cols: result.columns, rows: result.rows };
}

export default function (pi: ExtensionAPI) {
  let config = loadConfig();
  let logoBuffer: Buffer | null = null;
  let imgW = 1;
  let imgH = 1;
  const logoImageId = allocateImageId();
  // 渲染结果按宽度缓存：每帧重建会重新注册元数据、让 pi 反复传输整张图喵~
  let cachedWidth = -1;
  let cachedLines: string[] = [];

  function invalidateCache() {
    cachedWidth = -1;
    cachedLines = [];
  }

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

      invalidateCache();
      if (loadLogo()) {
        ctx.ui.notify(`Logo loaded: ${config.logoPath} (${imgW}x${imgH}px)`, "info");
      } else {
        ctx.ui.notify(`Logo 不存在: ${config.logoPath}`, "error");
      }
    },
  });

  function makeHeader() {
    return {
      render(width: number): string[] {
        if (!logoBuffer) return [" ".repeat(width)];
        if (cachedWidth === width && cachedLines.length > 0) return cachedLines;

        const safeWidth = Math.max(20, width - 4);
        const aspect = imgW / imgH;
        let cols = Math.min(config.cols, safeWidth);
        let rows = Math.max(1, Math.round(cols * config.cellAspect / aspect));

        const MAX_ROWS = 16;
        if (rows > MAX_ROWS && aspect < 1.6) {
          rows = MAX_ROWS;
          cols = Math.max(12, Math.round(rows * aspect / config.cellAspect));
        }

        const img = kittySendImage(logoBuffer, cols, rows, logoImageId, imgW, imgH);
        if (!img) {
          cachedWidth = width;
          cachedLines = [" ".repeat(width)];
          return cachedLines;
        }
        cols = img.cols;
        rows = img.rows;

        // 目标起始列（1-based ANSI 绝对定位）
        const startCol = Math.max(1, Math.floor((width - cols) / 2) + 1);

        // 第一行：光标跳到居中位置，输出图像
        const out: string[] = [`\x1b[${startCol}G` + img.sequence];

        // 补充后面空行，让 header 盒子高度 = rows 行，包住图像
        for (let i = 1; i < rows; i++) {
          out.push(" ".repeat(width));
        }
        cachedWidth = width;
        cachedLines = out;
        return out;
      },
      invalidate() {
        invalidateCache();
      },
    };
  }

  // 重新注册 header 会让 pi 丢掉旧组件、换新的并按新数据重画喵~
  function installHeader(ctx: ExtensionContext) {
    ctx.ui.setHeader(() => makeHeader());
  }

  // 重新读配置 + 重新读 logo + 清缓存 + 重画 header，全都不用重启喵~
  function reloadAll(ctx: ExtensionContext): boolean {
    config = loadConfig();
    invalidateCache();
    const ok = loadLogo();
    // 先问一声：有没有别的扩展（比如 pretty-startup）要接管 header 喵~
    const claim = { claimed: false };
    pi.events.emit("kitty-header:reload", claim);
    if (!claim.claimed) installHeader(ctx);
    return ok;
  }

  pi.registerCommand("kitty-logo-reload", {
    description: "重新加载 Kitty header 配置与 logo 并刷新显示",
    handler: async (_args, ctx) => {
      const ok = reloadAll(ctx);
      if (ok) {
        ctx.ui.notify(`Kitty header 已重新加载: ${config.logoPath} (${imgW}x${imgH}px, cols=${config.cols})`, "info");
      } else {
        ctx.ui.notify(`Logo 不存在: ${config.logoPath}`, "error");
      }
    },
  });

  pi.on("session_start", async (_event, ctx) => {
    loadLogo();
    invalidateCache();
    installHeader(ctx);
  });
}
