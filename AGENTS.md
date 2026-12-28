# AGENTS.md

Arch Linux（aarch64，常经 Termux/proot）的个人 dotfiles 仓库：没有构建步骤、没有应用入口、没有 CI 之外的测试。内容是各工具配置，加上让本机与仓库保持同步的辅助脚本。

## 结构

- `config/<工具>/` — 配置源头（fish、yazi、opencode、pi、crush、mise 等约 30 个）。已部署的机器上 `install.sh` 把它们软链进 `~/.config/`，所以改这里就等于改正在用的配置。
- `install.sh` — 软链安装器：`config/*` → `~/.config/*`，`.local/*/*` → `~/.local/*/*`。`-n` 预览、`-l` 列条目、`-o NAME` 只装指定（可重复）、`-u` 只删指向本仓库的链、`-f` 先备份成 `*.bak.<时间戳>` 再覆盖。`scripts/`、`mod/` 故意不装。
- `mod/` — 四个自写单文件 CLI：`catppuccin`、`replace`、`x`（bash + gum 解压，自动选 7z/tar/unzip/unrar/unar/gzip，缺密码时用 gum 问）、`clean`（gum 交互清各包管理器缓存，含 `mise` 的 `cache clear` + `prune`，`-v` 看具体输出）。`mise run mod` 拷进 `~/.local/bin`（跳过 `*.md|*.toml|*.lock`）。
- `scripts/` — 全部代码：
  - `lib/_style.py` — 共享的 rich/Catppuccin 控制台辅助。用它的脚本必须先 `sys.path.insert(0, …/scripts/lib)` 再 import。没有别的共享模块。交互函数（`confirm` / `choose` / `choose_multi` / `ask`）在交互终端且装了 `gum` 时调 gum，否则退回 rich 的输入实现。
  - `updater/*.py` — 从 GitHub Releases 装二进制到 `~/.local/bin`（jj、herdr、omp、gxt、mise、tuios），校验 sha256 不匹配就中止，全走 `v4.gh-proxy.org` 代理。
  - `sync/` — 本地 ↔ 仓库，默认**本地 → 仓库**；`--push` 反向、`-n` 预览、`--prune` 删多余：
    - `conf_sync.py <目标>` — 所有配置同步都在这一个脚本里，目标表 `TARGETS`（`Job` 数据类）声明每份配置的本地/仓库路径、白名单 `files`/`dirs`、黑名单 `deny_names`/`deny_dirs`/`deny_globs`，以及可选的 `text_out`（进仓库前清洗）/`text_in`（写回本机前处理）钩子：
      - `fish`：整目录，挡 `fish_variables` 等单机状态。
      - `crush`：`crushrc`/`no-init.tpl`/`prompt.md`/`themes/`，挡 `crush.json`。
      - `mise`：只同步 `config.toml`。
      - `pi`（`~/.pi/agent`）：白名单 + 黑名单。
      - `git`：lazygit / `~/.config/git` / catppuccin 配色整份搬；`~/.gitconfig` 走 `text_out` 脱敏（丢 `[safe]`、`[credential]`、`user.email`、带 token/secret 的键，家目录路径 → `~`），`--push` 时 `text_in` 把本机敏感段补回去。
      - `ocjson`：opencode.json 走 `text_out` 剥掉 `provider`/`providers`（带真 apiKey），`one_way` 单向、没有 `--push`。
    - `pi_list.py` 生成 `doc/pi-extensions.md`；`get_packages.py [pacman|bun]` 导出包清单到 `scripts/packages/`。
  - `cache/clean.sh`（`-l` 列表、`-n` 预览）、`daily_update.py`（pacman 前台 + brew 后台并行 → brew/mise upgrade → 清缓存，每步都问）、`media/`。
- `doc/` — 笔记，`workflow.md` 是总览；带"由 `scripts/...` 自动生成"头的文件重新生成，别手改。
- `mise.toml` — 唯一的任务入口。

## 命令

一律走 mise（不带参数列出全部）：

- `mise run sync` — 交互终端弹 gum 多选菜单，管道/CI 里列目标；`mise run sync <目标> [参数]`，目标为 `pi-list | get-packages | pi-sync | ocjson | crush | fish | mise | git | yazi | tuios | magpie | dust | fastfetch | check | all`，参数只给选中的那个。`check` 是只读 diff；`all` 跑 pi-list + get-packages + pi-sync + ocjson + mise + git + yazi + tuios + magpie + dust + fastfetch。
- `mise run update <脚本>` — 跑 `scripts/updater/<脚本>.py`。
- `mise run mod` · `clean-cache [-n|-l] [管理器…]` · `ship "消息"`（add + commit + push）· `tag <版本> <消息>`。

## 校验（CI）

`.github/workflows/ci.yml` 跑在 push/PR 到 main，推送前本地镜像一遍：所有 `config/fish/**/*.fish` 跑 `fish -n` → `python3 -m compileall -q scripts` → 所有 `*.sh` 跑 `shellcheck -S error`（`install.sh` 用 `bash -n`）→ 解析所有 `.json`/`.toml` → `mise tasks validate`。

## 约定

- 注释和用户可见文案用中文 + 猫咪味（喵~）。Shell 用 `set -euo pipefail`，并相对自身位置解析仓库根（`BASH_SOURCE` / `Path(__file__)`）。
- Python 只用标准库 + 经 `_style.py` 引入的 `rich`，不加 pip 依赖。
- **密件绝不进仓库**：密钥放 `~/.secrets/`，`.gitignore` 拦 `secrets*` / `*_API_KEY` / `*.secret`。同步走白名单，新文件要手动加；含密件或单机状态的东西**加进拒绝名单**。
- 单机状态别提交：`config/fish/fish_variables`、`config/herdr/plugins.json`、`config/crush/crush.json`、根下 `.crush/`、`.pi/`、`tmp/`。

## 坑点

- `mise.toml` 的 `run` 脚本会被 **Tera 渲染**：bash 里别写 `${#arr[@]}`（`#` 会被当注释吃掉后半行），可变参数靠 `eval "ARGS=(${usage_xxx:-})"` 还原。
- `mise run sync <目标>` 底下全是 `scripts/sync/conf_sync.py <目标>`，新增配置只要往 `TARGETS` 里加一个 `Job`，别另开脚本喵。
- `config/yazi/plugins/` 不入库（vendored 插件太占空间），靠 `config/yazi/package.toml` 声明依赖，本机用 `ya pkg install` 装；`conf_sync.py yazi` 把 `plugins/` 列进了 `deny_dirs`，别把它同步回去喵。
- `.atuin`、`.gdu.yaml` 等根级 dotfile `install.sh` 不管，当作就地提交处理。
- 更新器 sha256 校验失败是空操作，绝不会弄坏已有二进制。
- `doc/pi-extensions.md` 嵌着生成机的绝对路径，这是预期的快照。
- `scripts/packages/Brewfile` 是历史遗留（brew 已移除），不再更新。
