/**
 * skills-picker — /skills 弹出悬浮技能选择窗喵~
 *
 * 行为：
 *   /skills  → 中间弹出悬浮窗，列出当前已加载的技能（可打字模糊筛选）
 *              ↑↓ 选择 · Enter 确认 · Esc 取消
 *   选中后不会直接发给 agent，而是把 /skill:<名字> 填进聊天框，
 *   主人可以继续补参数再自己按 Enter 发送。
 *
 * 技能来源：ctx.getSystemPromptOptions().skills（会话真正加载的那批），
 * 取不到时退回去扫 ~/.pi/agent/skills 和 ~/.agents/skills 目录。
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
} from "@earendil-works/pi-tui";

const HOME = process.env.HOME ?? os.homedir();
const AGENT_DIR = path.join(HOME, ".pi", "agent");

interface SkillInfo {
	name: string;
	description: string;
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
				.map((s: any) => ({ name: String(s.name ?? ""), description: String(s.description ?? "") }))
				.filter((s: SkillInfo) => s.name.length > 0)
				.sort((a: SkillInfo, b: SkillInfo) => a.name.localeCompare(b.name));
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
			try {
				const head = fs.readFileSync(file, "utf8").slice(0, 2000);
				const m = head.match(/^---\s*\n([\s\S]*?)\n---/);
				if (m) {
					const dm = m[1].match(/^description:\s*(.+)$/m);
					if (dm) description = dm[1].trim().replace(/^["']|["']$/g, "");
				}
			} catch {
				// 读不到描述也没关系喵~
			}
			found.push({ name: entry.name, description });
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

const MAX_VISIBLE = 10;

class SkillsOverlay implements Component {
	capturesViewportInput = true;

	private input: Input;
	private list: SelectList;
	private theme: any;
	private tui: TUI;
	private done: (value: string | null) => void;

	constructor(
		tui: TUI,
		theme: any,
		private items: SelectItem[],
		done: (value: string | null) => void,
	) {
		this.tui = tui;
		this.theme = theme;
		this.done = done;

		this.input = new Input({ prompt: "󰈲 ", placeholder: "输入关键字筛选技能…" });
		this.input.onSubmit = () => {
			const picked = this.list.getSelectedItem();
			if (picked) this.done(picked.value);
		};
		this.input.onEscape = () => this.done(null);

		this.list = this.buildList("");
	}

	private buildList(filter: string): SelectList {
		const th = this.theme;
		const query = filter.trim();
		const filtered = query
			? fuzzyFilter(this.items, query, (item) => `${item.label} ${item.description ?? ""}`)
			: this.items;
		const list = new SelectList(filtered, Math.max(1, Math.min(filtered.length, MAX_VISIBLE)), {
			selectedPrefix: (t: string) => th.fg("accent", t),
			selectedText: (t: string) => th.fg("accent", t),
			description: (t: string) => th.fg("muted", t),
			scrollInfo: (t: string) => th.fg("dim", t),
			noMatch: (t: string) => th.fg("warning", t),
		});
		list.onSelect = (item) => this.done(item.value);
		list.onCancel = () => this.done(null);
		return list;
	}

	handleInput(data: string): void {
		// Esc / Ctrl+C 直接关窗喵~
		if (matchesKey(data, "ctrl+c")) {
			this.done(null);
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

	render(width: number): string[] {
		const th = this.theme;
		const inner = Math.max(20, width - 2);
		const border = (s: string) => th.fg("borderAccent", s);

		const title = " 󰧑 技能 ";
		const dashes = Math.max(0, width - 3 - visibleWidth(title));

		const lines: string[] = [];
		lines.push(border("╭─") + th.fg("accent", title) + border(`${"─".repeat(dashes)}╮`));

		const row = (content: string) =>
			border("│") + padTo(truncateToWidth(content, inner), inner) + border("│");

		// 筛选输入行
		for (const line of this.input.render(inner)) lines.push(row(line));

		// 分隔线
		lines.push(border(`├${"─".repeat(inner)}┤`));

		// 列表
		const listLines = this.list.render(inner - 2);
		if (listLines.length === 0) {
			lines.push(row(th.fg("dim", " 没有技能喵~")));
		} else {
			for (const line of listLines) lines.push(row(` ${line}`));
		}

		// 分隔线 + 底部提示
		lines.push(border(`├${"─".repeat(inner)}┤`));
		lines.push(row(th.fg("dim", " ↑↓ 选择 · Enter 填入输入框 · Esc 取消")));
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
		handler: async (_args: string, ctx: ExtensionCommandContext) => {
			if (ctx.mode !== "tui") {
				ctx.ui.notify("skills 需要交互模式喵~", "error");
				return;
			}

			const skills = collectSkills(ctx);
			if (skills.length === 0) {
				ctx.ui.notify("没有找到技能喵~", "warning");
				return;
			}

			const items: SelectItem[] = skills.map((s) => ({
				value: s.name,
				label: s.name,
				description: s.description,
			}));

			const picked = await ctx.ui.custom<string | null>(
				(tui, theme, _kb, done) => new SkillsOverlay(tui, theme, items, done),
				{
					overlay: true,
					overlayOptions: {
						anchor: "center",
						width: "60%",
						minWidth: 44,
						maxHeight: "70%",
					},
				},
			);

			if (!picked) return;

			// 只填进输入框，不直接发给 agent 喵~
			const snippet = `/skill:${picked} `;
			const current = ctx.ui.getEditorText().trim();
			ctx.ui.setEditorText(current ? `/skill:${picked} ${current}` : snippet);
			ctx.ui.notify(`已填入 ${snippet.trim()}（补好参数再按 Enter 发送）`, "info");
		},
	});
}
