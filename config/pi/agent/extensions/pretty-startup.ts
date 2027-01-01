/**
 * pretty-startup — 启动页美化喵~ ✦
 *
 * 把启动页的 [Extensions] / [Skills] / [Context] 压成一张紫色小卡片（最多 8 行），
 * 紧跟 kitty logo 下面；logo 完全不动（沿用 kitty-header 的配置 + 同样的 kitty 图像协议）。
 *
 * 配套设置：~/.pi/agent/settings.json 里要有 "quietStartup": "header"，
 * 不然 pi 内置的那三节还会照旧画一遍喵~
 */

import fs from "node:fs";
import path from "node:path";
import { allocateImageId, renderImage } from "@earendil-works/pi-tui";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";

const HOME = process.env.HOME ?? "";
const AGENT_DIR = path.join(HOME, ".pi", "agent");
const KITTY_CFG = path.join(AGENT_DIR, "kitty-header.json");

// ══════════════════════════════════════════════════════════
//  宽度计算（CJK 双宽）喵~
// ══════════════════════════════════════════════════════════

function charWidth(ch: string): number {
	const cp = ch.codePointAt(0) ?? 0;
	if (cp < 0x1100) return 1;
	if (
		cp <= 0x115f ||
		(cp >= 0x2e80 && cp <= 0xa4cf) ||
		(cp >= 0xac00 && cp <= 0xd7a3) ||
		(cp >= 0xf900 && cp <= 0xfaff) ||
		(cp >= 0xfe30 && cp <= 0xfe6f) ||
		(cp >= 0xff00 && cp <= 0xff60) ||
		(cp >= 0xffe0 && cp <= 0xffe6) ||
		(cp >= 0x1f300 && cp <= 0x1faff) ||
		(cp >= 0x20000 && cp <= 0x3fffd)
	) {
		return 2;
	}
	return 1;
}

function dw(s: string): number {
	let n = 0;
	for (const ch of s) n += charWidth(ch);
	return n;
}

function truncate(s: string, width: number): string {
	if (width <= 0) return "";
	if (dw(s) <= width) return s;
	let out = "";
	for (const ch of s) {
		if (dw(out + ch) > width - 1) break;
		out += ch;
	}
	return `${out}…`;
}

// ══════════════════════════════════════════════════════════
//  kitty logo（与 kitty-header 共用同一份配置，画法保持一致）喵~
// ══════════════════════════════════════════════════════════

interface LogoConfig {
	logoPath: string;
	cols: number;
	cellAspect: number;
}

const DEFAULT_LOGO: LogoConfig = {
	logoPath: path.join(AGENT_DIR, "logo.png"),
	cols: 42,
	cellAspect: 0.48,
};

let logoCfg: LogoConfig = DEFAULT_LOGO;
let logoStamp = "";
let logoPng: Buffer | null = null;
let logoW = 1;
let logoH = 1;

function pngSize(buf: Buffer): { width: number; height: number } {
	if (buf.length >= 24 && buf.toString("ascii", 1, 4) === "PNG") {
		const width = buf.readUInt32BE(16);
		const height = buf.readUInt32BE(20);
		if (width > 0 && height > 0) return { width, height };
	}
	return { width: 1, height: 1 };
}

/** 按 mtime 缓存：/kitty-logo 改了配置也能立刻跟上喵~ */
function refreshLogo() {
	let stamp = "-";
	try {
		stamp = String(fs.statSync(KITTY_CFG).mtimeMs);
		try {
			logoCfg = { ...DEFAULT_LOGO, ...JSON.parse(fs.readFileSync(KITTY_CFG, "utf8")) };
			// 配置里写 ~/... 也能用，跨机器同步不依赖绝对路径喵~
			logoCfg.logoPath = logoCfg.logoPath.replace(/^~(?=$|[\\/])/, HOME);
		} catch {
			logoCfg = DEFAULT_LOGO;
		}
	} catch {
		logoCfg = DEFAULT_LOGO;
	}
	try {
		stamp += `|${fs.statSync(logoCfg.logoPath).mtimeMs}`;
	} catch {
		stamp += "|-";
	}
	if (stamp === logoStamp) return;
	logoStamp = stamp;
	try {
		logoPng = fs.readFileSync(logoCfg.logoPath);
		const size = pngSize(logoPng);
		logoW = size.width;
		logoH = size.height;
	} catch {
		logoPng = null;
	}
}

