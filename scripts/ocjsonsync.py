#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""ocjsonsync — 同步 opencode 配置到 dotfiles 喵~ ✦"""

import json
import os
import sys
from pathlib import Path

# ✦ 紫色系调色板 (Catppuccin Mocha 的 mauve/lavender 喵~)
_PURPLE = "\033[38;5;141m"   # mauve 淡紫
_LAV    = "\033[38;5;147m"   # lavender 薰衣草
_PINK   = "\033[38;5;176m"   # pink 粉紫
_GREEN  = "\033[38;5;114m"   # 薄荷绿 (成功)
_RED    = "\033[38;5;210m"   # 鲑鱼红 (错误)
_DIM    = "\033[2m"
_BOLD   = "\033[1m"
_RESET  = "\033[0m"


def _style(text: str, *codes: str) -> str:
    """给文字上色喵~ 输出不是终端时自动去色，避免乱码"""
    if not (sys.stdout.isatty() and not os.environ.get("NO_COLOR")):
        return text
    return "".join(codes) + text + _RESET


def _step(msg: str, status: str = "ok") -> None:
    """一行步骤输出，左边带小标记喵~"""
    marks = {
        "ok":   _style("✓", _GREEN),
        "info": _style("✦", _PURPLE),
        "warn": _style("⚠", _PINK),
        "err":  _style("✗", _RED),
    }
    print(f"  {marks.get(status, marks['info'])} {msg}")


def main():
    src = Path.home() / ".config/opencode/opencode.json"
    dst = Path("./config/opencode/opencode.json")

    # ✦ 标题栏
    print(_style("✦ ocjsonsync", _BOLD, _PURPLE))
    print(_style("  同步 opencode 配置到 dotfiles 喵~", _DIM, _LAV))
    print()

    if not src.exists():
        _step(f"找不到源文件: {src}", "err")
        sys.exit(1)

    # 读取配置
    with src.open("r", encoding="utf-8") as f:
        cfg = json.load(f)
    _step(f"已读取: {src}", "info")

    # 移除 provider / providers
    removed = [k for k in ("provider", "providers") if k in cfg]
    for k in removed:
        cfg.pop(k)
    if removed:
        _step(f"已移除: {', '.join(removed)}")
    else:
        _step("没有 provider/providers，无需移除", "info")

    # 确保目标目录存在
    dst.parent.mkdir(parents=True, exist_ok=True)

    # 写入处理后的配置
    with dst.open("w", encoding="utf-8") as f:
        json.dump(cfg, f, indent=2, ensure_ascii=False)
    _step(f"已保存: {dst}")

    print()
    print(_style("  完成啦~ ✦", _BOLD, _PURPLE))


if __name__ == "__main__":
    main()
