#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""updater 公共输出风格喵~ ✦ 与 ocjsonsync.py 一致：Catppuccin Mocha"""

import sys

try:
    from rich.console import Console
    from rich.progress import (
        BarColumn,
        DownloadColumn,
        Progress,
        TextColumn,
        TimeRemainingColumn,
        TransferSpeedColumn,
    )
except ImportError:
    print("请先安装 rich 库: pip install rich 或 uv pip install rich")
    sys.exit(1)

# ✦ Catppuccin Mocha 调色板喵~ 给 rich 用十六进制就够啦
MAUVE = "#cba6f7"  # 主紫
LAV   = "#b4befe"  # 路径
PINK  = "#f5c2e7"  # 高亮
GREEN = "#a6e3a1"  # 成功
PEACH = "#fab387"  # 警告
RED   = "#f38ba8"  # 错误
SUB   = "#a6adc8"  # 次级文字
OVER  = "#6c7086"  # 暗淡文字

console = Console()

# 小标记喵~ ✓ ✦ ⚠ ✗
_MARKS = {
    "ok":   f"[{GREEN}]✓[/]",
    "info": f"[{MAUVE}]✦[/]",
    "warn": f"[{PEACH}]⚠[/]",
    "err":  f"[{RED}]✗[/]",
}


def header(title: str, desc: str = "") -> None:
    """标题栏：第一行工具名，第二行说明喵~"""
    console.print(f"[bold {MAUVE}]✦ {title}[/]")
    if desc:
        console.print(f"[dim {SUB}]  {desc}[/]")
    console.print()


def step(msg: str, status: str = "ok") -> None:
    """一行步骤输出，左边带小标记喵~"""
    console.print(f"  {_MARKS.get(status, _MARKS['info'])} {msg}")


def path(p) -> str:
    """路径染成薰衣草色喵~"""
    return f"[{LAV}]{p}[/]"


def hl(text) -> str:
    """重点内容染成粉紫喵~"""
    return f"[{PINK}]{text}[/]"


def dim(text) -> str:
    """次要信息压暗喵~"""
    return f"[{OVER}]{text}[/]"


def done(msg: str = "完成啦~") -> None:
    """收尾的可爱一行喵~"""
    console.print()
    console.print(f"[bold {MAUVE}]  {msg} ✦[/]")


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
