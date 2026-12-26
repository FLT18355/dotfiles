# ============================================
# fzf 模糊补全 → Tab（替代原生补全菜单）
# ============================================
# fzf 官方默认把模糊补全放在 Shift-Tab，TAB 留给 fish 原生。
# 这里反过来：TAB 弹 fzf 模糊搜索，Shift-Tab 回原生搜索模式喵~
#
# ⚠ 文件名必须用字母开头（zz-），因为 conf.d 按字典序加载，
#   autopair.fish / puffer_fish_key_bindings.fish 会抢 \t，
#   我们要排在它们后面才盖得住。那两个是 fisher 管的，别直接改。
#
# 绑定其实有三重保险：
#   1. 这里的 bind（conf.d 最后）
#   2. functions/fish_user_key_bindings.fish（fish 官方钩子，最后调用）
#   3. functions/fzf_tab_complete.fish（按需自动加载，无顺序问题）
#
# 排查：跑 `fzf-tab-doctor` 看绑定状态喵~

# ✦ 自愈：万一 40-init.fish 里的 `fzf --fish | source` 没跑到，
#   fzf_complete 就不存在，TAB 会直接报「未知命令」。这里补一次喵~
if not functions -q fzf_complete
    and type -q fzf
    fzf --fish | source
end

# Tab → fzf 模糊补全（无条件绑定，非交互 shell 里也无害）
bind -M default \t fzf_tab_complete
bind -M insert \t fzf_tab_complete

# Shift-Tab → 原生补全搜索模式（留个回退口）
bind -M default shift-tab complete-and-search
bind -M insert shift-tab complete-and-search
