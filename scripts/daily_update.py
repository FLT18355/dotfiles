#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""daily_update — 每日系统更新喵~ ✦
sudo pacman -Syu 与 brew update 依次运行 → brew upgrade → mise upgrade → 清理各包管理器缓存。
每一步都会先询问用户是否运行(默认 Y)。输出风格复用 scripts/_style.py: rich + Catppuccin Mocha。
"""

import shutil
import subprocess
import sys

from _style import console, header, step, path, dim, hl, done, confirm  # noqa: E402


def run_cmd(cmd: str, desc: str) -> None:
    """单个命令：先确认再运行喵~"""
    if not confirm(f"运行 {dim(cmd)} ?"):
        step(f"跳过: {desc}", "info")
        return
    step(f"运行: {dim(cmd)}", "warn")
    
    # 修复 sudo 密码输入问题：显式传入 stdin=sys.stdin
    try:
        rc = subprocess.run(
            cmd, 
            shell=True, 
            stdin=sys.stdin, 
            stdout=sys.stdout, 
            stderr=sys.stderr
        ).returncode
    except KeyboardInterrupt:
        console.print(f"\n  {dim('操作已取消')}")
        return

    if rc == 0:
        step(f"{desc} 完成")
    else:
        step(f"{desc} 退出码 {rc}", "err")


# ── 各包管理器缓存清理命令喵~ (检测工具, 命令, 描述)
CLEANUPS = [
    ("paccache",    "sudo paccache -r",         "pacman 缓存(保留最近版本)"),
    ("brew",        "brew cleanup --prune=all", "Homebrew 缓存"),
    ("bun",         "bun pm cache rm",          "Bun 包缓存"),
    ("uv",          "uv cache clean",           "uv 工具缓存"),
    ("cargo-sweep", "cargo sweep",              "Cargo 构建缓存"),
    ("npm",         "npm cache clean --force",  "npm 包缓存"),
    ("pnpm",        "pnpm store prune",         "pnpm 内容寻址存储"),
    ("yarn",        "yarn cache clean",         "yarn 包缓存"),
    ("pip",         "pip cache purge",          "pip 缓存"),
    ("go",          "go clean -cache",          "Go 构建缓存"),
]


def clean_caches() -> None:
    """清理各包管理器缓存喵~ 每个都单独确认"""
    for tool, cmd, desc in CLEANUPS:
        if not shutil.which(tool):
            console.print(f"  {dim(f'未找到 {hl(tool)}，跳过 {desc}')}")
            continue
        run_cmd(cmd, desc)


def main() -> None:
    header("daily update", "每日系统更新喵~ 更新 + 升级 + 清理缓存")

    # sudo 要输密码喵~ 跟 brew 并行会抢同一个终端导致密码乱掉, 所以依次来
    step("第一步: 更新系统包", "warn")
    run_cmd("sudo pacman -Syu", "pacman 更新")
    run_cmd("brew update", "brew update")

    step("第二步: 升级 Homebrew 包", "warn")
    run_cmd("brew upgrade", "brew upgrade")

    step("第三步: 升级 mise 工具", "warn")
    if shutil.which("mise"):
        run_cmd("mise upgrade", "mise upgrade")
    else:
        console.print(f"  {dim(f'未找到 {hl('mise')}，跳过 mise upgrade')}")

    step("第四步: 清理包管理器缓存", "warn")
    clean_caches()

    done("今天也更新完啦~")


if __name__ == "__main__":
    main()