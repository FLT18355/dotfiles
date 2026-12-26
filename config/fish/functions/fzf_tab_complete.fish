# Tab 补全：空行走原生，其余弹 fzf 模糊搜索喵~
#
# 放在 functions/ 下是为了让 fish 按需自动加载，
# 这样不管 fish_user_key_bindings 和 conf.d 谁先跑都没问题喵。
function fzf_tab_complete --description 'Tab 补全：空行走原生，其余弹 fzf 模糊搜索'
    # 空命令行：交回原生，列出当前目录内容
    if test -z (commandline -pc)
        commandline -f complete
        return
    end

    # fzf 的补全函数没准备好就退回原生，别让 TAB 变成死键
    if functions -q fzf_complete
        fzf_complete
    else
        commandline -f complete
    end
end
