# Tab 补全：空行走原生，其余弹 fzf 模糊搜索喵~
#
# 放在 functions/ 下是为了让 fish 按需自动加载，
# 这样不管 fish_user_key_bindings 和 conf.d 谁先跑都没问题喵。

# 解析 abbr --show 输出里的名字（abbr -a -- name 'value'）
function __fzf_abbr_name
    string replace -r '^abbr .*?-- (\S+) .*$' '$1' -- "$argv[1]"
end

# 解析 abbr --show 输出里的展开结果，并用 string unescape 还原引号/转义喵~
function __fzf_abbr_value
    set -l raw (string replace -r '^abbr .*?-- \S+ (.*)$' '$1' -- "$argv[1]")
    string unescape -- "$raw"
end

# 命令行开头是否已经是某个缩写的展开结果喵~
# 防止 rmrf -> rm -rf 之后，rm 又被展开成 rm -i -rf 喵……
function __fzf_line_already_expanded -a line
    for def in (abbr --show)
        set -l val (__fzf_abbr_value "$def")
        test -n "$val"; or continue

        test "$line" = "$val"
        and return 0

        set -l vlen (string length -- "$val")
        set -l prefix (string sub -l (math $vlen + 1) -- "$line")
        test "$prefix" = "$val "
        and return 0
    end
    return 1
end

# 同步展开命令行开头的缩写喵~
# fzf 补全是直接改写缓冲区的，不会触发 fish 的 abbr 展开；
# commandline -f expand-abbr 只是把函数排进队列，不会立刻生效，所以这里手动改。
function __fzf_expand_abbr_head
    set -l line (commandline -pc | string collect)
    set -q line[1]; or return
    set -l line $line[1]

    set -l whole (commandline -b | string collect)
    set -q whole[1]; or return
    # 光标不在行尾时不乱动整行喵~
    test "$line" = "$whole[1]"; or return

    __fzf_line_already_expanded "$line"
    and return

    set -l head (string split -m 1 ' ' -- "$line")[1]
    test -n "$head"; or return

    for def in (abbr --show)
        test (__fzf_abbr_name "$def") = "$head"; or continue

        set -l value (__fzf_abbr_value "$def")
        test -n "$value"; or return

        set -l rest (string sub -s (math (string length -- "$head") + 2) -- "$line")
        if test -n "$rest"
            commandline -r -- "$value $rest"
        else
            commandline -r -- "$value "
        end
        return
    end
end

function fzf_tab_complete --description 'Tab 补全：空行走原生，其余弹 fzf 模糊搜索'
    # 原生补全分页模式：交给 fish 自己的搜索/翻页逻辑喵~
    if commandline --paging-mode
        commandline -f complete-and-search
        return
    end

    set -l line (commandline -pc | string collect)
    if not set -q line[1]; or test -z "$line[1]"
        commandline -f complete
        return
    end

    # ✦ 先把命令位置的缩写展开喵~
    __fzf_expand_abbr_head

    # fzf 的补全函数没准备好就退回原生，别让 TAB 变成死键
    if functions -q fzf_complete
        fzf_complete
        # ✦ 补全结果可能插入了缩写名（比如 gw -> gwr），再展开一次喵~
        __fzf_expand_abbr_head
    else
        commandline -f complete
    end
end
