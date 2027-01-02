# AGENTS.md

Arch Linux（aarch64，常经 Termux/proot）的个人 dotfiles：无构建步骤、无应用入口，内容是各工具配置 + 本机 ↔ 仓库同步脚本。

## 结构

- `config/<工具>/` — 配置源头（约 30 个）。已部署机器上 `install.sh` 软链进 `~/.config/`，改这里即改生效配置。
- `install.sh` — 软链安装器：`config/*` → `~/.config/*`，`.local/*/*` → `~/.local/*/*`；`-n` 预览、`-l` 列条目、`-o NAME` 只装指定（可重复）、`-u` 只删指向本仓库的链、`-f` 先备份 `*.bak.<时间戳>`。`scripts/`、`mod/` 不装。
- `mod/` — 四个单文件 CLI：`catppuccin`、`replace`、`x`（bash + gum 解压，自动选 7z/tar/unzip/unrar/unar/gzip，缺密码用 gum 问）、`clean`（gum 交互清包管理器缓存，含 `mise cache clear` + `prune`，`-v` 详输出）。`mise run mod` 拷进 `~/.local/bin`（跳过 `*.md|*.toml|*.lock`）。
- `scripts/` — 全部代码：
  - `lib/_style.py` — 共享 rich/Catppuccin 控制台辅助；用前先 `sys.path.insert(0, …/scripts/lib)` 再 import；无其他共享模块。交互函数（`confirm`/`choose`/`choose_multi`/`ask`）在交互终端且有 `gum` 时走 gum，否则退回 rich。
  - `updater/*.py` — 从 GitHub Releases 装二进制到 `~/.local/bin`（jj、herdr、omp、gxt、mise、tuios），校验 sha256，全走 `v4.gh-proxy.org`。
  - `sync/conf_sync.py <目标>` — 所有配置同步都在此，`TARGETS`（`Job`）声明本地/仓库路径、白名单 `files`/`dirs`、黑名单 `deny_names`/`deny_dirs`/`deny_globs` 及 `text_out`（进仓库前清洗）/`text_in`（写回本机前处理）钩子。默认**本地 → 仓库**，`--push` 反向、`-n` 预览、`--prune` 删多余。目标：`fish`、`crush`、`mise`、`pi`（`~/.pi/agent`）、`git`（lazygit/`~/.config/git`/catppuccin；`~/.gitconfig` 脱敏丢 `[safe]`/`[credential]`/`user.email`/token，家目录→`~`，`--push` 用 `text_in` 补回）、`yazi`、`tuios`、`magpie`、`dust`、`fastfetch`、`ocjson`（opencode.json 剥 `provider`/`providers`，`one_way` 单向；cli.json 双向）、`copilot`（`~/.copilot` 白名单：指令 / settings / hooks / agents / skills / instructions，providers.json 含密钥、config.json / permissions-config.json 单机状态不同步）。
  - `sync/pi_list.py` 生成 `doc/pi-extensions.md`；`sync/get_packages.py [管理器…]` 调 `luna snapshot` 导出包快照到 `scripts/packages/luna-snapshot.toml`。
  - `cache/clean.sh`（`-l`/`-n`）、`daily_update.py`（pacman 前台 + brew 后台 → brew/mise upgrade → 清缓存，每步问）、`media/`。
- `doc/` — 笔记，`workflow.md` 总览；带"由 `scripts/...` 自动生成"头的文件别手改。
- `mise.toml` — 唯一任务入口。

## 命令

一律走 mise（不带参数列出全部）：

- `mise run sync` — 交互终端弹 gum 多选；管道/CI 里列目标。`mise run sync <目标> [参数]`，目标见上（另有 `pi-list`、`get-packages`、`pi-sync` 别名）；`check` 只读 diff，`all` 跑全部同步目标。
- `mise run update <脚本>` — 跑 `scripts/updater/<脚本>.py`。
- `mise run mod` · `clean-cache [-n|-l] [管理器…]` · `ship "消息"`（add + commit + push）· `tag <版本> <消息>`。

## 校验（CI）

`.github/workflows/ci.yml`（push/PR 到 main）推送前本地镜像：`fish -n` 所有 `config/fish/**/*.fish` → `python3 -m compileall -q scripts` → `shellcheck -S error` 所有 `*.sh`（`install.sh` 用 `bash -n`）→ 解析所有 `.json`/`.toml` → `mise tasks validate`。

## 约定

- 注释和用户可见文案用中文 + 猫咪味（喵~）。Shell 用 `set -euo pipefail`，相对自身位置解析仓库根（`BASH_SOURCE` / `Path(__file__)`）。
- Python 只用标准库 + `_style.py` 引入的 `rich`，不加 pip 依赖。
- **密件绝不进仓库**：密钥放 `~/.secrets/`，`.gitignore` 拦 `secrets*` / `*_API_KEY` / `*.secret`；同步走白名单，新文件要手动加；含密件或单机状态的东西加进拒绝名单。
- 单机状态别提交：`config/fish/fish_variables`、`config/herdr/plugins.json`、`config/crush/crush.json`、`config/yazi/bookmark`、根下 `.crush/`、`.pi/`、`tmp/`。

## 坑点

- `mise.toml` 的 `run` 脚本会被 **Tera 渲染**：别写 `${#arr[@]}`（`#` 当注释吃掉后半行），可变参数靠 `eval "ARGS=(${usage_xxx:-})"` 还原。
- `mise run sync <目标>` 底下全是 `scripts/sync/conf_sync.py <目标>`；新增配置只需往 `TARGETS` 加一个 `Job`。
- `config/yazi/plugins/` 入库：ya pkg 装不了的插件（如 `omp.yazi`、`drag-*`、`fit-*`、`kzw-progress`、`nopreview`）直接同步进仓库；已声明的插件仍由 `package.toml` + `ya pkg install` 管理。
- `.atuin`、`.gdu.yaml` 等根级 dotfile `install.sh` 不管，就地提交。
- 更新器 sha256 校验失败是空操作，不会弄坏已有二进制。
- `doc/pi-extensions.md` 嵌生成机绝对路径是预期快照。
- `scripts/packages/Brewfile` 是历史遗留（brew 已移除），不再更新。
