<div align="center">

<img src="./assets/1544x1544_circle.png" width="150" alt="logo">

# ✦ FLT18355's Dotfiles

**在 Arch 上喵呜的世界，一切都是 Catppuccin Mocha**

*Arch Linux ARM · Termux/proot · 用 ❤️ 和 ☕ 一点点搭起来的*

<br>

[![Last Commit](https://img.shields.io/github/last-commit/FLT18355/dotfiles?style=flat&labelColor=cba6f7&color=313244&logo=git&logoColor=11111b)](https://github.com/FLT18355/dotfiles)
[![Repo Size](https://img.shields.io/github/repo-size/FLT18355/dotfiles?style=flat&labelColor=cba6f7&color=313244)](https://github.com/FLT18355/dotfiles)
[![License](https://img.shields.io/github/license/FLT18355/dotfiles?style=flat&labelColor=cba6f7&color=313244)](LICENSE)
[![Built with OpenCode](./assets/badge/opencode-built-with-mocha.svg)](https://opencode.ai)
[![Built with Pi](./assets/badge/pi-built-with-mocha.svg)](https://pi.dev)

<br>

![Arch Linux ARM](https://img.shields.io/badge/-Arch%20Linux%20ARM-313244?style=flat&labelColor=cba6f7&logo=archlinux&logoColor=11111b)
![Openbox](https://img.shields.io/badge/-Openbox-313244?style=flat&labelColor=cba6f7&logo=xorg&logoColor=11111b)
![Fish](https://img.shields.io/badge/-Fish-313244?style=flat&labelColor=cba6f7&logo=gnu-bash&logoColor=11111b)
![mise](https://img.shields.io/badge/-mise-313244?style=flat&labelColor=cba6f7&logo=rubygems&logoColor=11111b)
![Catppuccin Mocha](https://img.shields.io/badge/-Catppuccin%20Mocha-313244?style=flat&labelColor=cba6f7&logo=palette&logoColor=11111b)

<br>

<img src="./assets/p1.webp" alt="screenshot">

</div>

<br>

## ✨ 一览

| | 特性 | 说明 |
|:--:|:--|:--|
| 🎨 | **统一美学** | 终端、编辑器、窗口管理器、配色方案——全线 Catppuccin Mocha 紫色调 |
| ⚡ | **极速启动** | Openbox + 高度精简的配置，低配机器和手机 proot 里也能飞起来 |
| 🐚 | **Fish Shell** | 智能补全、语法高亮、starship 提示符，还有一整套缩写和别名 |
| 🛠️ | **自建工具链** | [gitx](https://github.com/FLT18355/gitx-tui)、[neko](https://github.com/FLT18355/neko)、[tuios](https://github.com/Gaurav-Gosain/tuios) 等 TUI，一键装、一键更 |
| 🔄 | **双向同步** | 配置在本机和仓库之间来回搬，换机器一条命令就能铺开 |
| 🤖 | **对 AI 友好** | `AGENTS.md` + `doc/` 写清了全部约定，丢给 AI 也能照着部署 |

<br>

## 🚀 快速开始

```bash
git clone git@github.com:FLT18355/dotfiles.git
cd dotfiles

./install.sh -l    # 看看会装哪些条目
./install.sh -n    # 预览会创建哪些软链接
./install.sh       # 真正安装（已存在的目标默认跳过）
./install.sh -f    # 要覆盖时先备份成 *.bak.<时间戳>
```

> **映射规则**：`config/*` → `~/.config/*`，`.local/*/*` → `~/.local/*/*`
>
> 只装某几个：`./install.sh -o fish -o yazi`
> 反悔想撤：`./install.sh -u`（只删指向本仓库的软链，别的一概不碰）
>
> `scripts/` 和 `mod/` **不会**自动安装——脚本按需复制或加进 `PATH`，`mod/` 用 `mise run mod`。

<br>

## 🧩 mise 任务

仓库里所有操作都从 mise 出发，不带参数就是任务清单：

| 命令 | 做什么 |
|:--|:--|
| `mise run sync` | 列出所有可同步的目标 |
| `mise run sync all` | 一键：pi 扩展清单 + luna 包快照 + pi / opencode / mise / git / yazi / tuios 配置 |
| `mise run sync check` | 只读预览，看看本机和仓库差在哪 |
| `mise run update <脚本>` | 更新自建 CLI（jj / herdr / omp / gxt / mise / tuios） |
| `mise run mod` | 把 `mod/` 里的小工具装进 `~/.local/bin` |
| `mise run clean-cache` | 清理包管理器缓存（`-n` 预览 · `-l` 列表 · `-y` 全清） |
| `mise run ship "消息"` | `add` + `commit` + `push` 一条龙 |
| `mise run tag v1.0.0 "说明"` | 打附注标签并推送 |

<br>

## 🧰 工具链

<table>
<tr>
<td valign="top" width="50%">

**终端 · Shell**
- Konsole · [kitty](https://sw.kovidgoyal.net/kitty/)
- [fish](https://fishshell.com/)
- [starship](https://starship.rs/)
- [atuin](https://github.com/atuinsh/atuin) · [zoxide](https://github.com/ajeetdsouza/zoxide)
- [fzf](https://github.com/junegunn/fzf) · [bat](https://github.com/sharkdp/bat) · [eza](https://github.com/eza-community/eza)

**窗口 · 桌面**
- Openbox · picom · Kvantum
- [fastfetch](https://github.com/fastfetch-cli/fastfetch)

</td>
<td valign="top" width="50%">

**TUI 主力**
- [yazi](https://github.com/sxyazi/yazi) · [lazygit](https://github.com/jesseduffield/lazygit)
- [gitx-tui](https://github.com/FLT18355/gitx-tui) · [tuios](https://github.com/Gaurav-Gosain/tuios)
- [neko](https://github.com/FLT18355/neko) · [herdr](https://github.com/herdrdev/herdr)
- [ttt](https://github.com/eugenioenko/ttt)

**版本 · 包管理**
- [mise](https://github.com/jdx/mise) · [uv](https://github.com/astral-sh/uv) · [bun](https://bun.sh)

</td>
</tr>
</table>

<br>

## 📁 仓库结构

```
dotfiles/
├── config/          # 各工具配置 → 软链到 ~/.config/
├── .local/          # 杂项资源 → 软链到 ~/.local/
├── mod/             # 自写单文件 CLI：catppuccin / replace / x / clean
├── scripts/
│   ├── lib/         # 共享的 rich 控制台样式
│   ├── updater/     # 从 GitHub Releases 更新自建 CLI
│   ├── sync/        # 本机 ↔ 仓库的双向同步
│   ├── cache/       # 包管理器缓存清理
│   └── media/       # 图片 / 视频小工具
├── doc/             # 笔记与自动生成的清单
├── install.sh       # 软链安装器
└── mise.toml        # 任务入口
```

<br>

## 🔐 密件处理

真实密钥放 `~/.secrets/`，仓库只留去密后的配置：

- `.gitignore` 拦住 `secrets*`、`*_API_KEY`、`*.secret`
- 同步脚本各自带拒绝名单，认证文件、带 apiKey 的模型存储、会话记录一个都进不来
- `conf_sync` 写盘前会剥掉 `provider` / `providers`，`.gitconfig` 会脱敏（邮箱、`[safe]`、`[credential]` 不进仓库）

<br>

## 🤖 丢给 AI 部署

`AGENTS.md` 记着仓库的约定、坑点和校验方式，`doc/workflow.md` 是环境总览。
直接说「照着 AGENTS.md 部署这个仓库」就行喵。

<br>

## 📄 License

[Apache-2.0](LICENSE) · 随便拿去玩，别删掉作者就行喵 ✦
