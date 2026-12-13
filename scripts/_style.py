#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""shared 输出风格喵~ ✦ rich + Catppuccin Mocha
scripts/ 下多个脚本共用 (updater/*.py 与 daily_update.py 等)。
与 ocjsonsync.py 的输出风格保持一致喵~
"""

import sys
from contextlib import contextmanager

try:
    from rich.console import Console, Group
    from rich.panel import Panel
    from rich.rule import Rule
    from rich.table import Table
    from rich.theme import Theme
    from rich.text import Text
    from rich.progress import (
        BarColumn,
        DownloadColumn,
        Progress,
        SpinnerColumn,
        TextColumn,
        TimeRemainingColumn,
        TransferSpeedColumn,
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
SUB   = MOCHA["subtext0"]
OVER  = MOCHA["overlay0"]

# 把整个调色板注册成 rich 主题, 让样式名直接可用喵~ 如 "[mauve]hi[/]"
console = Console(theme=Theme(MOCHA))

# 小标记喵~ ✓ ✦ ⚠ ✗ →
_MARKS = {
    "ok":   f"[{GREEN}]✓[/]",
    "info": f"[{MAUVE}]✦[/]",
    "warn": f"[{PEACH}]⚠[/]",
    "err":  f"[{RED}]✗[/]",
    "skip": f"[{OVER}]→[/]",
}


# ── 基础输出 ──────────────────────────────────────────────

def header(title: str, desc: str = "") -> None:
    """标题栏：第一行工具名，第二行说明喵~"""
    console.print(f"[bold {MAUVE}]✦ {title}[/]")
    if desc:
        console.print(f"[dim {SUB}]  {desc}[/]")
    console.print()


def step(msg: str, status: str = "ok") -> None:
    """一行步骤输出，左边带小标记喵~"""
    console.print(f"  {_MARKS.get(status, _MARKS['info'])} {msg}")


def ok(msg: str) -> None:
    """成功一行喵~"""
    step(msg, "ok")


def info(msg: str) -> None:
    """信息一行喵~"""
    step(msg, "info")


def warn(msg: str) -> None:
    """警告一行喵~"""
    step(msg, "warn")


def err(msg: str) -> None:
    """错误一行喵~"""
    step(msg, "err")


def skip(msg: str) -> None:
    """跳过一行喵~"""
    step(msg, "skip")


def hr() -> None:
    """一条分隔线喵~"""
    console.print(Rule(style=OVER))


def section(title: str) -> None:
    """带标题的分隔线喵~ 用来分组步骤"""
    console.print()
    console.print(Rule(f"[bold {MAUVE}]{title}[/]", style=OVER, align="left"))


def done(msg: str = "完成啦~") -> None:
    """收尾的可爱一行喵~"""
    console.print()
    console.print(f"[bold {MAUVE}]  {msg} ✦[/]")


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


def badge(text, color: str = MAUVE) -> str:
    """内联徽章喵~ 如 badge('新', GREEN)"""
    return f"[{color} bold]{text}[/]"


# ── 富文本组件喵~ ────────────────────────────────────────

def panel(content, title: str = "", color: str = MAUVE) -> None:
    """圆角面板喵~ 边框默认为淡紫"""
    console.print(Panel(
        content,
        title=f"[bold {color}]{title}[/]" if title else None,
        border_style=color,
        title_align="left",
    ))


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
        t.add_row(*row)
    console.print(t)


def confirm(question: str, default: bool = True) -> bool:
    """确认框喵~ 默认 Y, 回车即确认。返回 True/False"""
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


@contextmanager
def spinner(msg: str, color: str = MAUVE):
    """转圈圈的等待提示喵~ 用 with spinner('...'): 包住耗时操作"""
    status = console.status(f"[{color}]{msg}[/]", spinner="dots")
    status.start()
    try:
        yield
    finally:
        status.stop()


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
