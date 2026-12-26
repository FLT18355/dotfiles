#!/usr/bin/env bash
# 把仓库配置软链到 $HOME（config/* → ~/.config/*，.local/*/* → ~/.local/*/*）
# 用法: ./install.sh [选项]
#   -n, --dry-run     只打印，不创建链接
#   -f, --force       目标已存在时先备份为 *.bak.<时间戳> 再覆盖（默认跳过）
#   -l, --list        列出会安装的条目，然后退出
#   -o, --only NAME   只装指定条目，可重复；NAME 就是 config/ 下的目录名
#   -u, --uninstall   删掉指向本仓库的软链（其它东西一律不碰）
#   -h, --help        显示这段帮助
set -euo pipefail
cd "$(dirname "$0")"

REPO=$(pwd -P)

dry=0
force=0
list_only=0
uninstall=0
only=()

# 只在真终端里上色喵~
if [[ -t 1 ]]; then
    c_reset=$'\e[0m'
    c_dim=$'\e[38;5;146m'
    c_lav=$'\e[38;5;183m'
    c_pink=$'\e[38;5;218m'
    c_green=$'\e[38;5;151m'
    c_peach=$'\e[38;5;216m'
    c_red=$'\e[38;5;210m'
else
    c_reset="" c_dim="" c_lav="" c_pink="" c_green="" c_peach="" c_red=""
fi

n_linked=0
n_ok=0
n_skipped=0
n_backup=0
n_removed=0

info() { printf '  %s✦%s %s\n' "$c_lav" "$c_reset" "$*"; }
good() { printf '  %s✓%s %s\n' "$c_green" "$c_reset" "$*"; }
note() { printf '  %s→%s %s\n' "$c_dim" "$c_reset" "$*"; }
skip() { printf '  %s⚠%s %s\n' "$c_peach" "$c_reset" "$*"; }
bad() { printf '  %s✗%s %s\n' "$c_red" "$c_reset" "$*" >&2; }

usage() { sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; }

while (($#)); do
    case $1 in
    # ✦ 合并的短参数，比如 -nu 就等于 -n -u 喵~
    -[nflu]*)
        rest=${1#-}
        while [[ -n $rest ]]; do
            case ${rest:0:1} in
            n) dry=1 ;;
            f) force=1 ;;
            l) list_only=1 ;;
            u) uninstall=1 ;;
            *)
                bad "未知参数: -${rest:0:1}"
                usage >&2
                exit 1
                ;;
            esac
            rest=${rest:1}
        done
        ;;
    -n | --dry-run) dry=1 ;;
    -f | --force) force=1 ;;
    -l | --list) list_only=1 ;;
    -u | --uninstall) uninstall=1 ;;
    -o | --only)
        shift
        [[ $# -gt 0 ]] || {
            bad "-o 后面要跟条目名喵~"
            exit 1
        }
        only+=("$1")
        ;;
    --only=*) only+=("${1#*=}") ;;
    -h | --help)
        usage
        exit 0
        ;;
    *)
        bad "未知参数: $1"
        usage >&2
        exit 1
        ;;
    esac
    shift
done

