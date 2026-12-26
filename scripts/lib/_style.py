#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""shared 输出风格喵~ ✦ rich + Catppuccin Mocha

scripts/lib/ 下共享，供 updater/*.py、sync/*.py、daily_update.py 使用喵~
只保留真正用到的核心：彩色文本 / 状态行 / 表格 / 进度条 + gum 交互桥喵~
"""

import re
import sys
import time
import getpass
import shutil
import subprocess
from contextlib import contextmanager
from pathlib import Path

try:
    from rich.console import Console
    from rich.rule import Rule
    from rich.table import Table
    from rich.text import Text
    from rich.theme import Theme
    from rich.progress import (
        BarColumn,
        DownloadColumn,
        MofNCompleteColumn,
        Progress,
        SpinnerColumn,
        TextColumn,
        TimeRemainingColumn,
        TransferSpeedColumn,
        track as _track,
    )
except ImportError:
    print("请先安装 rich 库: pip install rich 或 uv pip install rich")
    sys.exit(1)


# ✦ Catppuccin Mocha 完整调色板喵~
MOCHA = {
    "base":     "#1e1e2e",
    "mantle":   "#181825",
    "crust":    "#11111b",
    "surface0": "#313244",
    "surface1": "#45475a",
    "surface2": "#585b70",
    "overlay0": "#6c7086",
    "overlay1": "#7f849c",
    "overlay2": "#9399b2",
    "text":     "#cdd6f4",
    "subtext0": "#a6adc8",
    "subtext1": "#bac2de",
    "subtext2": "#a6adc8",
    "lavender": "#b4befe",
    "blue":     "#89b4fa",
    "sapphire": "#74c7ec",
    "sky":      "#89dceb",
    "teal":     "#94e2d5",
    "green":    "#a6e3a1",
    "yellow":   "#f9e2af",
    "peach":    "#fab387",
    "maroon":   "#eba0ac",
    "red":      "#f38ba8",
    "mauve":    "#cba6f7",
    "pink":     "#f5c2e7",
    "flamingo": "#f2cdcd",
    "rose":     "#f5c2e7",
}

# 常用别名喵~ (老代码继续用这些名字)
MAUVE = MOCHA["mauve"]
LAV   = MOCHA["lavender"]
PINK  = MOCHA["pink"]
GREEN = MOCHA["green"]
PEACH = MOCHA["peach"]
RED   = MOCHA["red"]
BLUE  = MOCHA["blue"]
SKY   = MOCHA["sky"]
TEAL  = MOCHA["teal"]
YELLOW = MOCHA["yellow"]
SAPP  = MOCHA["sapphire"]
SUB   = MOCHA["subtext0"]
OVER  = MOCHA["overlay0"]

# ✦ 把整个调色板注册成 rich 主题, 让样式名直接可用喵~ 如 "[mauve]hi[/]"
console = Console(theme=Theme(MOCHA))

HOME = Path.home()
GUM = shutil.which("gum")


# ── 小工具喵~ ─────────────────────────────────────────────

def blank(n: int = 1) -> None:
    """空行喵~"""
    for _ in range(n):
        console.print()


def human_duration(seconds) -> str:
    """秒数变成 1m32s 这种喵~"""
    seconds = max(0.0, float(seconds or 0))
    if seconds < 1:
        return f"{seconds * 1000:.0f}ms"
    if seconds < 60:
        return f"{seconds:.1f}s"
    minutes, sec = divmod(int(seconds), 60)
    if minutes < 60:
        return f"{minutes}m{sec:02d}s"
    hours, minutes = divmod(minutes, 60)
    return f"{hours}h{minutes:02d}m"


# 小标记喵~ ✓ ✦ ⚠ ✗ →
_MARKS = {
    "ok":   f"[{GREEN}]✓[/]",
    "info": f"[{MAUVE}]✦[/]",
    "warn": f"[{PEACH}]⚠[/]",
    "err":  f"[{RED}]✗[/]",
    "skip": f"[{OVER}]→[/]",
    "new":  f"[{GREEN}]＋[/]",
    "upd":  f"[{BLUE}]↻[/]",
    "del":  f"[{RED}]－[/]",
    "q":    f"[{SAPP}]?[/]",
    "wait": f"[{YELLOW}]…[/]",
    "run":  f"[{TEAL}]▶[/]",
    "star": f"[bold {PINK}]★[/]",
}

# 状态别名喵~ 让调用方用英文/中文都行
_STATUS_ALIASES = {
    "success": "ok", "succeed": "ok", "pass": "ok",
    "error": "err", "fail": "err", "failed": "err",
    "update": "upd", "updated": "upd", "mod": "upd",
    "add": "new", "added": "new", "create": "new",
    "remove": "del", "removed": "del", "delete": "del", "pruned": "del",
    "question": "q", "ask": "q",
    "progress": "wait", "busy": "wait",
    "running": "run", "start": "run",
    "done": "star", "finish": "star",
}


def mark(status: str = "info") -> str:
    """拿到某个状态的小标记喵~"""
    key = _STATUS_ALIASES.get(status, status)
    return _MARKS.get(key, _MARKS["info"])


# ── 基础输出 ──────────────────────────────────────────────

def header(title: str, desc: str = "", color: str = MAUVE) -> None:
    """标题栏：第一行工具名，第二行说明喵~"""
    console.print(f"[bold {color}]✦ {title}[/]")
    if desc:
        console.print(f"[dim {SUB}]  {desc}[/]")
    console.print()


def step(msg: str, status: str = "ok") -> None:
    """一行步骤输出，左边带小标记喵~"""
    console.print(f"  {mark(status)} {msg}")


def warn(msg: str) -> None:
    """警告一行喵~"""
    step(msg, "warn")


def err(msg: str) -> None:
    """错误一行喵~"""
    step(msg, "err")


def done(msg: str = "完成啦~") -> None:
    """收尾的可爱一行喵~"""
    console.print()
    console.print(f"[bold {MAUVE}]  {msg} ✦[/]")


def summary(rows, color: str = MAUVE) -> None:
    """收尾统计喵~ rows 是 (标签, 值) 列表, 用 · 串起来"""
    parts = [f"{dim(label)} [{color}]{value}[/]" for label, value in rows]
    console.print()
    console.print("  " + f"  {dim('·')}  ".join(parts))


# ── 文字着色喵~ ─────────────────────────────────────────

def path(p) -> str:
    """路径染成薰衣草色喵~"""
    return f"[{LAV}]{p}[/]"


def hl(text) -> str:
    """重点内容染成粉紫喵~"""
    return f"[{PINK}]{text}[/]"


def dim(text) -> str:
    """次要信息压暗喵~"""
    return f"[{OVER}]{text}[/]"


def code(text) -> str:
    """命令/代码染成薰衣草色喵~"""
    return f"[bold {LAV}]{text}[/]"


# ── 分组 / 表格 ─────────────────────────────────────────

def hr(char: str = "─", width: int | None = None) -> None:
    """一条分隔线喵~"""
    if char == "─":
        console.print(Rule(style=OVER))
    else:
        console.print(dim(char * (width or console.width)))


def section(title: str, subtitle: str = "") -> None:
    """带标题的分隔线喵~ 用来分组步骤"""
    console.print()
    label = f"[bold {MAUVE}]{title}[/]"
    if subtitle:
        label += f" [dim {SUB}]{subtitle}[/]"
    console.print(Rule(label, style=OVER, align="left"))


def table(title: str = "", headers=(), rows=(), color: str = MAUVE) -> None:
    """带边框的小表格喵~"""
    t = Table(
        title=f"[bold {color}]{title}[/]" if title else None,
        header_style=f"bold {color}",
        border_style=color,
        title_justify="left",
        expand=False,
    )
    for h in headers:
        t.add_column(h, style=SUB)
    for row in rows:
        t.add_row(*(cell if isinstance(cell, (str, Text)) else str(cell) for cell in row))
    console.print(t)


# ── 交互（优先走 gum，退回 rich）喵~ ─────────────────────

def _plain(text) -> str:
    """把 rich markup 剥成纯文本喵~ 给 gum 显示用"""
    return re.sub(r"\[/?[a-zA-Z#][^\]]*\]", "", str(text))


def gum_ready() -> bool:
    """gum 在且是交互终端 → 交互交给 gum 喵~"""
    return bool(GUM) and console.is_terminal and sys.stdin.isatty()


def _gum(*args: str) -> subprocess.CompletedProcess:
    """跑一条 gum 命令喵~ 只收 stdout，stderr 必须留给终端！

    gum 的界面（菜单/输入框/确认框）是画在 stderr 上的，
    如果连 stderr 一起 capture，界面就全进管道看不见了，
    表现为「菜单不出来、卡死」喵~
    """
    return subprocess.run([GUM, *args], stdout=subprocess.PIPE, text=True)


def ask(question: str, default: str = "", secret: bool = False) -> str:
    """文本输入喵~ secret=True 时隐藏输入，交互优先交给 gum"""
    if gum_ready():
        args = ["input",
                "--prompt", f"{_plain(question)} ",
                "--prompt.foreground", MAUVE,
                "--placeholder.foreground", OVER]
        if default:
            args += ["--value", default]
        if secret:
            args += ["--password"]
        reply = _gum(*args).stdout.strip()
        return reply or default

    # ✦ gum 不在或不是终端：退回 rich 喵~
    suffix = f"[{SUB}]({default})[/]" if default else ""
    prompt = f"  {dim('?')} {question} {suffix} "
    if secret:
        reply = getpass.getpass(prompt)
    else:
        reply = console.input(prompt)
    reply = reply.strip()
    return reply or default


def choose(question: str, options, default: int = 0):
    """单选菜单喵~ options 是字符串列表, 返回选中项"""
    options = list(options)
    if not options:
        return None
    if gum_ready():
        res = _gum("choose", "--header", _plain(question),
                   "--header.foreground", PINK,
                   "--cursor", "❯ ", "--cursor.foreground", MAUVE,
                   "--selected.foreground", MOCHA["base"],
                   "--selected.background", MOCHA["surface2"],
                   "--height", str(min(len(options), 10)), "--limit", "1",
                   *options)
        reply = res.stdout.strip()
        return reply if reply in options else options[default]

    console.print(f"  {dim('?')} {question}")
    for i, opt in enumerate(options):
        cur = f"[bold {MAUVE}]❯[/]" if i == default else " "
        console.print(f"    {cur} [{SUB}]{i + 1}[/] {opt}")
    while True:
        reply = console.input(f"  {dim('选择 1-%d [%d]:' % (len(options), default + 1))} ").strip()
        if not reply:
            return options[default]
        try:
            idx = int(reply) - 1
            if 0 <= idx < len(options):
                return options[idx]
        except ValueError:
            pass
        console.print(f"  {dim('请输入 1-%d 喵~' % len(options))}")


def choose_multi(question: str, options, defaults=()) -> list:
    """多选菜单喵~ 返回选中项列表"""
    options = list(options)
    if not options:
        return []
    if gum_ready():
        args = ["choose", "--no-limit", "--header", _plain(question),
                "--header.foreground", PINK,
                "--cursor", "❯ ", "--cursor.foreground", MAUVE,
                "--selected.foreground", MOCHA["base"],
                "--selected.background", MOCHA["surface2"],
                "--height", str(min(len(options), 10))]
        if defaults:
            args += ["--selected", ",".join(defaults)]
        res = _gum(*args, *options)
        return [l for l in res.stdout.splitlines() if l]

    picked = set(defaults)
    console.print(f"  {dim('?')} {question}")
    for i, opt in enumerate(options):
        cur = f"[bold {MAUVE}]❯[/]" if opt in picked else " "
        console.print(f"    {cur} [{SUB}]{i + 1}[/] {opt}")
    while True:
        reply = console.input(f"  {dim('选择(逗号分隔, 回车确认):')} ").strip()
        if not reply:
            return [o for o in options if o in picked]
        if reply in ("a", "all", "*"):
            picked = set(options)
            continue
        for part in reply.replace(" ", "").split(","):
            try:
                idx = int(part) - 1
            except ValueError:
                continue
            if 0 <= idx < len(options):
                opt = options[idx]
                if opt in picked:
                    picked.discard(opt)
                else:
                    picked.add(opt)


def confirm(question: str, default: bool = True) -> bool:
    """确认框喵~ 默认 Y, 回车即确认。返回 True/False"""
    if gum_ready():
        res = _gum("confirm", _plain(question),
                   "--default=" + ("true" if default else "false"),
                   "--affirmative", "Y", "--negative", "n",
                   "--prompt.foreground", MOCHA["text"],
                   "--selected.foreground", MOCHA["base"],
                   "--selected.background", MOCHA["surface2"],
                   "--unselected.foreground", SUB)
        return res.returncode == 0

    suffix = "[Y/n]" if default else "[y/N]"
    while True:
        reply = console.input(f"  {dim(suffix)} {question} ").strip().lower()
        if reply == "":
            return default
        if reply in ("y", "yes"):
            return True
        if reply in ("n", "no"):
            return False
        console.print(f"  {dim('请回答 y 或 n 喵~')}")


# ── 进度条喵~ ────────────────────────────────────────────

def make_progress() -> Progress:
    """Mocha 配色的下载进度条喵~"""
    return Progress(
        TextColumn(f"[bold {LAV}]{{task.fields[filename]}}", justify="right"),
        BarColumn(complete_style=MAUVE, finished_style=GREEN, pulse_style=PINK),
        DownloadColumn(),
        TransferSpeedColumn(),
        TimeRemainingColumn(),
        console=console,
    )


def make_count_progress() -> Progress:
    """计数型进度条喵~ 适合 `1/10` 这种任务"""
    return Progress(
        SpinnerColumn(style=MAUVE),
        TextColumn(f"[bold {LAV}]{{task.description}}[/]"),
        BarColumn(complete_style=MAUVE, finished_style=GREEN, pulse_style=PINK),
        MofNCompleteColumn(),
        TimeRemainingColumn(),
        console=console,
    )


def count_task(description: str, total: int):
    """开一个计数进度条并返回 (progress, task_id) 喵~
    用 `with progress: ... progress.advance(task)` 推进"""
    progress = make_count_progress()
    progress.start()
    return progress, progress.add_task(description, total=total)


def track(sequence, description: str = "处理中", total: int | None = None):
    """一行进度条跑序列喵~ for item in track(items, '同步'): ..."""
    return _track(
        sequence,
        description=f"[bold {LAV}]{description}[/]",
        total=total,
        console=console,
    )


@contextmanager
def progress_task(description: str, total: int = 100, unit: str = "%"):
    """计数进度上下文喵~ 进入后 yield task_id, 外面用 progress.advance(task)"""
    progress = Progress(
        SpinnerColumn(style=MAUVE),
        TextColumn(f"[bold {LAV}]{{task.description}}[/]"),
        BarColumn(complete_style=MAUVE, finished_style=GREEN, pulse_style=PINK),
        MofNCompleteColumn(),
        TimeRemainingColumn(),
        console=console,
    )
    with progress:
        yield progress.add_task(description, total=total)


@contextmanager
def timed(label: str, status: str = "ok"):
    """计时块喵~ 结束后打印耗时"""
    start = time.perf_counter()
    try:
        yield
    finally:
        step(f"{label} {dim('用时')} {hl(human_duration(time.perf_counter() - start))}", status)


@contextmanager
def spinner(msg: str, color: str = MAUVE):
    """转圈圈的等待提示喵~ 用 with spinner('...'): 包住耗时操作"""
    status = console.status(f"[{color}]{msg}[/]", spinner="dots")
    status.start()
    try:
        yield
    finally:
        status.stop()
