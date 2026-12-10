# ============================================
# 插件初始化与主题配置
# ============================================

# 第一步就是启用brew
if not set -q HOMEBREW_PREFIX
    eval (/home/linuxbrew/.linuxbrew/bin/brew shellenv)
end

# 禁用默认欢迎语
set -g fish_greeting ""

# 仅在交互式 Shell 中加载以下配置
if status is-interactive

    # 1. 设置终端主题 + mise
    fish_config theme choose catppuccin-mocha
    ~/.local/bin/mise activate fish | source

    # 2. 提示符配置 (Starship)
    starship init fish | source
    if type -q enable_transience
        enable_transience
    end

    # 3. 模糊搜索与目录跳转 (注意：fzf 必须放在 Atuin 前面)
    fzf --fish | source
    zoxide init fish | source

    # 4. 历史记录管理 (Atuin)
    # 禁用 Atuin 自动绑键，防止冲突
    set -gx ATUIN_NOBIND "true"
    atuin init fish | source
    
    # 【核心修复】强行把 fzf 抢走的 Ctrl+R 夺回来交给 Atuin
    # 在 Fish 中 \cr 代表 Ctrl+R，比直接写 ctrl-r 更可靠
    bind \cr _atuin_search
    bind -M insert \cr _atuin_search
    
    # 5.其它
    toolbox-hub widget fish | source

end