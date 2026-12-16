bin_dir := env_var_or_default('HOME', '') + '/.local/bin'

# 默认执行：列出所有可用命令
default:
    @just --list --unsorted

# ==========================================
#  文档与配置同步
# ==========================================

# 文档生成 + 配置同步：just sync [pi-list|get-packages|pi-sync|all] [参数]
sync target="all" *args:
    #!/usr/bin/env bash
    set -euo pipefail

    run_pi_list()      { echo "✦ 生成 pi 扩展清单..."; scripts/pi-list.sh; }
    run_get_packages() { echo "✦ 导出包清单..."; scripts/get-packages.sh {{args}}; }
    run_pi_sync()      { echo "✦ 同步 pi 配置..."; scripts/pi_sync.py {{args}}; }

    case "{{target}}" in
        pi-list)      run_pi_list ;;
        get-packages) run_get_packages ;;
        pi-sync)      run_pi_sync ;;
        all)
            run_pi_list
            run_get_packages
            run_pi_sync
            ;;
        *)
            echo "未知目标：{{target}}"
            echo "可用：pi-list | get-packages | pi-sync | all"
            exit 1
            ;;
    esac

    echo "✓ 全部搞定啦~ ✦"

# ==========================================
#  缓存清理
# ==========================================

# 看看哪些管理器装了：just clean-cache-list
clean-cache-list:
    @scripts/cache/clean.sh -l

# 预览要执行的清理命令：just clean-cache-dry [pip bun ...]
clean-cache-dry *args:
    @scripts/cache/clean.sh -n {{args}}

# 清理包管理器缓存（交互，可指定管理器）：just clean-cache [pip bun ...]
clean-cache *args:
    @scripts/cache/clean.sh {{args}}

# ==========================================
#  更新脚本管理
# ==========================================

# 列出所有可用的更新脚本
update-list:
    @echo "󰍉 可用的更新脚本有："
    @ls scripts/updater/*.py | xargs -n 1 basename | sed 's/\.py$//' | awk '{print " 󰁔 just update " $1}'

# 运行更新脚本：just update <脚本名> (不带参数则列出所有可用脚本)
update script="":
    #!/usr/bin/env bash
    set -e

    if [ -z "{{script}}" ]; then
        just update-list
        exit 0
    fi

    FILE="scripts/updater/{{script}}.py"

    if [ ! -f "$FILE" ]; then
        echo "󰅚 错误：找不到脚本 $FILE"
        just update-list
        exit 1
    fi

    echo "󰁔 正在执行：$FILE"
    python "$FILE"
    echo "󰄬 脚本执行完毕！"

# ==========================================
#  部署
# ==========================================

# 部署 mod/ 下所有工具到 ~/.local/bin：just mod
mod:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "󰏗 开始暴力部署 mod/ 下的所有工具到 {{bin_dir}}..."
    mkdir -p "{{bin_dir}}"
    echo "󰄬 正在同步..."
    for file in mod/* mod/.[!.]*; do
        [ -e "$file" ] || continue
        [ -f "$file" ] || continue
        filename=$(basename "$file")
        case "$filename" in
            *.md|*.toml|*.lock) continue ;;
        esac
        echo " 󰄬 覆盖: $filename"
        rm -rf "{{bin_dir}}/$filename"
        cp -a "$file" "{{bin_dir}}/"
    done
    echo "✨ 部署完成！已覆盖至 {{bin_dir}}"

# ==========================================
#  Git 自动化
# ==========================================

# 提交并推送：just ship "提交信息"
ship msg:
    #!/usr/bin/env bash
    set -euo pipefail
    if [ -z "$(git status --porcelain)" ]; then
        echo "󰀦  没有需要提交的变更。"
        exit 0
    fi
    git add .
    git commit -m "{{msg}}"
    BRANCH=$(git branch --show-current)
    echo "󰁔  推送分支 $BRANCH..."
    git push origin "$BRANCH"

# 安全的打标签：just tag v1.0.0 "发布说明"
tag version message:
    #!/usr/bin/env bash
    set -euo pipefail
    if [ -n "$(git status --porcelain)" ]; then
        echo "󰀦  工作区有未提交的改动，先提交再打标签！"
        exit 1
    fi
    if git rev-parse -q --verify "refs/tags/{{version}}" >/dev/null; then
        echo "󰀦  标签 {{version}} 已存在，先删掉再来喵"
        exit 1
    fi
    echo "󰓻  正在创建标签 {{version}}..."
    git tag -a "{{version}}" -m "{{message}}"
    echo "󰁔  推送标签到远端..."
    git push origin "{{version}}"
    echo "󰄬  标签 {{version}} 已创建并推送！"
