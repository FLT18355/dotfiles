# Tab 补全：空行走原生，其余弹 fzf 模糊搜索喵~
#
# 放在 functions/ 下是为了让 fish 按需自动加载，
# 这样不管 fish_user_key_bindings 和 conf.d 谁先跑都没问题喵。

# 把所有缩写的「展开结果」列出来喵~（rmrf -> rm -rf）
function __fzf_abbr_values
    for def in (abbr --show)
        set -l val (string replace -r '^abbr -a -- \S+ ' '' -- $def)
        set -l val (string trim --chars="'" -- $val)
        test -n "$val"; and echo -- $val
    end
end

# 把命令行开头的缩写展开喵~
# fzf 补全可能把 gwr 这种缩写名带个空格插进缓冲区，
# 回车时 fish 只认「光标紧跟在缩写后面」，这样就不会展开了，所以这里补一刀。
function __fzf_expand_abbr_head
    set -l line (commandline -pc)
    set -l head (string split -m 1 ' ' -- $line)[1]
    test -n "$head"; or return

    # ✦ 命令行已经长成某个缩写的展开结果了，就别再展开了喵~
    #   不然 rmrf -> rm -rf 之后 rm 也是缩写，会被再补一刀变成 rm -i -rf 喵……
    for val in (__fzf_abbr_values)
        if string match -q -- "$val" $line
            return
        end
        if string match -q -- "$val *" $line
            return
        end
    end

    set -l prefix "abbr -a -- $head "
    for def in (abbr --show)
        string match -q -- "$prefix*" $def
        or continue

        set -l value (string trim --chars="'" -- (string replace -- "$prefix" "" $def))
        test -n "$value"; or return

        # ✦ 已经展开过就别再展开喵~（不然 cp -iv 会变成 cp -iv -iv）
        string match -q -- "$value" $line
        or string match -q -- "$value *" $line
        and return

        # 保留缩写后面的参数，只替换命令开头喵~
        set -l rest (string sub -s (math (string length -- $head) + 2) -- $line)
        commandline -r -- "$value $rest"
        return
    end
end

function fzf_tab_complete --description 'Tab 补全：空行走原生，其余弹 fzf 模糊搜索'
    # 空命令行：交回原生，列出当前目录内容
    if test -z (commandline -pc)
        commandline -f complete
        return
    end

    # ✦ 先把命令位置的缩写展开喵~
    #   fzf 补全是直接改写缓冲区的，不会触发 fish 的 abbr 展开，
    #   结果 gwr + TAB 补全后回车执行的是没展开的 gwr，直接报「没有这个命令」。
    #   这里手动触发内置的 expand-abbr（等价于按空格时的展开）喵~
    set -l before (commandline -t | string collect)
    commandline -f expand-abbr

    # ✦ 展开后光标要是还黏在参数上（cp -> cp -iv），补个空格喵~
    #   不然 fzf_complete 会把 -iv 当成待补全的 token，再补一个 -iv 出来~
    set -l after (commandline -t | string collect)
    if test -n "$after"; and test "$after" != "$before"
        commandline -i ' '
    end

    # fzf 的补全函数没准备好就退回原生，别让 TAB 变成死键
    if functions -q fzf_complete
        fzf_complete
        # ✦ 补全结果可能插入了缩写名（比如 gw -> gwr），再展开一次喵~
        __fzf_expand_abbr_head
    else
        commandline -f complete
    end
end
