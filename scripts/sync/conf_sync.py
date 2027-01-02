#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""conf_sync — dotfiles 唯一的配置同步器喵~ ✦

所有「本机 ↔ 仓库」的配置同步都收在这里，目标用子命令选：

  fish      ~/.config/fish                → config/fish
  crush     ~/.config/crush               → config/crush        (crush.json 不同步)
  mise      ~/.config/mise                → config/mise         (只同步 config.toml)
  pi        ~/.pi/agent                   → config/pi/agent     (白名单 + 黑名单)
  git       lazygit / ~/.config/git / 配色 → config/*，~/.gitconfig 脱敏后进仓库
  yazi      ~/.config/yazi                → config/yazi         (sshfs.list 等单机状态不同步)
  tuios     ~/.config/tuios               → config/tuios        (.apply-config / look 快照不同步)
  magpie    ~/.config/magpie              → config/magpie       (白名单，providers 密钥剥掉)
  dust      ~/.config/dust                → config/dust         (只同步 config.toml)
  nvim      ~/.config/nvim                → config/nvim         (lazy-lock / 备份 / .git 等不进仓库)
  ocjson    ~/.config/opencode/{opencode,cli}.json → config/opencode/  (opencode.json 去密单向，cli.json 双向)
  copilot   ~/.copilot                    → config/copilot       (白名单，providers 密钥 / config.json 不同步)

默认方向是「收进仓库」，换机器部署用 --push 反向喵~

用法:
  scripts/sync/conf_sync.py                # 交互终端里弹 gum 选择器，否则列清单
  scripts/sync/conf_sync.py fish           # 本地 → 仓库（日常）
  scripts/sync/conf_sync.py fish -n        # 只看看会做什么(dry-run)
  scripts/sync/conf_sync.py fish --push    # 仓库 → 本地（部署到新机器）
  scripts/sync/conf_sync.py fish --prune   # 顺手删掉对侧多出来的文件
  scripts/sync/conf_sync.py fish -q        # 只显示有变化的文件
"""

import argparse
import fnmatch
import json
import re
import shutil
import sys
from dataclasses import dataclass, field
from pathlib import Path
from typing import Callable

# _style.py 在 scripts/lib/ 下喵~ 补上模块搜索路径
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "lib"))

from _style import (  # noqa: E402
    console, header, step, path, dim, hl, done, warn, err, blank,
    choose_multi, gum_ready,
)

HOME = Path.home()
# ✦ 仓库根目录 = scripts/ 的上上一级喵~
REPO = Path(__file__).resolve().parent.parent.parent


# ══════════════════════════════════════════════════════════
#  配置清洗：写盘前的「脱敏 / 去密」小钩子喵~
# ══════════════════════════════════════════════════════════

# ── opencode.json：剥掉带真 apiKey 的 provider / providers ──
OCJSON_STRIP = ("provider", "providers")


def strip_ocjson(text: str):
    """去密后重新序列化喵~ 返回 (新文本, 提示)"""
    cfg = json.loads(text)
    removed = [k for k in OCJSON_STRIP if k in cfg]
    for k in removed:
        cfg.pop(k)
    # ✦ 统一序列化，比较和写盘都用它，免得每次跑出假 diff
    note = f"已移除 {hl(', '.join(removed))}" if removed else ""
    return json.dumps(cfg, indent=2, ensure_ascii=False), note


# ── magpie providers.json：provider 密钥剥掉喵~ ──────────────
MAGPIE_KEY_FIELD = "key"


def strip_magpie_providers(text: str):
    """去掉各 provider 的 API key 喵~ 返回 (新文本, 提示)"""
    cfg = json.loads(text)
    hidden = []
    for prov in cfg.get("providers", []):
        if prov.get(MAGPIE_KEY_FIELD):
            prov[MAGPIE_KEY_FIELD] = ""
            hidden.append(prov.get("id", "?"))
    note = f"已剥掉 {hl(len(hidden))} 个 provider 密钥" if hidden else ""
    return json.dumps(cfg, indent=2, ensure_ascii=False) + "\n", note


def restore_magpie_providers(repo_text: str, local_text: str):
    """反向部署时把本机 provider 密钥补回去喵~ 返回 (新文本, 提示)"""
    cfg = json.loads(repo_text)
    local_keys = {}
    if local_text:
        try:
            for prov in json.loads(local_text).get("providers", []):
                if prov.get(MAGPIE_KEY_FIELD):
                    local_keys[prov.get("id")] = prov[MAGPIE_KEY_FIELD]
        except json.JSONDecodeError:
            pass
    restored = 0
    for prov in cfg.get("providers", []):
        key = local_keys.get(prov.get("id"))
        if key and not prov.get(MAGPIE_KEY_FIELD):
            prov[MAGPIE_KEY_FIELD] = key
            restored += 1
    note = f"补回本机 {hl(restored)} 个 provider 密钥" if restored else ""
    return json.dumps(cfg, indent=2, ensure_ascii=False) + "\n", note


# ── pi settings.json：剥掉单机安装记录喵~ ──
PI_SETTINGS_STRIP = ("extensionChangelogVersions", "lastChangelogVersion")


def strip_pi_settings(text: str):
    """去单机状态喵~ 返回 (新文本, 提示)"""
    cfg = json.loads(text)
    removed = [k for k in PI_SETTINGS_STRIP if k in cfg]
    for k in removed:
        cfg.pop(k)
    note = f"已移除 {hl(', '.join(removed))}" if removed else ""
    return json.dumps(cfg, indent=2, ensure_ascii=False) + "\n", note


# ── lazyvim.json：剥掉单机状态（新闻已读记录 / 安装版本）喵~ ──
LAZYVIM_JSON_STRIP = ("news", "install_version")


def strip_lazyvim_json(text: str):
    """去掉单机状态喵~ 返回 (新文本, 提示)"""
    cfg = json.loads(text)
    removed = [k for k in LAZYVIM_JSON_STRIP if k in cfg]
    for k in removed:
        cfg.pop(k)
    note = f"已移除 {hl(', '.join(removed))}" if removed else ""
    return json.dumps(cfg, indent=2, ensure_ascii=False) + "\n", note


# ── .gitconfig：敏感字段脱敏喵~ ─────────────────────────────
SECTION_RE = re.compile(r'^\s*\[([^\]"]+?)(?:\s+"([^"]*)")?\]')
KEY_RE = re.compile(r"^\s*([A-Za-z0-9_.-]+)\s*=")

# 整段丢弃的节（本机路径 / 凭据）
GIT_DENY_SECTIONS = {"safe", "credential", "credentialhelper"}

# 单个键丢弃：(节名, 键名)
GIT_DENY_KEYS = {
    ("user", "email"),          # 邮箱算隐私喵
    ("http", "extraheader"),    # 有些私有仓库会在这塞 token
    ("http", "cookiefile"),
}

# 键名里带这些字样也一律丢，兜底防手滑喵~
GIT_SECRET_HINTS = ("token", "secret", "password", "passwd", "apikey",
                    "api_key", "private_key", "access_key")

# --push 反向部署时补回本机敏感段的注释头喵~
GIT_KEEP_HEADER = "# 以下敏感字段由本机保留，同步时不会进仓库喵~ ✦"


def _git_is_secret(section: str, key: str) -> bool:
    """这个键要不要脱敏呀喵~"""
    key = key.lower()
    if (section, key) in GIT_DENY_KEYS:
        return True
    return any(h in key for h in GIT_SECRET_HINTS)


def _git_blocks(text: str):
    """把 gitconfig 切成 [(节头, [行...])] 喵~ 节头为 None 表示文件开头的注释"""
    blocks = []
    cur_header, cur_body = None, []
    for line in text.splitlines():
        if SECTION_RE.match(line):
            blocks.append((cur_header, cur_body))
            cur_header, cur_body = line, []
        else:
            cur_body.append(line)
    blocks.append((cur_header, cur_body))
    return blocks


def sanitize_gitconfig(text: str):
    """洗掉敏感字段喵~ 返回 (干净文本, 提示)"""
    kept_lines, dropped = [], []

    for section_header, body in _git_blocks(text):
        if section_header is None:
            kept_lines.extend(body)  # 文件开头的注释 / 空行
            continue

        section = SECTION_RE.match(section_header).group(1).strip().lower()

        # ✦ 整段丢弃
        if section in GIT_DENY_SECTIONS:
            dropped.append(section_header)
            dropped.extend(l for l in body if l.strip() and not l.strip().startswith("#"))
            continue

        # ✦ 逐键筛选
        kept = []
        for line in body:
            key_match = KEY_RE.match(line)
            if key_match and _git_is_secret(section, key_match.group(1)):
                dropped.append(line)
            else:
                kept.append(line)

        kept_lines.append(section_header)
        kept_lines.extend(kept)
        if len(kept) != len(body):
            dropped.append(section_header)

    # ✦ 家目录绝对路径 → ~，换机器也能用喵
    out = "\n".join(l.replace(str(HOME), "~") for l in kept_lines).rstrip("\n") + "\n"
    note = f"省略了 {hl(len(dropped))} 行敏感字段" if dropped else ""
    return out, note


def restore_gitconfig(repo_text: str, local_text: str):
    """反向部署时把本机原来的敏感段补回去喵~ 返回 (新文本, 提示)"""
    base, _ = sanitize_gitconfig(repo_text)
    keep_lines = _git_dropped_lines(local_text) if local_text else []
    if not keep_lines:
        return base, ""
    content = (base.rstrip("\n") + "\n\n" + GIT_KEEP_HEADER + "\n"
               + "\n".join(keep_lines) + "\n")
    return content, f"补回本机敏感字段 {hl(len(keep_lines))} 行"


def _git_dropped_lines(text: str):
    """把会被脱敏掉的原始行挑出来喵~ --push 时用来还原"""
    out = []
    for section_header, body in _git_blocks(text):
        if section_header is None:
            continue
        section = SECTION_RE.match(section_header).group(1).strip().lower()
        if section in GIT_DENY_SECTIONS:
            out.append(section_header)
            out.extend(l for l in body if l.strip() and not l.strip().startswith("#"))
            continue
        picked = [l for l in body
                  if (KEY_RE.match(l) and _git_is_secret(section, KEY_RE.match(l).group(1)))]
        if picked:
            out.append(section_header)
            out.extend(picked)
    return out


# ══════════════════════════════════════════════════════════
#  目标定义喵~
# ══════════════════════════════════════════════════════════

@dataclass(frozen=True)
class Job:
    """一份配置的同步规则喵~"""
    label: str                     # 显示用的小名字，比如 lazygit
    local: Path                    # 本机路径（文件或目录）
    repo: Path                     # 仓库路径
    files: tuple = ()              # 白名单顶层文件；和 dirs 都空 = 整个目录
    dirs: tuple = ()               # 白名单目录
    deny_names: frozenset = field(default_factory=frozenset)
    deny_dirs: frozenset = field(default_factory=frozenset)
    deny_globs: tuple = ()
    text_out: Callable | None = None   # pull：写进仓库前的清洗
    text_in: Callable | None = None    # push：写回本机前的处理
    one_way: bool = False              # 单向目标，不给 --push


def _job(label, local, repo, **kw) -> Job:
    return Job(label=label, local=local, repo=repo, **kw)


TARGETS: dict[str, tuple[str, list[Job]]] = {
    # ── fish：整目录，挡掉单机状态喵~
    "fish": ("fish 配置", [
        _job("", HOME / ".config" / "fish", REPO / "config" / "fish",
             deny_names=frozenset({"fish_variables", ".DS_Store"}),
             deny_dirs=frozenset({"__pycache__"}),
             deny_globs=("*.bak.*", "*.swp", "__pycache__/*",
                         "completions/tuios.fish")),
    ]),
    # ── crush：crush.json 带本机密钥，其余都同步喵~
    "crush": ("crush 配置", [
        _job("", HOME / ".config" / "crush", REPO / "config" / "crush",
             files=("crushrc", "no-init.tpl", "prompt.md"),
             dirs=("themes",),
             deny_names=frozenset({"crush.json"})),
    ]),
    # ── mise：只同步 config.toml 喵~
    "mise": ("mise 配置", [
        _job("", HOME / ".config" / "mise", REPO / "config" / "mise",
             files=("config.toml",),
             deny_names=frozenset({"trusted-configs", "config.local.toml",
                                   "settings.local.toml"}),
             deny_dirs=frozenset({"trusted-configs"})),
    ]),
    # ── pi：白名单 + 黑名单，settings.json 单独一份要剥字段喵~
    "pi": ("pi 配置", [
        _job("", HOME / ".pi" / "agent", REPO / "config" / "pi" / "agent",
             files=("APPEND_SYSTEM.md", "keybindings.json",
                    "kitty-header.json",
                    "starline.json",
                    "themes/catppuccin-mocha.json",
                    "themes/catppuccin-mocha-flt18355+.json"),
             dirs=("extensions", "pi-pkg-cfg", "vibes"),
             deny_names=frozenset({
                 # ✦ 密钥 / 本机状态，进仓库就危险啦
                 "auth.json", "token", "models.json", "models-store.json",
                 "bansos-models.json", "crashes.json", "fcm-cache.json",
                 "model-picker.json", "trust.json", "lazy.json",
                 "pi-freeflow-onboarded",
                 # ✦ 各工具自动生成的扩展，换机器会自己装，别进仓库喵
                 "magpie.ts", "tuios-agent-state.ts", "herdr-agent-state.ts",
             }),
             deny_dirs=frozenset({
                 "sessions", "logs", "tmp", "npm", "bansos-warp",
                 "pi-freeflow-daemon-src", "pi-ui-extension",
                 "managed-runtime", "bin", ".extmgr-cache",
                 "node_modules", "__pycache__",
             }),
             deny_globs=("*.backup-*", "*.before-*", "*.bak", "*.bak.*",
                         "*-version.json", "*.log", "*.log.*", "*.swp",
                         "*.tmp", ".DS_Store",
                         # ✦ 白名单目录里也顺手挡一下密件喵
                         "auth*", "*token*", "*secret*", "*.key",
                         "node_modules/*")),
        # ✦ settings.json 单独一份，extensionChangelogVersions 是本机安装记录
        _job("", HOME / ".pi" / "agent" / "settings.json",
             REPO / "config" / "pi" / "agent" / "settings.json",
             text_out=strip_pi_settings),
    ]),
    # ── git 工作流：lazygit + ~/.config/git + 配色 + .gitconfig(脱敏) 喵~
    "git": ("git 工作流配置", [
        _job("lazygit", HOME / ".config" / "lazygit", REPO / "config" / "lazygit",
             deny_names=frozenset({"state.yml", "state.yaml", "config.local.yml",
                                   "commit_prefix_cache.yml"})),
        _job("git", HOME / ".config" / "git", REPO / "config" / "git",
             deny_names=frozenset({"config", "credentials"})),
        _job("catppuccin", HOME / ".config" / "catppuccin.gitconfig",
             REPO / "config" / "catppuccin.gitconfig"),
        _job("gitconfig", HOME / ".gitconfig", REPO / ".gitconfig",
             text_out=sanitize_gitconfig, text_in=restore_gitconfig),
    ]),
    # ── yazi：整目录，挡掉本机状态喵~（sshfs 主机列表、备份文件）
    #    plugins/ 入库：ya pkg 装不了的插件（omp.yazi 等）靠它同步
    "yazi": ("yazi 配置", [
        _job("", HOME / ".config" / "yazi", REPO / "config" / "yazi",
             deny_names=frozenset({".DS_Store", "sshfs.list", "bookmark"}),
             deny_dirs=frozenset({"__pycache__", ".git"}),
             deny_globs=("*.bak.*", "*.swp", "*.log", "__pycache__/*")),
    ]),
    # ── tuios：整目录，挡掉本机状态喵~（apply 时间戳、look 快照）
    "tuios": ("tuios 配置", [
        _job("", HOME / ".config" / "tuios", REPO / "config" / "tuios",
             deny_names=frozenset({".apply-config", "look.saved.json",
                                   ".DS_Store"}),
             deny_dirs=frozenset({"__pycache__"}),
             deny_globs=("*.bak.*", "*.swp", "*.log", "*.saved.json")),
    ]),
    # ── magpie：白名单，provider 密钥剥掉喵~
    "magpie": ("magpie 配置", [
        _job("", HOME / ".config" / "magpie", REPO / "config" / "magpie",
             files=("settings.json", "plugins.json", "plugins.yml"),
             deny_names=frozenset({".DS_Store"}),
             deny_globs=("*.bak", "*.bak.*", "*.lock", "*.swp")),
        # ✦ providers.json 单独一份，钩子只对 JSON 生效喵~
        _job("providers", HOME / ".config" / "magpie" / "providers.json",
             REPO / "config" / "magpie" / "providers.json",
             text_out=strip_magpie_providers,
             text_in=restore_magpie_providers),
    ]),
    # ── dust：只同步 config.toml 喵~
    "dust": ("dust 配置", [
        _job("", HOME / ".config" / "dust", REPO / "config" / "dust",
             files=("config.toml",),
             deny_names=frozenset({".DS_Store"}),
             deny_globs=("*.bak", "*.bak.*", "*.swp")),
    ]),
    # ── fastfetch：白名单，png 图标是本地大文件不进仓库喵~
    "fastfetch": ("fastfetch 配置", [
        _job("", HOME / ".config" / "fastfetch", REPO / "config" / "fastfetch",
             files=("config.jsonc", "disk_bar.sh", "node_info.sh",
                    "pkg_count.sh", "python_info.sh", "rainbow_bar.sh",
                    "shell_info.sh"),
             dirs=("images",),
             deny_names=frozenset({".DS_Store"}),
             deny_globs=("*.png", "*.jpg", "*.jpeg", "*.webp",
                         "*.bak.*", "*.swp")),
    ]),
    # ── nvim：整目录，挡掉本机状态和自动生成的东西喵~
    "nvim": ("neovim 配置", [
        _job("", HOME / ".config" / "nvim", REPO / "config" / "nvim",
             deny_names=frozenset({
                 ".DS_Store",
                 ".gitignore",       # nvim 自己仓库的忽略文件
                 "lazy-lock.json",   # 插件版本锁，每次更新都会变
                 "lazyvim.json",     # 下面单独处理（剥单机状态）
                 "options.lua.bak",  # 旧备份
                 "LICENSE",          # LazyVim starter 模板残留
                 "README.md",        # LazyVim starter 模板残留
                 ".neoconf.json",    # 没用 neoconf，模板残留
             }),
             deny_dirs=frozenset({".git", "__pycache__"}),
             deny_globs=("*.bak", "*.bak.*", "*.swp", "*.log", "*.tmp",
                         ".DS_Store", "*.backup-*")),
        # ✦ lazyvim.json 单独一份，剥掉已读新闻 / 安装版本
        _job("", HOME / ".config" / "nvim" / "lazyvim.json",
             REPO / "config" / "nvim" / "lazyvim.json",
             text_out=strip_lazyvim_json),
    ]),
    # ── opencode：去密，单向喵~
    "ocjson": ("opencode 配置（去密，单向）", [
        _job("", HOME / ".config" / "opencode" / "opencode.json",
             REPO / "config" / "opencode" / "opencode.json",
             text_out=strip_ocjson, one_way=True),
        # ✦ cli.json 没有密钥，双向同步（TUI 插件 / 侧边栏等）
        _job("", HOME / ".config" / "opencode" / "cli.json",
             REPO / "config" / "opencode" / "cli.json"),
    ]),
    # ── copilot：白名单，providers.json 带密钥 / config.json、permissions-config.json 是单机状态不进仓库喵~
    "copilot": ("copilot 配置", [
        _job("", HOME / ".copilot", REPO / "config" / "copilot",
             files=("copilot-instructions.md", "settings.json",
                    "mcp-config.json"),
             dirs=("hooks", "agents", "skills", "instructions"),
             deny_names=frozenset({"providers.json", "config.json",
                                   ".DS_Store"}),
             deny_dirs=frozenset({"__pycache__"}),
             deny_globs=("*.lock", "*.bak", "*.bak.*", "*.swp")),
    ]),
}


# ══════════════════════════════════════════════════════════
#  同步引擎喵~
# ══════════════════════════════════════════════════════════

def is_denied(job: Job, rel: Path) -> bool:
    """这个相对路径要不要跳过呀喵~"""
    if any(part in job.deny_dirs for part in rel.parts):
        return True
    if rel.name in job.deny_names:
        return True
    posix = rel.as_posix()
    return any(fnmatch.fnmatch(posix, g) or fnmatch.fnmatch(rel.name, g)
               for g in job.deny_globs)


def scan(job: Job, root: Path) -> dict:
    """扫出该同步的文件喵~ 返回 {相对路径: 绝对路径}"""
    found = {}
    if not root.is_dir():
        return found

    # ✦ 白名单模式
    if job.files or job.dirs:
        for name in job.files:
            p = root / name
            if p.is_file() and not is_denied(job, Path(name)):
                found[Path(name)] = p
        for d in job.dirs:
            base = root / d
            if not base.is_dir():
                continue
            for f in base.rglob("*"):
                if not f.is_file():
                    continue
                rel = f.relative_to(root)
                if not is_denied(job, rel):
                    found[rel] = f
        return found

    # ✦ 整个目录
    for f in root.rglob("*"):
        if not f.is_file():
            continue
        rel = f.relative_to(root)
        if not is_denied(job, rel):
            found[rel] = f
    return found


def content_status(dst: Path, content: bytes) -> str:
    """比一下内容喵~ 返回状态字: new / upd / same"""
    if dst.exists() and dst.read_bytes() == content:
        return "same"
    return "new" if not dst.exists() else "upd"


def write_bytes(dst: Path, content: bytes, dry_run: bool) -> str:
    """写文件喵~ 返回状态字"""
    status = content_status(dst, content)
    if status != "same" and not dry_run:
        dst.parent.mkdir(parents=True, exist_ok=True)
        dst.write_bytes(content)
    return status


def copy_file(src: Path, dst: Path, dry_run: bool) -> str:
    """整份拷贝喵~ copy2 保留时间戳"""
    status = content_status(dst, src.read_bytes())
    if status != "same" and not dry_run:
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)
    return status


def sync_file(job: Job, src: Path, dst: Path, dry_run: bool,
              push: bool = False) -> tuple[str, str]:
    """同步单个文件喵~ 返回 (状态字, 提示)"""
    # ✦ 有清洗钩子的文本文件：先洗再比，保证目标永远不带密件喵
    if job.text_out or job.text_in:
        src_text = src.read_text(encoding="utf-8")
        if push and job.text_in:  # push：仓库 → 本机，可能要还原本机敏感段
            local_text = dst.read_text(encoding="utf-8") if dst.exists() else ""
            content, note = job.text_in(src_text, local_text)
        elif job.text_out:
            content, note = job.text_out(src_text)
        else:  # 只有 text_in 的钩子，pull 时原样搬运
            content, note = src_text, ""
        return write_bytes(dst, content.encode("utf-8"), dry_run), note

    return copy_file(src, dst, dry_run), ""


def run_job(job: Job, push: bool, dry_run: bool, prune: bool, quiet: bool,
            stats: dict) -> bool:
    """跑一份配置喵~ 返回是否成功"""
    if push and job.one_way:
        warn(f"{hl(job.label or '该目标')}是单向同步，不支持 --push 喵")
        return False

    src_root, dst_root = (job.repo, job.local) if push else (job.local, job.repo)
    prefix = f"{job.label}/" if job.label else ""

    # ── 单文件任务喵~
    if src_root.is_file() or (not src_root.exists() and dst_root.is_file()):
        if not src_root.exists():
            warn(f"{path(src_root)} 不存在，跳过喵")
            return True
        status, note = sync_file(job, src_root, dst_root, dry_run, push)
        stats[status] += 1
        show(dst_root.name, status, dry_run, quiet)
        if note:
            step(f"{dim(dst_root.name)} {note}", "info")
        return True

    if not src_root.is_dir():
        warn(f"找不到源目录: {path(src_root)}，跳过喵")
        return True

    if not quiet:
        step(f"{path(src_root)} → {path(dst_root)}", "info")

    src_files = scan(job, src_root)
    dst_files = scan(job, dst_root)

    # ── 1. 正向同步喵~
    for rel in sorted(src_files):
        status, note = sync_file(job, src_files[rel], dst_root / rel, dry_run, push)
        stats[status] += 1
        show(f"{prefix}{rel.as_posix()}", status, dry_run, quiet)
        if note:
            step(f"{dim(rel.as_posix())} {note}", "info")

    # ── 2. 对侧多出来的文件喵~
    for rel in sorted(set(dst_files) - set(src_files)):
        stats["only"] += 1
        label = f"{prefix}{rel.as_posix()}"
        if not prune:
            warn(f"{hl(label)} 只在目标侧存在，用 --prune 才会删喵")
            continue
        if not dry_run:
            (dst_root / rel).unlink()
        stats["pruned"] += 1
        step(f"{hl(label)} 已删除" + (" (预览)" if dry_run else ""), "del")
    return True


def show(label: str, status: str, dry_run: bool, quiet: bool) -> None:
    """一行状态输出喵~"""
    if status == "new":
        step(f"{hl(label)} 新增" + (" (预览)" if dry_run else ""), "new")
    elif status == "upd":
        step(f"{hl(label)} 已更新" + (" (预览)" if dry_run else ""), "upd")
    elif not quiet:
        step(f"{dim(label)} 没有变化", "skip")


def list_targets() -> None:
    """列出所有可同步的目标喵~"""
    console.print(f"[bold]✦ 可同步的目标有：[/]")
    width = max(len(t) for t in TARGETS)
    for name, (desc, _jobs) in TARGETS.items():
        console.print(f"  [{'lavender'}]{name.ljust(width)}[/]  [dim]{desc}[/]")


def pick_targets() -> list[str]:
    """gum 多选菜单喵~ 返回选中的目标名列表（取消就返回空）"""
    width = max(len(t) for t in TARGETS)
    labels, mapping = [], {}
    for name, (desc, _jobs) in TARGETS.items():
        label = f"{name.ljust(width)}  {desc}"
        labels.append(label)
        mapping[label] = name
    picked = choose_multi("要同步哪些配置喵~", labels)
    return [mapping[l] for l in picked if l in mapping]


def run_target(name: str, args) -> bool:
    """跑单个同步目标喵~ 返回是否成功"""
    desc, jobs = TARGETS[name]
    arrow = "→" if args.push else "←"
    header(f"conf_sync {arrow} {name}", desc)

    stats = {"new": 0, "upd": 0, "same": 0, "only": 0, "pruned": 0}

    ok_all = True
    for job in jobs:
        ok_all &= run_job(job, args.push, args.dry_run, args.prune, args.quiet, stats)

    changed = stats["new"] + stats["upd"] + stats["only"]
    if changed or not args.quiet:
        blank()

    summary = (f"新增 {hl(stats['new'])} · 更新 {hl(stats['upd'])} · "
               f"未变 {hl(stats['same'])}")
    if stats["only"]:
        summary += f" · 仅单侧 {hl(stats['only'])}"
    console.print(f"  {summary}")

    if args.dry_run:
        console.print(f"  {dim('dry-run 模式，什么都没写喵~')}")
    elif ok_all:
        done("配置搬好啦~")

    return ok_all


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(
        description="dotfiles 唯一的配置同步器喵~（默认本地 → 仓库）",
    )
    parser.add_argument("target", nargs="?",
                        help="同步目标，不带就弹 gum 选择器 / 列清单")
    parser.add_argument("-n", "--dry-run", action="store_true",
                        help="只预览，不真的写入")
    parser.add_argument("--push", action="store_true",
                        help="反向：仓库 → 本机（部署到新机器）")
    parser.add_argument("--prune", action="store_true",
                        help="删除对侧多出来、本侧没有的文件")
    parser.add_argument("-q", "--quiet", action="store_true",
                        help="只显示有变化的文件")
    args = parser.parse_args(argv)

    # ✦ 不带目标：交互终端弹 gum 选择器，管道/CI 里退回清单喵~
    if not args.target:
        if not gum_ready():
            list_targets()
            return 0
        targets = pick_targets()
        if not targets:
            console.print(f"  {dim('没选目标，什么都没做喵~')}")
            return 0
    else:
        if args.target not in TARGETS:
            err(f"未知目标：{hl(args.target)}")
            list_targets()
            return 1
        targets = [args.target]

    ok_all = True
    for name in targets:
        ok_all &= run_target(name, args)

    if len(targets) > 1:
        blank()
        console.print(f"  {dim('一共跑了 ' + str(len(targets)) + ' 个目标喵~')}")
        if ok_all:
            done("全部搞定啦~")

    # ✦ 只有真出错才返回非零，让 `mise run sync all` 不会因为「仅单侧」中断
    return 0 if ok_all else 1


if __name__ == "__main__":
    sys.exit(main())
