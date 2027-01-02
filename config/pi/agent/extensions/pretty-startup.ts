/**
 * pretty-startup — 启动页美化喵~ ✦
 *
 * 已和 kitty-header 融为一体：一张 header 同时画出
 * ① kitty 图片 logo（配置读 ~/.pi/agent/kitty-header.json）
 * ② 渐变欢迎横幅 + 问候语 + 今日小句子
 * ③ 左右两个紫色信息框（宽终端并排，窄终端退回单栏）：
 *    左框 = extensions / skills / ctx；右框 = cwd / git / model / think /
 *    session / 启动耗时 / 磁盘 / 运行时长
 *
 * kitty-header.json 里可配置：logoPath / cols / cellAspect / nickname /
 * phrases（小句子数组，不写就用内置默认）
 *
 * 命令：/kitty-logo <png> [cols] [cellAspect] · /kitty-logo-reload
 * 配套设置：~/.pi/agent/settings.json 里要有 "quietStartup": "header"，
 * 不然 pi 内置的那三节还会照旧画一遍喵~
 */

import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { allocateImageId, renderImage } from "@earendil-works/pi-tui";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";

const HOME = process.env.HOME ?? "";
const AGENT_DIR = path.join(HOME, ".pi", "agent");
const KITTY_CFG = path.join(AGENT_DIR, "kitty-header.json");

// ══════════════════════════════════════════════════════════
//  宽度计算（CJK 双宽）喵~
// ══════════════════════════════════════════════════════════

const widthCache = new Map<string, number>();