function kittySendImage(
	png: Buffer,
	cols: number,
	rows: number,
	imageId: number,
): { sequence: string; cols: number; rows: number } | null {
	// 走 pi-tui 的 renderImage：它会把图像元数据注册进终端图像表，
	// 全屏滚动时才能裁剪出可见部分、并在滚回来时重新放置喵~
	// （自己手搓 `\x1b_G` 序列不注册元数据，图像一滚出窗口就没了）
	const result = renderImage(
		png.toString("base64"),
		{ widthPx: logoW, heightPx: logoH },
		{ maxWidthCells: cols, maxHeightCells: rows, imageId, moveCursor: false },
	);
	if (!result) return null;
	return { sequence: result.sequence, cols: result.columns, rows: result.rows };
}

const logoImageId = allocateImageId();
// 渲染结果按宽度 + logo 指纹缓存：每帧重建会重新注册元数据、让 pi 反复传输整张图喵~
let logoCacheKey = "";
let logoCacheLines: string[] = [];

function logoLines(width: number): string[] {
	refreshLogo();
	if (!logoPng) return [];

	const key = `${width}|${logoStamp}`;
	if (key === logoCacheKey) return logoCacheLines;

	const safeWidth = Math.max(20, width - 4);
	const aspect = logoW / logoH;
	let cols = Math.min(logoCfg.cols, safeWidth);
	let rows = Math.max(1, Math.round((cols * logoCfg.cellAspect) / aspect));

	const MAX_ROWS = 16;
	if (rows > MAX_ROWS && aspect < 1.6) {
		rows = MAX_ROWS;
		cols = Math.max(12, Math.round((rows * aspect) / logoCfg.cellAspect));
	}

	const img = kittySendImage(logoPng, cols, rows, logoImageId);
	if (!img) {
		logoCacheKey = key;
		logoCacheLines = [];
		return logoCacheLines;
	}
	cols = img.cols;
	rows = img.rows;

	const startCol = Math.max(1, Math.floor((width - cols) / 2) + 1);
	const out = [`\x1b[${startCol}G${img.sequence}`];
	for (let i = 1; i < rows; i++) out.push(" ".repeat(width));
	logoCacheKey = key;
	logoCacheLines = out;
	return out;
}

// ══════════════════════════════════════════════════════════
//  收集启动信息：extensions / skills / context 喵~
// ══════════════════════════════════════════════════════════

interface StartupData {
	extensions: string[];
	skills: string[];
	context: string[];
}

const CONTEXT_NAMES = ["AGENTS.override.md", "AGENTS.md", "AGENTS.MD", "CLAUDE.md", "CLAUDE.MD"];

function shortSource(source: string): string {
	const s = (source ?? "").trim();
	if (!s) return "";
	if (s.startsWith("npm:")) return s.slice(4);
	if (s.startsWith("git:")) return s.slice(4);
	return s;
}

function contextFileIn(dir: string): string | undefined {
	for (const name of CONTEXT_NAMES) {
		const file = path.join(dir, name);
		try {
			if (fs.statSync(file).isFile()) return file;
		} catch {
			// 没有就看下一个喵~
		}
	}
	return undefined;
}

