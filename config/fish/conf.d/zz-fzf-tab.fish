# ============================================
# fzf 模糊补全 · 自愈
# ============================================
# 这里只负责「万一 fzf_complete 不存在就补一次」，
# 真正的键位绑定统一放在 functions/fish_user_key_bindings.fish，
# 那份由 fish 在初始化最后调用，优先级最高，能盖住 autopair / puffer 抢走的 \t。
#
# ⚠ 文件名保持 zz- 开头：conf.d 按字典序加载，我们要排在
#   autopair.fish / puffer_fish_key_bindings.fish 之后喵~（那两个是 fisher 管的，别改）

status is-interactive; or exit

# ✦ 自愈：万一 40-init.fish 里的 `fzf --fish | source` 没跑到，
#   fzf_complete 就不存在，TAB 会直接报「未知命令」。这里补一次喵~
if not functions -q fzf_complete
    and type -q fzf
    fzf --fish | source

    # fzf --fish 会把 Ctrl-R 绑成 fzf-history-widget，
    # 盖掉 40-init 里 Atuin 的绑定，这里补回来喵~
    if functions -q _atuin_search
        bind \cr _atuin_search
        bind -M insert \cr _atuin_search
    end
end