function charWidth(ch: string): number {
	const cached = widthCache.get(ch);
	if (cached !== undefined) return cached;
	const cp = ch.codePointAt(0) ?? 0;
	let w = 1;
	if (
		cp >= 0x1100 &&
		(cp <= 0x115f ||
			(cp >= 0x2e80 && cp <= 0xa4cf) ||
			(cp >= 0xac00 && cp <= 0xd7a3) ||
			(cp >= 0xf900 && cp <= 0xfaff) ||
			(cp >= 0xfe30 && cp <= 0xfe6f) ||
			(cp >= 0xff00 && cp <= 0xff60) ||
			(cp >= 0xffe0 && cp <= 0xffe6) ||
			(cp >= 0x1f300 && cp <= 0x1faff) ||
			(cp >= 0x20000 && cp <= 0x3fffd))
	) {
		w = 2;
	}
	widthCache.set(ch, w);
	return w;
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
	let w = 0;
	const limit = width - 1;
	for (const ch of s) {
		const cw = charWidth(ch);
		if (w + cw > limit) break;
		out += ch;
		w += cw;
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
	nickname?: string;
	phrases?: string[];
}

const DEFAULT_LOGO: LogoConfig = {
	logoPath: path.join(AGENT_DIR, "logo.png"),
	cols: 42,
	cellAspect: 0.48,
};

function saveLogoCfg(cfg: LogoConfig) {
	try {
		fs.mkdirSync(path.dirname(KITTY_CFG), { recursive: true });
		fs.writeFileSync(KITTY_CFG, JSON.stringify(cfg, null, 2));
	} catch {
		// 写不进去就算了喵~
	}
}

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

/** 按 mtime 缓存：/kitty-logo 改了配置也能立刻跟上喵~
 *  节流：每帧都 statSync 太浪费，1 秒内只查一次；invalidateLogo() 会重置喵~ */
let lastStat = 0;

function refreshLogo(force = false) {
	const now = Date.now();
	if (!force && now - lastStat < 1000) return;
	lastStat = now;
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

// ══════════════════════════════════════════════════════
//  渐变上色喵~（Catppuccin 紫系：mauve → lavender → pink）
// ══════════════════════════════════════════════════════

const GRADIENT_STOPS = ["#cba6f7", "#b4befe", "#f5c2e7"];

function hexToRgb(hex: string): [number, number, number] {
	const h = hex.replace("#", "");
	return [
		parseInt(h.slice(0, 2), 16),
		parseInt(h.slice(2, 4), 16),
		parseInt(h.slice(4, 6), 16),
	];
}

function mixHex(a: string, b: string, t: number): string {
	const [r1, g1, b1] = hexToRgb(a);
	const [r2, g2, b2] = hexToRgb(b);
	const k = Math.max(0, Math.min(1, t));
	const ch = (x: number, y: number) =>
		Math.round(x + (y - x) * k)
			.toString(16)
			.padStart(2, "0");
	return `#${ch(r1, r2)}${ch(g1, g2)}${ch(b1, b2)}`;
}

/** 按字符位置在色标间插值，做出淡淡的虹光感喵~ */
let gradientCache = { text: "", theme: null as any, out: "" };

function gradient(text: string, theme: any, stops = GRADIENT_STOPS): string {
	if (gradientCache.text === text && gradientCache.theme === theme) return gradientCache.out;
	const chars = [...text];
	const n = chars.length;
	if (n === 0) return "";
	let out = "";
	chars.forEach((ch, i) => {
		const pos = n <= 1 ? 0 : (i / (n - 1)) * (stops.length - 1);
		const seg = Math.min(stops.length - 2, Math.floor(pos));
		const color = mixHex(stops[seg], stops[seg + 1], pos - seg);
		try {
			out += theme.fg(color, ch);
		} catch {
			out += ch;
		}
	});
	gradientCache = { text, theme, out };
	return out;
}

// ══════════════════════════════════════════════════════
//  欢迎语 / 问候 / 小句子喵~
// ══════════════════════════════════════════════════════

/** 用户名：kitty-header.json 的 nickname 优先，其次 $USER / 系统登录名喵~ */
function nickname(): string {
	refreshLogo();
	if (typeof logoCfg.nickname === "string" && logoCfg.nickname.trim()) return logoCfg.nickname.trim();
	return (process.env.USER || os.userInfo().username || "主人").trim();
}

function greetingFor(hour: number): string {
	if (hour >= 5 && hour < 11) return "早安";
	if (hour >= 11 && hour < 14) return "午安";
	if (hour >= 14 && hour < 18) return "下午好";
	if (hour >= 18 && hour < 23) return "晚上好";
	return "夜深了";
}

function dateLabel(d: Date): string {
	const week = "日一二三四五六"[d.getDay()];
	return `${d.getMonth() + 1}月${d.getDate()}日 周${week}`;
}

const DEFAULT_PHRASES = [
	"今天也要闪闪发光喵~",
	"要不要先来一杯热牛奶？",
	"尾巴已经摇起来了喵~",
	"主人的代码今天也会乖乖的~",
	"看到亮晶晶的东西就想扑上去喵~",
	"别忘了偶尔伸个懒腰哦~",
	"星屑落在键盘上了喵~",
	"慢慢来，我一直都在~",
	"今日份的猫耳已经就位喵~",
	"愿今天没有 bug，也没有打雷喵~",
];

/** 小句子：kitty-header.json 的 phrases 优先，没配就用内置的喵~ */
function currentPhrases(): string[] {
	refreshLogo();
	const list = logoCfg.phrases;
	if (Array.isArray(list) && list.length > 0) {
		const cleaned = list.filter((p) => typeof p === "string" && p.trim());
		if (cleaned.length > 0) return cleaned;
	}
	return DEFAULT_PHRASES;
}

/** 同一天固定同一句，不每帧乱跳喵~ */
function phraseFor(d: Date): string {
	const list = currentPhrases();
	const seed = d.getFullYear() * 10000 + (d.getMonth() + 1) * 100 + d.getDate();
	return list[seed % list.length];
}

/** 启动耗时：第一次渲染时冻结，之后每帧都一样喵~ */
let bootMs: number | undefined;
function startupMs(): number {
	if (bootMs === undefined) bootMs = Math.round(process.uptime() * 1000);
	return bootMs;
}

function diskFree(): string | undefined {
	try {
		const st = (fs as any).statfsSync(HOME) as { bsize: number; blocks: number; bavail: number };
		const free = (st.bavail * st.bsize) / 1024 ** 3;
		const total = (st.blocks * st.bsize) / 1024 ** 3;
		return `${free.toFixed(1)} / ${total.toFixed(0)} GB`;
	} catch {
		return undefined;
	}
}

function uptimeLabel(): string {
	const s = Math.floor(os.uptime());
	const d = Math.floor(s / 86400);
	const h = Math.floor((s % 86400) / 3600);
	const m = Math.floor((s % 3600) / 60);
	if (d > 0) return `${d}天 ${h}小时`;
	if (h > 0) return `${h}小时 ${m}分`;
	return `${m}分钟`;
}

/** 往上找 .git/HEAD，读分支名（不 spawn git，快喵~） */
let gitCache: { key: string; value: string | undefined; at: number } = {
	key: "",
	value: undefined,
	at: 0,
};

function gitBranch(cwd: string): string | undefined {
	const now = Date.now();
	if (gitCache.key === cwd && now - gitCache.at < 3000) return gitCache.value;
	let value: string | undefined;
	let dir = path.resolve(cwd);
	for (;;) {
		try {
			const head = fs.readFileSync(path.join(dir, ".git", "HEAD"), "utf8").trim();
			value = head.startsWith("ref: ")
				? head.slice(5).replace(/^refs\/heads\//, "")
				: head.slice(0, 7);
			break;
		} catch {
			const parent = path.dirname(dir);
			if (parent === dir) break;
			dir = parent;
		}
	}
	gitCache = { key: cwd, value, at: now };
	return value;
}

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

interface EnvInfo {
	cwd: string;
	git?: string;
	model?: string;
	thinking?: string;
	session?: string;
}

// 整卡渲染缓存：header 每帧重绘都重算一遍太浪费，按 width + 分钟缓存喵~
let cardCacheTheme: any = null;
let cardCacheKey = "";
let cardCacheLines: string[] = [];

function renderCard(
	theme: any,
	data: StartupData,
	cwd: string,
	env: EnvInfo,
	width: number,
): string[] {
	const key = `${width}|${Math.floor(Date.now() / 60000)}`;
	if (theme === cardCacheTheme && key === cardCacheKey) return cardCacheLines;
	const lines = new StartupCard(theme, data, cwd, env).render(width);
	cardCacheTheme = theme;
	cardCacheKey = key;
	cardCacheLines = lines;
	return lines;
}

class StartupCard {
	constructor(
		private theme: any,
		private data: StartupData,
		private cwd: string,
		private env: EnvInfo,
	) {}

	/** 一行内宽 inner 的 env 行喵~ */
	private rowInner(labelPlain: string, labelColored: string, value: string, inner: number): string {
		const labelCol = 9;
		const gap = Math.max(1, labelCol - dw(labelPlain));
		const prefixPlain = labelPlain + " ".repeat(gap);
		const valueW = Math.max(6, inner - dw(prefixPlain));
		const v = truncate(value, valueW);
		const fill = Math.max(0, inner - dw(prefixPlain) - dw(v));
		return labelColored + " ".repeat(gap) + this.theme.fg("muted", v) + " ".repeat(fill);
	}

	/** section 渲染成若干行（每行恰好 inner 宽）喵~ */
	private sectionInner(section: { icon: string; name: string; items: string[] }, inner: number): string[] {
		const t = this.theme;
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

		return lines.map((line, i) => {
			const plainLen = dw((i === 0 ? prefixPlain : contPrefix) + line);
			const fill = Math.max(0, inner - plainLen);
			const body = i === 0 ? coloredPrefix + t.fg("muted", line) : contPrefix + t.fg("muted", line);
			return body + " ".repeat(fill);
		});
	}

	/** 把一个框画出来；body 项是 \x00DIV 时画分隔线喵~ */
	private box(title: string, body: string[], boxW: number): string[] {
		const t = this.theme;
		const border = (s: string) => t.fg("borderAccent", s);
		const inner = boxW - 4;
		const dashes = Math.max(0, boxW - 5 - dw(title));
		const out: string[] = [];
		out.push(border("╭─ ") + t.fg("accent", title) + border(` ${"─".repeat(dashes)}╮`));
		for (const b of body) {
			if (b === "\x00DIV") out.push(border(`├${"─".repeat(boxW - 2)}┤`));
			else out.push(border("│ ") + b + border(" │"));
		}
		out.push(border(`╰${"─".repeat(boxW - 2)}╯`));
		return out;
	}

	render(width: number): string[] {
		const t = this.theme;
		const out: string[] = [];

		// 1) 渐变欢迎横幅喵~
		const bannerPlain = `✦ ～ 欢迎 ${nickname()} 喵 ～ ✦`;
		const bannerPad = Math.max(0, Math.floor((width - dw(bannerPlain)) / 2));
		out.push(" ".repeat(bannerPad) + gradient(bannerPlain, t));

		// 2) 问候语 + 日期时间
		const now = new Date();
		const hh = String(now.getHours()).padStart(2, "0");
		const mm = String(now.getMinutes()).padStart(2, "0");
		const timePlain = `󰥔 ${greetingFor(now.getHours())} · ${dateLabel(now)} · ${hh}:${mm}`;
		const timePad = Math.max(0, Math.floor((width - dw(timePlain)) / 2));
		out.push(" ".repeat(timePad) + t.fg("dim", timePlain));

		// 3) 信息卡片
		const sections: Array<{ icon: string; name: string; items: string[] }> = [
			{ icon: "󰏖", name: "ext", items: this.data.extensions },
			{ icon: "󰧑", name: "skills", items: this.data.skills },
			{ icon: "󰈙", name: "ctx", items: this.data.context.map((f) => displayPath(f, this.cwd)) },
		].filter((s) => s.items.length > 0);

		const envRows: Array<{ icon: string; name: string; value: string }> = [];
		if (this.env.cwd) envRows.push({ icon: "󰉋", name: "cwd", value: displayPath(this.env.cwd, this.env.cwd) });
		if (this.env.git) envRows.push({ icon: "󰊢", name: "git", value: this.env.git });
		if (this.env.model) envRows.push({ icon: "󰚩", name: "model", value: this.env.model });
		if (this.env.thinking) envRows.push({ icon: "󰔚", name: "think", value: this.env.thinking });
		if (this.env.session) envRows.push({ icon: "󰆍", name: "session", value: this.env.session });
		envRows.push({ icon: "󱎫", name: "启动", value: `${startupMs()} ms` });
		const disk = diskFree();
		if (disk) envRows.push({ icon: "󰋊", name: "磁盘", value: disk });
		envRows.push({ icon: "󰔛", name: "运行", value: uptimeLabel() });

		if (sections.length === 0 && envRows.length === 0) {
			// 卡片空空的就只画小句子喵~
			const p = `~ ${phraseFor(now)} ~`;
			out.push(" ".repeat(Math.max(0, Math.floor((width - dw(p)) / 2))) + t.fg("muted", p));
			return out;
		}

		const gap = 2;
		const split = width >= 80 && sections.length > 0 && envRows.length > 0;

		if (split) {
			// 左右两个框喵~
			const boxW = Math.max(34, Math.min(Math.floor((width - gap) / 2), 78));
			const indent = " ".repeat(Math.max(0, Math.floor((width - (boxW * 2 + gap)) / 2)));
			const inner = boxW - 4;
			const leftBody = sections.flatMap((s) => this.sectionInner(s, inner));
			const rightBody = envRows.map((e) =>
				this.rowInner(`${e.icon} ${e.name}`, t.fg("accent", `${e.icon} ${e.name}`), e.value, inner),
			);
			// 两个框拉成同高喵~
			const maxBody = Math.max(leftBody.length, rightBody.length);
			const pad = (body: string[]) => {
				const padded = [...body];
				while (padded.length < maxBody) padded.push(" ".repeat(inner));
				return padded;
			};
			const left = this.box("✦ 启动", pad(leftBody), boxW);
			const right = this.box("✦ 环境", pad(rightBody), boxW);
			for (let i = 0; i < left.length; i++) {
				out.push(indent + left[i] + " ".repeat(gap) + right[i]);
			}
		} else {
			// 单栏（窄终端回退）
			const boxW = Math.max(34, Math.min(width - 4, 78));
			const indent = " ".repeat(Math.max(0, Math.floor((width - boxW) / 2)));
			const inner = boxW - 4;
			const body: string[] = [];
			for (const s of sections) body.push(...this.sectionInner(s, inner));
			if (sections.length > 0 && envRows.length > 0) body.push("\x00DIV");
			for (const e of envRows) {
				body.push(this.rowInner(`${e.icon} ${e.name}`, t.fg("accent", `${e.icon} ${e.name}`), e.value, inner));
			}
			out.push(...this.box("✦ 启动", body, boxW).map((l) => indent + l));
		}

		// 4) 今天的小句子喵~
		const phrase = `~ ${phraseFor(now)} ~`;
		out.push(" ".repeat(Math.max(0, Math.floor((width - dw(phrase)) / 2))) + t.fg("muted", phrase));

		return out;
	}
}

// ══════════════════════════════════════════════════════════
//  插件入口喵~（header 的安装 / 命令 / 启动喵~）
// ══════════════════════════════════════════════════════════

/** 强制下次渲染重读 logo（配置刚改过，mtime 可能还没变喵~） */
function invalidateLogo() {
	logoStamp = "";
	logoCacheKey = "";
	logoCacheLines = [];
	lastStat = 0;
	cardCacheKey = "";
}

/** 只画 logo 的 header（quietStartup: true 时用，跟老 kitty-header 一样喵~） */
function logoHeader(theme: any) {
	return {
		render(width: number): string[] {
			const lines = logoLines(width);
			return lines.length > 0 ? lines : [" ".repeat(width)];
		},
		invalidate() {
			logoCacheKey = "";
			logoCacheLines = [];
		},
	};
}

export default function (pi: ExtensionAPI) {
	let apply: ((ctx: ExtensionContext) => void) | null = null;

	pi.registerCommand("kitty-logo", {
		description: "Set Kitty header logo: /kitty-logo <png-path> [cols=42] [cellAspect=0.48]",
		handler: async (args, ctx) => {
			const parts = (args ?? "").trim().split(/\s+/).filter(Boolean);
			if (!parts[0]) {
				ctx.ui.notify("用法: /kitty-logo /path/to/logo.png [列数=42] [字符宽高比=0.48]", "info");
				return;
			}
			logoCfg = { ...logoCfg, logoPath: parts[0].replace(/^~(?=$|[\\/])/, HOME) };
			if (parts[1]) logoCfg.cols = Number(parts[1]) || logoCfg.cols;
			if (parts[2]) logoCfg.cellAspect = Number(parts[2]) || logoCfg.cellAspect;
			saveLogoCfg(logoCfg);
			invalidateLogo();
			refreshLogo(true);
			apply?.(ctx);
			if (logoPng) {
				ctx.ui.notify(`Logo loaded: ${logoCfg.logoPath} (${logoW}x${logoH}px)`, "info");
			} else {
				ctx.ui.notify(`Logo 不存在: ${logoCfg.logoPath}`, "error");
			}
		},
	});

	pi.registerCommand("kitty-logo-reload", {
		description: "重新加载 Kitty header 配置与 logo 并刷新显示",
		handler: async (_args, ctx) => {
			invalidateLogo();
			refreshLogo(true);
			apply?.(ctx);
			if (logoPng) {
				ctx.ui.notify(
					`Kitty header 已重新加载: ${logoCfg.logoPath} (${logoW}x${logoH}px, cols=${logoCfg.cols})`,
					"info",
				);
			} else {
				ctx.ui.notify(`Logo 不存在: ${logoCfg.logoPath}`, "error");
			}
		},
	});

	pi.on("session_start", async (_event, ctx) => {
		// 用户要完全静默（quietStartup: true）就只留 logo，不打扰喵~
		let quietStartup: unknown = false;
		try {
			quietStartup = (pi.getSettings() as { quietStartup?: unknown })?.quietStartup ?? false;
		} catch {
			quietStartup = false;
		}

		const data = collectData(ctx, pi);
		const cwd = ctx.cwd ?? process.cwd();

		const env: EnvInfo = {
			cwd,
			git: gitBranch(cwd),
			model: ctx.model ? `${ctx.model.provider}/${ctx.model.id}` : undefined,
			thinking: ctx.thinkingLevel,
			session: (() => {
				try {
					return ctx.sessionManager?.getSessionName?.() ?? undefined;
				} catch {
					return undefined;
				}
			})(),
		};

		apply = (c: ExtensionContext) => {
			if (quietStartup === true) {
				c.ui.setHeader((_tui: any, theme: any) => logoHeader(theme));
				return;
			}
			c.ui.setHeader((_tui: any, theme: any) => ({
				render(width: number): string[] {
					return [...logoLines(width), ...renderCard(theme, data, cwd, env, width)];
				},
				invalidate() {
					cardCacheKey = "";
				},
			}));
		};

		apply(ctx);

		if (quietStartup !== true && quietStartup !== "header") {
			ctx.ui.notify('pretty-startup: 建议在 settings.json 里设 "quietStartup": "header"，隐藏内置三节喵~', "info");
		}
	});
}
