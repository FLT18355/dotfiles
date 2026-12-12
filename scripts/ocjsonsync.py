#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""ocjsonsync — 同步 opencode 配置到 dotfiles 喵~ ✦"""

import json
import os
import sys
from pathlib import Path


# ✦ Catppuccin Mocha 真彩调色板喵~ 24-bit RGB，跟主题一模一样
def _rgb(r: int, g: int, b: int) -> str:
    return f"\033[38;2;{r};{g};{b}m"


_MAUVE = _rgb(0xCB, 0xA6, 0xF7)  # mauve     #cba6f7 淡紫
_LAV   = _rgb(0xB4, 0xBE, 0xFE)  # lavender  #b4befe 薰衣草
_PINK  = _rgb(0xF5, 0xC2, 0xE7)  # pink      #f5c2e7 粉紫
_GREEN = _rgb(0xA6, 0xE3, 0xA1)  # green     #a6e3a1 薄荷绿
_PEACH = _rgb(0xFA, 0xB3, 0x87)  # peach     #fab387 蜜桃 (警告)
_RED   = _rgb(0xF3, 0x8B, 0xA8)  # red       #f38ba8 鲑鱼红
_SUB   = _rgb(0xA6, 0xAD, 0xC8)  # subtext0  #a6adc8 次级文字
_OVER  = _rgb(0x6C, 0x70, 0x86)  # overlay0  #6c7086 暗淡文字
_DIM   = "\033[2m"
_BOLD  = "\033[1m"
_RESET = "\033[0m"


def _style(text: str, *codes: str) -> str:
    """给文字上色喵~ 输出不是终端时自动去色，避免乱码"""
    if not (sys.stdout.isatty() and not os.environ.get("NO_COLOR")):
        return text
    return "".join(codes) + text + _RESET


def _path(p) -> str:
    """路径单独染成薰衣草色喵~"""
    return _style(str(p), _LAV)


def _step(msg: str, status: str = "ok") -> None:
    """一行步骤输出，左边带小标记喵~"""
    marks = {
        "ok":   _style("✓", _GREEN),
        "info": _style("✦", _MAUVE),
        "warn": _style("⚠", _PEACH),
        "err":  _style("✗", _RED),
    }
    print(f"  {marks.get(status, marks['info'])} {msg}")


def main():
    src = Path.home() / ".config/opencode/opencode.json"
    dst = Path("./config/opencode/opencode.json")

    # ✦ 标题栏
    print(_style("✦ ocjsonsync", _BOLD, _MAUVE))
    print(_style("  同步 opencode 配置到 dotfiles 喵~", _DIM, _SUB))
    print()

    if not src.exists():
        _step(f"找不到源文件: {_path(src)}", "err")
        sys.exit(1)

    # 读取配置
    with src.open("r", encoding="utf-8") as f:
        cfg = json.load(f)
    _step(f"已读取: {_path(src)}", "info")

    # 移除 provider / providers
    removed = [k for k in ("provider", "providers") if k in cfg]
    for k in removed:
        cfg.pop(k)
    if removed:
        _step(f"已移除: {_style(', '.join(removed), _PINK)}")
    else:
        _step(f"没有 {_style('provider/providers', _OVER)}，无需移除", "info")

    # 确保目标目录存在
    dst.parent.mkdir(parents=True, exist_ok=True)

    # 写入处理后的配置
    with dst.open("w", encoding="utf-8") as f:
        json.dump(cfg, f, indent=2, ensure_ascii=False)
    _step(f"已保存: {_path(dst)}")

    print()
    print(_style("  完成啦~ ✦", _BOLD, _MAUVE))


if __name__ == "__main__":
    main()
