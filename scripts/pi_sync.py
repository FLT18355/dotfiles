#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""pi_sync — 把 pi 的 agent 配置同步进 dotfiles 喵~ ✦

从 ~/.pi/agent 抓取这几样宝贝：
  APPEND_SYSTEM.md   追加提示词(人格)
  keybindings.json   按键绑定
  settings.json      全局设置
然后复制到仓库里的 config/pi/agent/，顺手报告新增/更新/没变化~

用法:
  scripts/pi_sync.py           # 直接同步
  scripts/pi_sync.py -n        # 只看看会做什么(dry-run)
"""

import argparse
import shutil
import sys
from pathlib import Path

from _style import console, header, step, path, dim, hl, done, warn, err  # noqa: E402


# ── 要同步的小可爱们喵~ 只挑配置，不碰 cache / 扩展目录
FILES = [
    "APPEND_SYSTEM.md",
    "keybindings.json",
    "settings.json",
]

SRC_DIR = Path.home() / ".pi" / "agent"
# ✦ 仓库根目录 = scripts/ 的上一级喵~
DST_DIR = Path(__file__).resolve().parent.parent / "config" / "pi" / "agent"


def rel(p: Path) -> str:
    """相对仓库根目录显示，短一点更好看喵~"""
    try:
        return str(p.relative_to(DST_DIR.parent.parent.parent))
    except ValueError:
        return str(p)


def sync_one(name: str, dry_run: bool) -> str:
    """同步单个文件喵~ 返回状态字: new / upd / same / miss"""
    src = SRC_DIR / name
    dst = DST_DIR / name

    if not src.exists():
        return "miss"

    # ✦ 内容一样就不用动它啦，保持文件 mtime 干净
    if dst.exists() and src.read_bytes() == dst.read_bytes():
        return "same"

    status = "new" if not dst.exists() else "upd"
    if dry_run:
        return status

    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src, dst)  # copy2 会保留时间戳喵~
    return status


def main() -> int:
    parser = argparse.ArgumentParser(
        description="同步 ~/.pi/agent 配置到 dotfiles 的 config/pi/agent 喵~",
    )
    parser.add_argument(
        "-n", "--dry-run",
        action="store_true",
        help="只预览，不真的写入",
    )
    args = parser.parse_args()

    header("pi_sync", "把 pi 的 agent 配置叼回 dotfiles 喵~")

    if not SRC_DIR.is_dir():
        err(f"找不到源目录: {path(SRC_DIR)}")
        return 1

    step(f"源目录: {path(SRC_DIR)}", "info")
    step(f"目标目录: {path(DST_DIR)}", "info")
    console.print()

    stats = {"new": 0, "upd": 0, "same": 0, "miss": 0}

    for name in FILES:
        status = sync_one(name, args.dry_run)
        stats[status] += 1
        if status == "new":
            step(f"{hl(name)} 新增" + (" (预览)" if args.dry_run else ""))
        elif status == "upd":
            step(f"{hl(name)} 已更新" + (" (预览)" if args.dry_run else ""))
        elif status == "same":
            step(f"{dim(name)} 没有变化，跳过", "skip")
        else:
            warn(f"{hl(name)} 源文件不存在，跳过")

    console.print()
    summary = (
        f"新增 {hl(stats['new'])} · 更新 {hl(stats['upd'])} · "
        f"未变 {hl(stats['same'])} · 缺失 {hl(stats['miss'])}"
    )
    console.print(f"  {summary}")

    if args.dry_run:
        console.print(f"  {dim('dry-run 模式，什么都没写喵~')}")
    else:
        done("配置叼回来啦~")

    # ✦ 有文件缺失时返回 1，方便脚本里判断
    return 1 if stats["miss"] else 0


if __name__ == "__main__":
    sys.exit(main())
