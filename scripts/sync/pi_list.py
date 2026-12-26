#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""pi_list — 跑一遍 pi list，把扩展清单写成好看的 markdown 喵~ ✦

生成的文件是 doc/pi-extensions.md，带「自动生成」头，别手改喵~
文件里嵌着本机的绝对路径，这是快照，正常的。

用法:
  scripts/sync/pi_list.py           # 生成 doc/pi-extensions.md
  scripts/sync/pi_list.py -n        # 只预览统计，不写文件
  scripts/sync/pi_list.py -o out.md # 换个输出位置
"""

import argparse
import re
import subprocess
import sys
from datetime import datetime
from pathlib import Path

# _style.py 在 scripts/lib/ 下喵~ 补上模块搜索路径
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "lib"))

from _style import (  # noqa: E402
    console, header, step, path, dim, hl, done, warn, table,
)

# ✦ 仓库根目录 = scripts/ 的上上一级喵~
REPO_ROOT = Path(__file__).resolve().parent.parent.parent
DEFAULT_OUT = REPO_ROOT / "doc" / "pi-extensions.md"

# 生成头里写的脚本名喵~ 换名字记得一起改
GENERATOR = "scripts/sync/pi_list.py"

# 数一数每种来源有几个喵~
SOURCE_PATTERNS = {
    "npm": re.compile(r"^\s*npm:"),
    "git": re.compile(r"^\s*git:"),
}


def pi_list() -> str:
    """跑 pi list 抓原始输出喵~ pi 不在或报错就当空清单"""
    try:
        proc = subprocess.run(
            ["pi", "list"],
            capture_output=True,
            text=True,
            timeout=120,
        )
    except FileNotFoundError:
        warn("找不到 pi 命令，清单会是空的喵~")
        return ""
    except subprocess.TimeoutExpired:
        warn("pi list 超时了，清单会是空的喵~")
        return ""
    if proc.returncode != 0:
        warn(f"pi list 返回 {hl(proc.returncode)}，清单会是空的喵~")
        return ""
    return proc.stdout.rstrip("\n")


def count_sources(raw: str) -> dict:
    """按来源统计喵~ 返回 {'npm': 8, 'git': 0}"""
    lines = raw.splitlines()
    return {
        name: sum(1 for ln in lines if pattern.match(ln))
        for name, pattern in SOURCE_PATTERNS.items()
    }


def render(raw: str, counts: dict, stamp: str) -> str:
    """拼 markdown 喵~ 结构：标题 + 概览表 + 原始清单"""
    parts = [
        "# Pi 扩展清单",
        "",
        f"> 由 `{GENERATOR}` 自动生成于 {stamp}",
        "",
        "## 概览",
        "",
        "| 来源 | 数量 |",
        "|------|------|",
    ]
    parts += [f"| {name} | {counts[name]} |" for name in SOURCE_PATTERNS]
    parts += ["", "## 扩展列表", "", "```", raw, "```", ""]
    return "\n".join(parts)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="运行 pi list 并生成 doc/pi-extensions.md 喵~",
    )
    parser.add_argument("-n", "--dry-run", action="store_true",
                        help="只预览统计，不写文件")
    parser.add_argument("-o", "--output", metavar="路径", default=str(DEFAULT_OUT),
                        help="输出文件，默认 doc/pi-extensions.md")
    args = parser.parse_args()

    header("pi_list", "把 pi 的扩展清单叼进 doc/ 喵~")

    raw = pi_list()
    counts = count_sources(raw)
    table("概览", ["来源", "数量"], [[name, counts[name]] for name in SOURCE_PATTERNS])

    out = Path(args.output).expanduser().resolve()
    stamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    content = render(raw, counts, stamp)

    if args.dry_run:
        console.print()
        step(f"会写到 {path(out)} {dim('(预览，未写入)')}", "skip")
        return 0

    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(content, encoding="utf-8")
    done(f"报告已生成: {path(out)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
