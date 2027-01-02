/**
 * skills-picker — /skills 弹出悬浮技能选择窗喵~
 *
 * 行为：
 *   /skills [筛选词]  → 中间弹出悬浮窗，列出当前已加载的技能
 *                      左栏 = 可模糊筛选的列表（最近用过的排前面）
 *                      右栏 = 选中技能的详情（描述 / 来源 / 路径 / 行数）
 *   Enter            → 把 /skill:<名字> 填进聊天框（不发送，主人自己补参数）
 *   Ctrl+Enter       → 直接发给 agent（省一步）
 *   Ctrl+O           → 在编辑器里打开这个技能的 SKILL.md（可改，改完写回）
 *   Esc / Ctrl+C     → 关窗
 *
 * 技能来源：ctx.getSystemPromptOptions().skills（会话真正加载的那批），
 * 取不到时退回去扫 ~/.pi/agent/skills 和 ~/.agents/skills 目录。
 * 最近使用记录存在 ~/.cache/pi/skills-picker-recent.json（本机状态，不进仓库）。
 */

import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import type { ExtensionAPI, ExtensionCommandContext, ExtensionContext } from "@earendil-works/pi-coding-agent";
import type { Component, SelectItem, TUI } from "@earendil-works/pi-tui";
import {
	Input,
	SelectList,
	fuzzyFilter,
	matchesKey,
	truncateToWidth,
	visibleWidth,
	wrapTextWithAnsi,
} from "@earendil-works/pi-tui";

const HOME = process.env.HOME ?? os.homedir();
const AGENT_DIR = path.join(HOME, ".pi", "agent");
const RECENT_FILE = path.join(HOME, ".cache", "pi", "skills-picker-recent.json");
const MAX_RECENT = 8;
const MAX_VISIBLE = 10;

interface SkillInfo {
	name: string;
	description: string;
	filePath: string;
	baseDir: string;
	scope: string;
	explicitOnly: boolean;
	bytes: number;
	lines: number;
}

interface PickerResult {
	action: "fill" | "send" | "edit";
	name: string;
}

// ══════════════════════════════════════════════════════════
//  小工具喵~
// ══════════════════════════════════════════════════════════

function shortenHome(p: string): string {
	return p.startsWith(HOME) ? `~${p.slice(HOME.length)}` : p;
}

function fmtBytes(n: number): string {
	if (n < 1024) return `${n} B`;
	if (n < 1024 * 1024) return `${(n / 1024).toFixed(1)} KB`;
	return `${(n / 1024 / 1024).toFixed(1)} MB`;
}

function fileStats(filePath: string): { bytes: number; lines: number } {
	try {
		const text = fs.readFileSync(filePath, "utf8");
		return { bytes: Buffer.byteLength(text, "utf8"), lines: text.split("\n").length };
	} catch {
		return { bytes: 0, lines: 0 };
	}
}

function scopeLabel(scope: string): string {
	if (scope === "user") return "用户";
	if (scope === "project") return "项目";
	if (scope === "temporary") return "临时";
	return scope || "未知";
}

// 最近使用记录喵~（本机状态，读写失败也不影响功能）
function loadRecent(): string[] {
	try {
		const raw = JSON.parse(fs.readFileSync(RECENT_FILE, "utf8"));
		if (Array.isArray(raw?.recent)) return raw.recent.filter((n: unknown) => typeof n === "string");
	} catch {
		// 没记录就空着喵~
	}
	return [];
}

function saveRecent(name: string): void {
	try {
		const recent = [name, ...loadRecent().filter((n) => n !== name)].slice(0, MAX_RECENT);
		fs.mkdirSync(path.dirname(RECENT_FILE), { recursive: true });
		fs.writeFileSync(RECENT_FILE, JSON.stringify({ recent }, null, 2));
	} catch {
		// 写不了就算了喵~
	}
}

// ══════════════════════════════════════════════════════════
//  收集技能喵~
// ══════════════════════════════════════════════════════════

