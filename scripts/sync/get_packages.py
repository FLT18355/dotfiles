#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""get_packages — 用 luna snapshot 导出当前环境的包清单喵~ ✦

调用 luna snapshot 生成 scripts/packages/luna-snapshot.toml，
一份 TOML 覆盖 luna 纳入的所有包管理器（pacman / bun / mise / uv …），
在另一台机器上 `luna restore` 就能还原喵。

用法:
  scripts/sync/get_packages.py                # 导出全部管理器
  scripts/sync/get_packages.py pacman bun     # 只导出指定管理器
  scripts/sync/get_packages.py -n             # 只预览，不写文件
"""

import argparse
import re
import shutil
import subprocess
import sys
import tomllib
from pathlib import Path

# _style.py 在 scripts/lib/ 下喵~ 补上模块搜索路径
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "lib"))

from _style import (  # noqa: E402
    console, header, step, path, dim, hl, done, warn, err,
)

# ✦ 仓库根目录 = scripts/ 的上上一级喵~
REPO_ROOT = Path(__file__).resolve().parent.parent.parent
PACKAGES_DIR = REPO_ROOT / "scripts" / "packages"
SNAPSHOT = PACKAGES_DIR / "luna-snapshot.toml"

# ✦ luna 每次都会刷新这行时间戳，内容没变时保留旧的，免得 diff 里全是噪音喵
CREATED_AT = re.compile(r'^created_at = ".*"$', re.MULTILINE)


def have(tool: str) -> bool:
    """这个命令本机有没有呀喵~"""
    return shutil.which(tool) is not None


def run_luna(managers: list[str]) -> str:
    """跑 luna snapshot 抓 TOML 到 stdout 喵~ 失败返回空串"""
    cmd = ["luna", "snapshot", "-o", "-"]
    for m in managers:
        cmd += ["-m", m]
    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    except (FileNotFoundError, subprocess.TimeoutExpired):
        return ""
    if proc.returncode != 0:
        if proc.stderr.strip():
            console.print(f"  {dim(proc.stderr.strip())}")
        return ""
    return proc.stdout


def write_out(dst: Path, content: str, dry_run: bool) -> None:
    """写清单喵~ 预览模式就只说说会写哪儿"""
    if dry_run:
        step(f"{path(dst)} {dim('(预览，未写入)')}", "skip")
        return
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_text(content, encoding="utf-8")
    step(f"已写入 {path(dst)}", "ok")


def stabilize(content: str) -> str:
    """内容没变就把旧快照的 created_at 叼回来喵~"""
    if not SNAPSHOT.exists():
        return content
    old = SNAPSHOT.read_text(encoding="utf-8")
    old_ts = CREATED_AT.search(old)
    if not old_ts:
        return content
    if CREATED_AT.sub("", old) == CREATED_AT.sub("", content):
        return CREATED_AT.sub(lambda _: old_ts.group(0), content, count=1)
    return content


def summarize(content: str) -> None:
    """从快照里数数每个管理器有几个包喵~"""
    try:
        data = tomllib.loads(content)
    except tomllib.TOMLDecodeError:
        return
    pkgs = data.get("packages", {})
    for name, table in pkgs.items():
        step(f"{hl(name)}: {hl(len(table))} 个包", "info")


def main() -> int:
    parser = argparse.ArgumentParser(
        description="用 luna snapshot 导出包清单到 scripts/packages/ 喵~",
    )
    parser.add_argument("managers", nargs="*", metavar="管理器",
                        help="只导出指定管理器（pacman / bun / mise / uv …），不给就全部")
    parser.add_argument("-n", "--dry-run", action="store_true",
                        help="只预览，不真的写文件")
    args = parser.parse_args()

    header("get_packages", "用 luna snapshot 把本机装的包叼进仓库喵~")

    if not have("luna"):
        err("找不到 luna，先装好再来喵~")
        return 1

    raw = run_luna(args.managers)
    if not raw.strip():
        err("luna snapshot 没有输出，检查一下配置喵~")
        return 1

    content = stabilize(raw)
    summarize(content)
    write_out(SNAPSHOT, content, args.dry_run)

    console.print()
    if args.dry_run:
        console.print(f"  {dim('dry-run 模式，什么都没写喵~')}")
    else:
        done("包快照导出好啦~")
    return 0


if __name__ == "__main__":
    sys.exit(main())
