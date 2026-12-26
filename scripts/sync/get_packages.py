#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""get_packages — 导出当前环境的包清单喵~ ✦

两种来源各写一个文件到 scripts/packages/：
  pacman  → Pacmanfile   已显式安装的包，一行空格分隔
  bun     → Bunfile      全局顶层包，压成一行 name@ver，跟 Pacmanfile 同款

用法:
  scripts/sync/get_packages.py           # 两者都导出
  scripts/sync/get_packages.py pacman    # 只导 pacman
  scripts/sync/get_packages.py pacman bun  # 可以一次给好几个
  scripts/sync/get_packages.py -n        # 只预览，不写文件
"""

import argparse
import re
import shutil
import subprocess
import sys
from pathlib import Path

# _style.py 在 scripts/lib/ 下喵~ 补上模块搜索路径
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "lib"))

from _style import (  # noqa: E402
    console, header, step, path, dim, hl, done, warn, err, section,
)

# ✦ 仓库根目录 = scripts/ 的上上一级喵~
REPO_ROOT = Path(__file__).resolve().parent.parent.parent
PACKAGES_DIR = REPO_ROOT / "scripts" / "packages"

SOURCES = ("pacman", "bun")

# ✦ bun 树里只有顶层条目是以 ├── / └── 开头的，缩进的子依赖都不匹配喵
TOP_ENTRY = re.compile(r"^[├└]── (.+)$")


def run(cmd, timeout: int = 120) -> str:
    """跑一条命令抓 stdout 喵~ 失败时返回空串，让调用方决定怎么报"""
    try:
        proc = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            timeout=timeout,
        )
    except (FileNotFoundError, subprocess.TimeoutExpired):
        return ""
    if proc.returncode != 0:
        return ""
    return proc.stdout


def have(tool: str) -> bool:
    """这个命令本机有没有呀喵~"""
    return shutil.which(tool) is not None


def write_out(dst: Path, content: str, dry_run: bool) -> None:
    """写清单喵~ 预览模式就只说说会写哪儿"""
    if dry_run:
        step(f"{path(dst)} {dim('(预览，未写入)')}", "skip")
        return
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_text(content, encoding="utf-8")
    step(f"已写入 {path(dst)}", "ok")


def dump_pacman(dry_run: bool) -> bool:
    """pacman 显式安装的包喵~ 原本是一行一个，这里压成一行"""
    if not have("pacman"):
        warn("找不到 pacman，跳过喵~")
        return False
    names = [line.strip() for line in run(["pacman", "-Qqe"]).splitlines() if line.strip()]
    if not names:
        warn("pacman -Qqe 没有输出，跳过喵~")
        return False
    content = " ".join(names) + "\n"
    step(f"{hl(len(names))} 个包", "info")
    write_out(PACKAGES_DIR / "Pacmanfile", content, dry_run)
    return True


def parse_bun_tree(raw: str) -> list[str]:
    """把 bun list -g 的树状输出拆成顶层 name@ver 喵~

    bun 的输出长这样，子依赖会缩进，这里只留顶层：
        /home/xx/.bun/install/global node_modules (125 installed)
        ├── @earendil-works/pi-coding-agent@1.11.0
        └── @opencode/cli@2.6.7
    """
    pkgs = []
    for line in raw.splitlines():
        m = TOP_ENTRY.match(line)
        if not m:
            continue
        entry = m.group(1).strip()
        if not entry:
            continue
        # ✦ 版本在末段，scoped 包名里的 @ 不能当分隔符喵
        name, sep, ver = entry.rpartition("@")
        if sep and name and ver[:1].isdigit():
            pkgs.append(f"{name}@{ver}")
        else:
            pkgs.append(entry)
    return pkgs


def dump_bun(dry_run: bool) -> bool:
    """bun 全局包喵~ 压成和 Pacmanfile 一样的一行空格分隔，带版本号"""
    if not have("bun"):
        warn("找不到 bun，跳过喵~")
        return False
    raw = run(["bun", "list", "-g"])
    if not raw.strip():
        warn("bun list -g 没有输出，跳过喵~")
        return False
    pkgs = parse_bun_tree(raw)
    if not pkgs:
        warn("bun list -g 里没找到全局包，跳过喵~")
        return False
    content = " ".join(pkgs) + "\n"
    step(f"{hl(len(pkgs))} 个包", "info")
    write_out(PACKAGES_DIR / "Bunfile", content, dry_run)
    return True


DUMPERS = {
    "pacman": dump_pacman,
    "bun": dump_bun,
}


def main() -> int:
    parser = argparse.ArgumentParser(
        description="导出当前环境的包清单到 scripts/packages/ 喵~",
    )
    parser.add_argument("sources", nargs="*", metavar="来源",
                        help="pacman / bun，不给就全部导出")
    parser.add_argument("-n", "--dry-run", action="store_true",
                        help="只预览，不真的写文件")
    args = parser.parse_args()

    chosen = args.sources or list(SOURCES)
    bad = [s for s in chosen if s not in DUMPERS]
    if bad:
        err(f"未知来源: {hl(', '.join(bad))}，可选 {hl('|'.join(SOURCES))}")
        return 1

    header("get_packages", "把本机装的包叼进仓库喵~")

    ok_count = 0
    for i, name in enumerate(chosen):
        if len(chosen) > 1:
            section(name)
        if DUMPERS[name](args.dry_run):
            ok_count += 1

    console.print()
    if ok_count == 0:
        err("一个都没导出成功，检查一下工具装没装喵~")
        return 1
    if args.dry_run:
        console.print(f"  {dim('dry-run 模式，什么都没写喵~')}")
    else:
        done(f"{ok_count}/{len(chosen)} 份清单导出好啦~")
    return 0


if __name__ == "__main__":
    sys.exit(main())