# 判断某个条目要不要装喵~ 给了 -o 就只装列出来的
wanted() {
    ((${#only[@]} == 0)) && return 0
    local want name=$1
    for want in "${only[@]}"; do
        [[ $want == "$name" ]] && return 0
    done
    return 1
}

# 收集要处理的 (源, 目标) 对喵~
pairs=()
collect() {
    local src_root=$1 dst_root=$2 src name
    for src in "$src_root"/*; do
        [[ -e $src ]] || continue
        name=${src##*/}
        wanted "$name" || continue
        pairs+=("$src" "$dst_root/$name")
    done
}

collect config "$HOME/.config"
for src in .local/*/*; do
    [[ -e $src ]] || continue
    [[ -d $src ]] || continue
    name=${src#.local/*/}
    wanted "$name" || continue
    pairs+=("$src" "$HOME/$src")
done

if ((${#pairs[@]} == 0)); then
    skip "没有匹配的条目喵~ 看看 -l 列出来的名字"
    exit 1
fi

if ((list_only)); then
    info "会安装 $(( ${#pairs[@]} / 2 )) 个条目："
    for ((i = 0; i < ${#pairs[@]}; i += 2)); do
        printf '    %s%s%s → %s\n' "$c_pink" "${pairs[i]}" "$c_reset" "${pairs[i + 1]}"
    done
    exit 0
fi

# 这个软链是不是本仓库装的喵~ 用来做安全卸载
owned_by_repo() {
    local dst=$1 target
    [[ -L $dst ]] || return 1
    target=$(readlink -f "$dst" 2>/dev/null) || return 1
    [[ -n $target && $target == "$REPO"/* ]]
}

link() {
    local src=$1 dst=$2 resolved
    resolved=$(readlink -f "$src")

    if [[ -L $dst ]] && [[ $(readlink -f "$dst") == "$resolved" ]]; then
        note "已链接 ${dst/#$HOME/\~}"
        n_ok=$((n_ok + 1))
        return
    fi

    if [[ -e $dst || -L $dst ]]; then
        if ((!force)); then
            skip "跳过 ${dst/#$HOME/\~}（已存在，用 -f 备份后覆盖）"
            n_skipped=$((n_skipped + 1))
            return
        fi
        if ((dry)); then
            note "[dry-run] 备份 ${dst/#$HOME/\~} → *.bak.<时间戳>"
        else
            mv "$dst" "$dst.bak.$(date +%Y%m%d%H%M%S)"
        fi
        n_backup=$((n_backup + 1))
    fi

    if ((dry)); then
        note "[dry-run] 链接 ${dst/#$HOME/\~} → ${src#./}"
        n_linked=$((n_linked + 1))
        return
    fi

    mkdir -p "$(dirname "$dst")"
    ln -s "$resolved" "$dst"
    good "链接 ${dst/#$HOME/\~} → ${src#./}"
    n_linked=$((n_linked + 1))
}

remove_link() {
    local dst=$1
    owned_by_repo "$dst" || return 0
    if ((dry)); then
        note "[dry-run] 删除软链 ${dst/#$HOME/\~}"
    else
        rm "$dst"
        good "已删除软链 ${dst/#$HOME/\~}"
    fi
    n_removed=$((n_removed + 1))
}

if ((uninstall)); then
    info "从 ${REPO/#$HOME/\~} 卸载 $(( ${#pairs[@]} / 2 )) 个条目："
    for ((i = 0; i < ${#pairs[@]}; i += 2)); do
        remove_link "${pairs[i + 1]}"
    done
    printf '\n'
    if ((n_removed == 0)); then
        note "没有找到指向本仓库的软链，什么都没删喵~"
    else
        info "共移除 ${c_pink}${n_removed}${c_reset} 个软链"
    fi
    exit 0
fi

if ((dry)); then
    info "[dry-run] 看看会怎么装（不写盘）"
else
    info "开始安装 $(( ${#pairs[@]} / 2 )) 个条目喵~"
fi
printf '\n'

for ((i = 0; i < ${#pairs[@]}; i += 2)); do
    link "${pairs[i]}" "${pairs[i + 1]}"
done

printf '\n  %s新装 %s%s  %s·%s  %s已就绪 %s%s  %s·%s  %s跳过 %s%s' \
    "$c_dim" "$c_lav" "$n_linked" "$c_dim" "$c_reset" \
    "$c_dim" "$c_lav" "$n_ok" "$c_dim" "$c_reset" \
    "$c_dim" "$c_lav" "$n_skipped"
((n_backup)) && printf '  %s·%s  %s备份 %s%s' "$c_dim" "$c_reset" "$c_dim" "$c_lav" "$n_backup"
printf '%s\n' "$c_reset"

if ((dry)); then
    printf '  %s(dry-run，什么都没写喵~)%s\n' "$c_dim" "$c_reset"
elif ((n_skipped)); then
    printf '  %s跳过的那几个加 -f 就会备份后覆盖喵~%s\n' "$c_dim" "$c_reset"
else
    printf '  %s%s全部搞定啦~ ✦%s\n' "$c_lav" "" "$c_reset"
fi