function collectSkills(ctx: ExtensionContext): SkillInfo[] {
	// 1) 会话真正加载的技能（最准）
	try {
		const opts = (ctx as any).getSystemPromptOptions?.();
		const list = opts?.skills;
		if (Array.isArray(list) && list.length > 0) {
			return list
				.map((s: any): SkillInfo => {
					const filePath = String(s.filePath ?? "");
					const stat = fileStats(filePath);
					return {
						name: String(s.name ?? ""),
						description: String(s.description ?? ""),
						filePath,
						baseDir: String(s.baseDir ?? ""),
						scope: String(s.sourceInfo?.scope ?? ""),
						explicitOnly: Boolean(s.disableModelInvocation),
						bytes: stat.bytes,
						lines: stat.lines,
					};
				})
				.filter((s) => s.name.length > 0)
				.sort((a, b) => a.name.localeCompare(b.name));
		}
	} catch {
		// 没这个接口就往下兜底喵~
	}

	// 2) 兜底：扫目录里的 SKILL.md
	const found: SkillInfo[] = [];
	const seen = new Set<string>();
	for (const dir of [path.join(AGENT_DIR, "skills"), path.join(HOME, ".agents", "skills")]) {
		let entries: fs.Dirent[] = [];
		try {
			entries = fs.readdirSync(dir, { withFileTypes: true });
		} catch {
			continue;
		}
		for (const entry of entries) {
			if (!entry.isDirectory() || seen.has(entry.name)) continue;
			const file = path.join(dir, entry.name, "SKILL.md");
			if (!fs.existsSync(file)) continue;
			seen.add(entry.name);
			let description = "";
			let explicitOnly = false;
			try {
				const head = fs.readFileSync(file, "utf8").slice(0, 2000);
				const m = head.match(/^---\s*\n([\s\S]*?)\n---/);
				if (m) {
					const dm = m[1].match(/^description:\s*(.+)$/m);
					if (dm) description = dm[1].trim().replace(/^["']|["']$/g, "");
					if (/^disable-model-invocation:\s*true/m.test(m[1])) explicitOnly = true;
				}
			} catch {
				// 读不到描述也没关系喵~
			}
			const stat = fileStats(file);
			found.push({
				name: entry.name,
				description,
				filePath: file,
				baseDir: path.dirname(file),
				scope: "user",
				explicitOnly,
				bytes: stat.bytes,
				lines: stat.lines,
			});
		}
	}
	return found.sort((a, b) => a.name.localeCompare(b.name));
}

// ══════════════════════════════════════════════════════════
//  悬浮选择窗喵~
// ══════════════════════════════════════════════════════════

function padTo(text: string, width: number): string {
	const w = visibleWidth(text);
	if (w >= width) return truncateToWidth(text, width);
	return text + " ".repeat(width - w);
}

class SkillsOverlay implements Component {
	capturesViewportInput = true;

	private input: Input;
	private list: SelectList;
	private theme: any;
	private tui: TUI;
	private done: (value: PickerResult | null) => void;
	private byName = new Map<string, SkillInfo>();
	private recent: string[];
	private maxBody: number;

	constructor(
		tui: TUI,
		theme: any,
		private skills: SkillInfo[],
		recent: string[],
		initialFilter: string,
		done: (value: PickerResult | null) => void,
	) {
		this.tui = tui;
		this.theme = theme;
		this.done = done;
		this.recent = recent;
		for (const s of skills) this.byName.set(s.name, s);

		// 终端高度预算：上下边框 + 筛选行 + 分隔线 + 提示行 = 6 行
		const rows = process.stdout.rows ?? 40;
		this.maxBody = Math.max(4, Math.floor(rows * 0.75) - 6);

		this.input = new Input({ prompt: "󰈲 ", placeholder: "输入关键字筛选技能…" });
		if (initialFilter.trim()) this.input.setValue(initialFilter);
		this.input.onSubmit = () => {
			const picked = this.list.getSelectedItem();
			if (picked) this.done({ action: "fill", name: picked.value });
		};
		this.input.onEscape = () => this.done(null);

		this.list = this.buildList(initialFilter);
	}

	private orderOf(name: string): number {
		const i = this.recent.indexOf(name);
		return i === -1 ? MAX_RECENT : i;
	}

	private buildItems(): SelectItem[] {
		return this.skills.map((s) => {
			const isRecent = this.recent.includes(s.name);
			return {
				value: s.name,
				label: `${isRecent ? "󰥔" : " "} ${s.name}`,
				description: s.explicitOnly ? `[仅手动] ${s.description}` : s.description,
			};
		});
	}

	private buildList(filter: string): SelectList {
		const th = this.theme;
		const query = filter.trim();
		const items = this.buildItems();
		let filtered: SelectItem[];
		if (query) {
			filtered = fuzzyFilter(items, query, (item) => {
				const info = this.byName.get(item.value);
				return `${item.label} ${item.description ?? ""} ${info?.filePath ?? ""} ${scopeLabel(info?.scope ?? "")}`;
			});
		} else {
			// 无筛选时最近用过的排前面，其余按名字喵~
			filtered = [...items].sort(
				(a, b) => this.orderOf(a.value) - this.orderOf(b.value) || a.value.localeCompare(b.value),
			);
		}
		const visible = Math.max(1, Math.min(filtered.length, MAX_VISIBLE, this.maxBody));
		const list = new SelectList(filtered, visible, {
			selectedPrefix: (t: string) => th.fg("accent", t),
			selectedText: (t: string) => th.fg("accent", t),
			description: (t: string) => th.fg("muted", t),
			scrollInfo: (t: string) => th.fg("dim", t),
			noMatch: (t: string) => th.fg("warning", t),
		});
		list.onSelect = (item) => this.done({ action: "fill", name: item.value });
		list.onCancel = () => this.done(null);
		return list;
	}

	handleInput(data: string): void {
		// Esc / Ctrl+C 直接关窗喵~
		if (matchesKey(data, "ctrl+c")) {
			this.done(null);
			return;
		}

		const current = this.list.getSelectedItem();

		// Ctrl+Enter → 直接发送
		if (matchesKey(data, "ctrl+enter")) {
			if (current) this.done({ action: "send", name: current.value });
			return;
		}

		// Ctrl+O → 在编辑器里打开 SKILL.md
		if (matchesKey(data, "ctrl+o")) {
			if (current) this.done({ action: "edit", name: current.value });
			return;
		}

		// 上下翻列表（Enter 交给 Input 的 onSubmit 处理）
		if (
			matchesKey(data, "up") ||
			matchesKey(data, "down") ||
			matchesKey(data, "pageUp") ||
			matchesKey(data, "pageDown")
		) {
			this.list.handleInput(data);
			this.tui.requestRender();
			return;
		}

		const before = this.input.getValue();
		this.input.handleInput(data);
		const after = this.input.getValue();
		if (after !== before) this.list = this.buildList(after);
		this.tui.requestRender();
	}

	invalidate(): void {
		this.input.invalidate();
		this.list.invalidate();
	}

	/** 右栏详情喵~ */
	private detailLines(width: number): string[] {
		const th = this.theme;
		const item = this.list.getSelectedItem();
		if (!item) return [th.fg("dim", " 没有选中的技能")];
		const info = this.byName.get(item.value);
		if (!info) return [th.fg("dim", " (没有详情)")];

		const out: string[] = [];
		out.push(th.fg("accent", ` 󰧑 ${info.name}`));
		out.push("");

		const desc = info.description || "（这个技能没有写描述喵~）";
		for (const line of wrapTextWithAnsi(desc, Math.max(10, width - 2))) {
			out.push(th.fg("text", ` ${line}`));
		}
		out.push("");

		const tag = info.explicitOnly ? "仅 /skill: 手动调用" : "模型可自动调用";
		out.push(th.fg("dim", " 来源  ") + th.fg("muted", scopeLabel(info.scope)));
		out.push(th.fg("dim", " 调用  ") + th.fg("muted", tag));

		const rel = shortenHome(info.filePath || info.baseDir);
		const pathLines = wrapTextWithAnsi(rel, Math.max(10, width - 2));
		pathLines.forEach((l, i) => {
			out.push(th.fg("dim", i === 0 ? " 路径  " : "       ") + th.fg("muted", l));
		});
		out.push(th.fg("dim", ` ${info.lines} 行 · ${fmtBytes(info.bytes)}`));

		return out;
	}

	render(width: number): string[] {
		const th = this.theme;
		const inner = Math.max(20, width - 2);
		const border = (s: string) => th.fg("borderAccent", s);

		const title = ` 󰧑 技能 ${this.skills.length} 个 `;
		const dashes = Math.max(0, width - 3 - visibleWidth(title));

		const lines: string[] = [];
		lines.push(border("╭─") + th.fg("accent", title) + border(`${"─".repeat(dashes)}╮`));

		const row = (content: string) =>
			border("│") + padTo(truncateToWidth(content, inner), inner) + border("│");

		// 筛选输入行
		for (const line of this.input.render(inner)) lines.push(row(line));

		// 分隔线
		lines.push(border(`├${"─".repeat(inner)}┤`));

		// 主体：够宽就左右两栏喵~
		if (inner >= 72) {
			const detailW = Math.min(48, Math.floor(inner * 0.42));
			const listW = inner - detailW - 3; // " │ " 三格
			const listLines = this.list.render(Math.max(20, listW - 1));
			const detail = this.detailLines(detailW).slice(0, this.maxBody);
			const height = Math.max(listLines.length, detail.length);
			for (let i = 0; i < height; i++) {
				const left = i < listLines.length ? ` ${listLines[i]}` : "";
				const right = i < detail.length ? detail[i] : "";
				const cell =
					padTo(truncateToWidth(left, listW), listW) +
					" " +
					border("│") +
					" " +
					padTo(truncateToWidth(right, detailW), detailW);
				lines.push(row(cell));
			}
		} else {
			// 窄终端：只画列表，选中项的描述靠 SelectList 自己显示
			const listLines = this.list.render(inner - 2);
			if (listLines.length === 0) lines.push(row(th.fg("dim", " 没有技能喵~")));
			else for (const line of listLines) lines.push(row(` ${line}`));
		}

		// 分隔线 + 底部提示
		lines.push(border(`├${"─".repeat(inner)}┤`));
		lines.push(row(th.fg("dim", " ↑↓ 选择 · Enter 填入 · ^Enter 发送 · ^O 编辑 · Esc 取消")));
		lines.push(border(`╰${"─".repeat(inner)}╯`));

		return lines;
	}
}

// ══════════════════════════════════════════════════════════
//  扩展入口喵~
// ══════════════════════════════════════════════════════════

export default function (pi: ExtensionAPI) {
	pi.registerCommand("skills", {
		description: "弹出悬浮技能选择窗，选中后填进输入框（不直接发送）",
		handler: async (args: string, ctx: ExtensionCommandContext) => {
			if (ctx.mode !== "tui") {
				ctx.ui.notify("skills 需要交互模式喵~", "error");
				return;
			}

			const skills = collectSkills(ctx);
			if (skills.length === 0) {
				ctx.ui.notify("没有找到技能喵~", "warning");
				return;
			}

			const recent = loadRecent();
			const picked = await ctx.ui.custom<PickerResult | null>(
				(tui, theme, _kb, done) => new SkillsOverlay(tui, theme, skills, recent, args, done),
				{
					overlay: true,
					overlayOptions: {
						anchor: "center",
						width: "75%",
						minWidth: 56,
						maxHeight: "80%",
					},
				},
			);

			if (!picked) return;
			saveRecent(picked.name);

			if (picked.action === "send") {
				pi.sendUserMessage(`/skill:${picked.name} `, { expandPromptTemplates: true });
				ctx.ui.notify(`已发送 /skill:${picked.name}`, "info");
				return;
			}

			if (picked.action === "edit") {
				const info = skills.find((s) => s.name === picked.name);
				if (!info) return;
				let content = "";
				try {
					content = fs.readFileSync(info.filePath, "utf8");
				} catch {
					ctx.ui.notify(`读不到 ${shortenHome(info.filePath)} 喵~`, "error");
					return;
				}
				const edited = await ctx.ui.editor(`${info.name} · ${shortenHome(info.filePath)}`, content);
				if (edited === undefined || edited === content) return;
				try {
					fs.writeFileSync(info.filePath, edited);
					ctx.ui.notify(`已保存 ${shortenHome(info.filePath)} 喵~`, "info");
				} catch (err) {
					ctx.ui.notify(`保存失败：${err instanceof Error ? err.message : String(err)}`, "error");
				}
				return;
			}

			// 只填进输入框，不直接发给 agent 喵~
			const snippet = `/skill:${picked.name} `;
			const current = ctx.ui.getEditorText().trim();
			ctx.ui.setEditorText(current ? `/skill:${picked.name} ${current}` : snippet);
			ctx.ui.notify(`已填入 ${snippet.trim()}（补好参数再按 Enter 发送）`, "info");
		},
	});
}
