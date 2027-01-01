# 我的 Terminal 工作流

> 最后更新：2026-12-20

## 环境

| 项目 | 内容 |
|------|------|
| 终端 | Konsole · Kitty |
| 配色方案 | Catppuccin Mocha 紫色调（我的最爱） |
| 鼠标主题 | Cartoonish-Bold |
| 字体 | Maple Mono NF CN |
| Shell | Fish |

## 日常工具

| 工具 | 用途 | 状态 |
|------|------|------|
| 67 | 双窗格文件管理器 | 备用 |
| [yazi](https://github.com/sxyazi/yazi) | 文件管理器（`y` 键进入，退出后 cd 到浏览目录） | 主力 |
| [neko](https://github.com/FLT18355/neko) | 音乐播放器 | 主力 |
| [gitx](https://github.com/FLT18355/gitx-tui) | GitHub 工具箱 TUI，配置在 `config/gitx-tui/` | 主力 |
| [starship](https://github.com/starship/starship) | 命令行提示符 | 主力 |
| [atuin](https://github.com/atuinsh/atuin) | Shell 历史管理 | 主力 |
| [fzf](https://github.com/junegunn/fzf) | 模糊搜索（已替代 tv） | 主力 |
| [zoxide](https://github.com/ajeetdsouza/zoxide) | 智能 cd | 主力 |
| [tuios](https://github.com/Gaurav-Gosain/tuios) | 终端平铺器 | 主力 |
| [herdr](https://github.com/herdrdev/herdr) | AI 时代的 tmux | 备用（已被 tuios 基本取代） |
| [lazygit](https://github.com/jesseduffield/lazygit) | Git 交互界面 | 主力 |
| [obsidian](https://obsidian.md) | 写笔记 | 主力 |
| [toolbox-hub](https://github.com/emoeem/toolbox-hub) | 工具箱 | 主力 |
| [mise](https://github.com/jdx/mise) | 版本管理 / 任务运行 | 主力 |
| [bat](https://github.com/sharkdp/bat) · [eza](https://github.com/eza-community/eza) · [dust](https://github.com/bootandy/dust) | `cat` / `ls` / `du` 的现代替代 | 主力 |
| [gdu](https://github.com/dundee/gdu) | 磁盘占用分析（`gdu-go`） | 主力 |

**herdr 插件**

- herdr-sidebar：侧边栏
- herdr-auto-title：自动标题

## 玩具

| 工具 | 说明 | 安装 |
|------|------|------|
| metrocity | 屏保 | `cargo install metrocity` |
| [pipes-rs](https://github.com/lhvy/pipes-rs) | 屏保 | |

## 包管理器

- [Neoarch](https://github.com/sanjayadanushka712/Neoarch)
- [Homebrew](https://brew.sh)
- [uv](https://github.com/astral-sh/uv)：Python
- [bun](https://bun.sh)：TS / JS

## 代码编辑器

- [ttt](https://github.com/eugenioenko/ttt)
- neovim

## Agent

- [pi](https://github.com/earendil-works/pi)：主力 Agent
- [oh-my-pi](https://github.com/can1357/oh-my-pi)：`omp`
- [opencode](https://github.com/anomalyco/opencode)
- [Crush](https://charm.land/crush)：`crush`，Charm 家的终端 Agent

## Skills

- [taste-skill](https://github.com/Leonxlnx/taste-skill)：让 AI 做的前端效果更棒
- [impeccable](https://github.com/pbakaus/impeccable)：去掉 AI 做的前端的 AI 味

## 网关

- [magpie](https://github.com/yetone/magpie)：所有 Agent 共用的模型网关。桌面端是一个窗口加菜单栏图标（`tray` / `panel`），终端里也能跑（`magpie tui`，无桌面环境时顺带把网关也开着）
  - 统一入口：`magpie <agent> <provider>/<model>` 直接给 pi / opencode / crush / claude 切模型；`magpie disconnect` 恢复 Agent 原设置
  - 用量与额度：`useFor` 配 own/sub/pool 三种额度来源，菜单栏按 `trayUsageEvery` 轮询展示
  - 模型输出长度：`modelOutputs` 里按 `sensenova/*` 这类通配设 `max_tokens`（本机配的是 32000）
  - 国内镜像：`chinaMirror` + `updateMirror` 走 `https://v4.gh-proxy.org/`
  - 配置在 `config/magpie/settings.json`，随 dotfiles 同步

## Proot（Termux）

- [proot-distro-i18n](https://github.com/masgzy/proot-distro-i18n)：proot-distro 强化版

## 相关文档

- [pi 扩展清单](./pi-extensions.md)
- [omp 插件](./omp-plugins.md)
- [Homebrew Tap](./homebrew-tap.md)
- [Catppuccin 配色变体](./color/README.md)