function collectExtensions(pi: ExtensionAPI, cwd: string): string[] {
	const found = new Set<string>();

	// 1) settings.json 里装的包
	try {
		const settings = pi.getSettings() as { packages?: string[] };
		for (const pkg of settings?.packages ?? []) {
			const label = shortSource(pkg);
			if (label) found.add(label);
		}
	} catch {
		// 读不到就算了喵~
	}

	// 2) 注册了工具的扩展来源（兜住从包里来的）
	try {
		for (const tool of pi.getAllTools() as Array<{ sourceInfo?: { source?: string } }>) {
			const src = tool?.sourceInfo?.source;
			if (src && src !== "builtin" && src !== "local" && src !== "project") {
				const label = shortSource(src);
				if (label) found.add(label);
			}
		}
	} catch {
		// 同上喵~
	}

	// 3) 本机 / 项目的扩展文件
	for (const dir of [path.join(AGENT_DIR, "extensions"), path.join(cwd, ".pi", "extensions")]) {
		let entries: fs.Dirent[] = [];
		try {
			entries = fs.readdirSync(dir, { withFileTypes: true });
		} catch {
			continue;
		}
		for (const entry of entries) {
			const name = entry.name;
			if (name.startsWith(".") || name.endsWith(".bak") || name.endsWith(".d.ts")) continue;
			if (entry.isFile() && /\.(ts|js)$/.test(name)) found.add(name.replace(/\.(ts|js)$/, ""));
			else if (entry.isDirectory()) found.add(name);
		}
	}

	return [...found].sort((a, b) => a.localeCompare(b));
}

function collectSkills(ctx: ExtensionContext): string[] {
	// 系统提示里的 <available_skills> 就是实际加载的技能喵~
	let prompt = "";
	try {
		prompt = ctx.getSystemPrompt?.() ?? "";
	} catch {
		prompt = "";
	}
	const block = prompt.match(/<available_skills>([\s\S]*?)<\/available_skills>/);
	if (block) {
		const names = [...block[1].matchAll(/<name>([^<]*)<\/name>/g)]
			.map((m) => m[1].trim())
			.filter((n) => n.length > 0);
		if (names.length > 0) return [...new Set(names)].sort((a, b) => a.localeCompare(b));
	}

	// 兜底：扫目录
	const names = new Set<string>();
	for (const dir of [path.join(AGENT_DIR, "skills"), path.join(HOME, ".agents", "skills")]) {
		try {
			for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
				if (entry.isDirectory() && fs.existsSync(path.join(dir, entry.name, "SKILL.md"))) {
					names.add(entry.name);
				}
			}
		} catch {
			// 没这个目录喵~
		}
	}
	return [...names].sort((a, b) => a.localeCompare(b));
}

function collectContext(cwd: string): string[] {
	const files: string[] = [];
	const seen = new Set<string>();

	const append = path.join(AGENT_DIR, "APPEND_SYSTEM.md");
	try {
		if (fs.statSync(append).isFile()) {
			files.push(append);
			seen.add(path.resolve(append));
		}
	} catch {
		// 没有 APPEND_SYSTEM.md 喵~
	}

	const global = contextFileIn(AGENT_DIR);
	if (global && !seen.has(path.resolve(global))) {
		files.push(global);
		seen.add(path.resolve(global));
	}

	const ancestors: string[] = [];
	let dir = path.resolve(cwd);
	while (true) {
		const file = contextFileIn(dir);
		if (file && !seen.has(path.resolve(file))) {
			ancestors.unshift(file);
			seen.add(path.resolve(file));
		}
		const parent = path.dirname(dir);
		if (parent === dir) break;
		dir = parent;
	}
	files.push(...ancestors);
	return files;
}

function collectData(ctx: ExtensionContext, pi: ExtensionAPI): StartupData {
	const cwd = ctx.cwd ?? process.cwd();
	return {
		extensions: collectExtensions(pi, cwd),
		skills: collectSkills(ctx),
		context: collectContext(cwd),
	};
}

function displayPath(file: string, cwd: string): string {
	const resolved = path.resolve(file);
	const rel = path.relative(path.resolve(cwd), resolved);
	if (rel && !rel.startsWith("..") && !path.isAbsolute(rel)) return `./${rel}`;
	if (HOME && resolved.startsWith(`${HOME}/`)) return `~${resolved.slice(HOME.length)}`;
	return resolved;
}

// ══════════════════════════════════════════════════════════
//  卡片渲染喵~
// ══════════════════════════════════════════════════════════

function fitItems(items: string[], width: number, maxLines: number): { lines: string[]; rest: number } {
	const lines: string[] = [];
	let idx = 0;
	while (idx < items.length && lines.length < maxLines) {
		let line = "";
		while (idx < items.length) {
			const piece = (line ? " · " : "") + items[idx];
			if (dw(line + piece) > width) break;
			line += piece;
			idx++;
		}
		if (line === "") {
			// 单个名字都放不下，硬截喵~
			line = truncate(items[idx], width);
			idx++;
		}
		lines.push(line);
	}
	return { lines, rest: items.length - idx };
}

