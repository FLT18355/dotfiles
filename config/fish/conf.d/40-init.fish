# ============================================
# 插件初始化
# ============================================

# 禁用默认欢迎语
set -g fish_greeting ""

# 仅在交互式 Shell 中加载以下配置
if status is-interactive

    # 1. 工具链版本管理 (mise)
    type -q mise; and mise activate fish | source

    # 2. 提示符配置 (Oh My Posh)
    if type -q oh-my-posh
        set -l omp_cfg ~/.config/oh-my-posh/config.json
        set -l omp_init ~/.cache/oh-my-posh/init.*.fish
        # init 脚本带缓存：配置比脚本新（或脚本不存在）才重新生成，
        # 否则直接 source，省掉每次启动都跑一遍 oh-my-posh 的开销喵
        if not test -e "$omp_init[1]"; or test "$omp_cfg" -nt "$omp_init[1]"
            rm -f $omp_init
            oh-my-posh init fish --config $omp_cfg | source
        else
            set -gx POSH_CONFIG $omp_cfg
            set -gx POSH_SESSION_ID (uuidgen 2>/dev/null; or printf '%s-%s' (date +%s%N) (random))
            source $omp_init[1]
        end

        # 提示符前空一行，让命令输出和提示符分开
        if functions -q fish_prompt
            functions -c fish_prompt __omp_fish_prompt
            function fish_prompt
                if test "$_omp_transient" != 1
                    echo
                end
                __omp_fish_prompt
            end
        end
    end

    # 3. 模糊搜索与目录跳转 (注意：fzf 必须放在 Atuin 前面)
    type -q fzf; and fzf --fish | source
    type -q zoxide; and zoxide init fish | source

    # 4. 历史记录管理 (Atuin)
    # 禁用 Atuin 自动绑键，防止冲突
    set -gx ATUIN_NOBIND "true"
    if type -q atuin
        atuin init fish | source
        # 在 Fish 中 \cr 代表 Ctrl+R，比直接写 ctrl-r 更可靠
        bind \cr _atuin_search
        bind -M insert \cr _atuin_search
    end

end
