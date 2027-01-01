#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""daily_update — 每日系统更新喵~ ✦
sudo pacman -Syu 前台跑、brew update 后台静默跑(两条并行) → brew upgrade → mise upgrade → 清理各包管理器缓存。
每一步都会先询问用户是否运行(默认 Y)。输出风格复用 scripts/lib/_style.py: rich + Catppuccin Mocha。
"""

import shutil
import subprocess
import sys
from pathlib import Path

# _style.py 在 scripts/lib/ 下喵~ 补上模块搜索路径
sys.path.insert(0, str(Path(__file__).resolve().parent / "lib"))

from _style import console, header, step, path, dim, hl, done, confirm  # noqa: E402


def _precheck(cmd: str, desc: str) -> bool:
    """工具存在 + 用户同意才放行喵~"""
    base = cmd.split()[0]
    if base not in ("sudo", "brew") and not shutil.which(base):
        step(f"跳过: 未找到 {hl(base)}", "info")
        return False
    if not confirm(f"运行 {dim(cmd)} ?"):
        step(f"跳过: {desc}", "info")
        return False
    return True


def _exec(cmd: str, desc: str) -> int | None:
    """前台执行：占着终端，返回退出码，中断时返回 None"""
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
        return None

    if rc == 0:
        step(f"{desc} 完成")
    else:
        step(f"{desc} 退出码 {rc}", "err")
    return rc


def run_cmd(cmd: str, desc: str) -> int | None:
    """单个命令：先确认再运行喵~ 返回退出码，跳过或取消时返回 None"""
    if not _precheck(cmd, desc):
        return None
    return _exec(cmd, desc)


def run_pair(fg_cmd: str, fg_desc: str, bg_cmd: str, bg_desc: str) -> None:
    """前台一条 + 后台静默一条并行喵~

    后台那条不读 stdin、不写终端、独立进程组：
      - 不会跟前台的 sudo 抢终端输密码喵~
      - 前台被 Ctrl-C 时也不受牵连，收尾时由我们主动停掉它
    """
    # 前台先过检查；用户跳过就不折腾后台了喵~
    if not _precheck(fg_cmd, fg_desc):
        return

    # 后台点着火，然后前台独占终端跑起来喵~
    bg_proc = None
    if _precheck(bg_cmd, bg_desc):
        step(f"后台静默运行: {dim(bg_cmd)}", "info")
        bg_proc = subprocess.Popen(
            bg_cmd,
            shell=True,
            stdin=subprocess.DEVNULL,   # 不抢 stdin 喵
            stdout=subprocess.DEVNULL,  # 静默，不刷屏
            stderr=subprocess.DEVNULL,
            start_new_session=True,     # 独立进程组，Ctrl-C 打不到它
        )

    fg_rc = None
    try:
        fg_rc = _exec(fg_cmd, fg_desc)
    finally:
        # 不管前台怎么结束，后台都要收回来，别留孤儿进程喵~
        if bg_proc is not None:
            if fg_rc != 0 and bg_proc.poll() is None:
                # 前台失败或中断了，把后台也一起收掉
                bg_proc.terminate()
            bg_rc = bg_proc.wait()
            if bg_rc == 0:
                step(f"{bg_desc} 完成")
            else:
                step(f"{bg_desc} 退出码 {bg_rc}", "err")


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

    # pacman 前台占着终端输密码，brew 在后台静默跑，两条并行省时间喵~
    step("第一步: 更新系统包", "warn")
    run_pair("sudo pacman -Syu", "pacman 更新", "brew update", "brew update")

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
