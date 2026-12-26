# ============================================
# 用户自定义键绑定入口（fish 官方钩子）
# ============================================
# fish 初始化完默认键位后会自动调用这个函数，所以这里 bind 优先级最高，
# 能盖住 autopair / puffer / fzf --fish 抢走的键喵~
#
# 这里只做绑定，函数本体在 functions/fzf_tab_complete.fish，
# fish 会在第一次按 Tab 时按需加载它喵。

function fish_user_key_bindings
    # Tab → fzf 模糊补全
    bind -M default \t fzf_tab_complete
    bind -M insert \t fzf_tab_complete

    # Shift-Tab → 原生补全搜索模式
    bind -M default shift-tab complete-and-search
    bind -M insert shift-tab complete-and-search
end