class StartupCard {
	constructor(
		private theme: any,
		private data: StartupData,
		private cwd: string,
	) {}

	invalidate() {}

	render(width: number): string[] {
		const t = this.theme;
		const sections: Array<{ icon: string; name: string; items: string[] }> = [
			{ icon: "󰏖", name: "ext", items: this.data.extensions },
			{ icon: "󰧑", name: "skills", items: this.data.skills },
			{ icon: "󰈙", name: "ctx", items: this.data.context.map((f) => displayPath(f, this.cwd)) },
		].filter((s) => s.items.length > 0);

		if (sections.length === 0) return [];

		const boxW = Math.max(34, Math.min(width - 4, 78));
		const pad = Math.max(0, Math.floor((width - boxW) / 2));
		const indent = " ".repeat(pad);
		const inner = boxW - 4; // "│ " + 内容 + " │"

		const border = (s: string) => t.fg("borderAccent", s);

		// 顶边：╭─ ✦ 启动 ──────╮
		const title = "✦ 启动";
		const dashes = Math.max(0, boxW - 5 - dw(title));
		const out: string[] = [
			indent + border("╭─ ") + t.fg("accent", title) + border(` ${"─".repeat(dashes)}╮`),
		];

		for (const section of sections) {
			const labelPlain = `${section.icon} ${section.name}`;
			const labelCol = 9;
			const countStr = String(section.items.length).padStart(3);
			const prefixPlain = `${labelPlain}${" ".repeat(Math.max(0, labelCol - dw(labelPlain)))}${countStr}  `;
			const namesW = Math.max(12, inner - dw(prefixPlain));

			const { lines, rest } = fitItems(section.items, namesW, 2);
			if (rest > 0 && lines.length > 0) {
				const suffix = ` +${rest}`;
				lines[lines.length - 1] = truncate(lines[lines.length - 1], Math.max(1, namesW - dw(suffix))) + suffix;
			}

			const coloredPrefix =
				t.fg("accent", labelPlain) +
				" ".repeat(Math.max(0, labelCol - dw(labelPlain))) +
				t.fg("text", countStr) +
				"  ";
			const contPrefix = " ".repeat(dw(prefixPlain));

			lines.forEach((line, i) => {
				const plainLen = dw((i === 0 ? prefixPlain : contPrefix) + line);
				const fill = Math.max(0, inner - plainLen);
				const body = i === 0 ? coloredPrefix + t.fg("muted", line) : contPrefix + t.fg("muted", line);
				out.push(indent + border("│ ") + body + " ".repeat(fill) + border(" │"));
			});
		}

		out.push(indent + border(`╰${"─".repeat(boxW - 2)}╯`));
		return out;
	}
}

// ══════════════════════════════════════════════════════════
//  插件入口喵~
// ══════════════════════════════════════════════════════════

export default function (pi: ExtensionAPI) {
	pi.on("session_start", async (_event, ctx) => {
		// 用户要完全静默（quietStartup: true）就不打扰喵~
		let quietStartup: unknown = false;
		try {
			quietStartup = (pi.getSettings() as { quietStartup?: unknown })?.quietStartup ?? false;
		} catch {
			quietStartup = false;
		}
		if (quietStartup === true) return;

		const data = collectData(ctx, pi);
		const cwd = ctx.cwd ?? process.cwd();

		const apply = () => {
			ctx.ui.setHeader((_tui: any, theme: any) => ({
				render(width: number): string[] {
					return [...logoLines(width), ...new StartupCard(theme, data, cwd).render(width)];
				},
				invalidate() {},
			}));
		};

		apply();
		// kitty-header 的 session_start 可能比我们晚跑，下一拍再抢回来喵~
		setTimeout(apply, 0);

		if (quietStartup !== "header") {
			ctx.ui.notify('pretty-startup: 建议在 settings.json 里设 "quietStartup": "header"，隐藏内置三节喵~', "info");
		}
	});
}
