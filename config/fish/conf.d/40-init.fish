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
        # 清掉旧的 init 脚本缓存，避免改配置后 transient 等设置不刷新喵
        find ~/.cache/oh-my-posh -maxdepth 1 -name 'init.*.fish' -delete 2>/dev/null
        oh-my-posh init fish --config ~/.config/oh-my-posh/config.json | source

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
