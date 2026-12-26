# y · yazi 小帮手喵~
# 打开 yazi，退出后自动 cd 到刚才浏览的目录。
# 用 --cwd-file 记录最后所在目录，退出时读回来。

function y --description '打开 yazi，退出后 cd 到浏览目录'
    # 每个 shell 一份临时文件，多个终端同时开 yazi 也不会打架喵~
    set -l marker (mktemp -t yazi-cwd.XXXXXX)

    command yazi --cwd-file $marker $argv
    set -l status_code $status

    set -l target (string trim < $marker 2>/dev/null | string collect)
    rm -f $marker

    # 只有目录还好好活着才 cd，避免跳进不存在的路径喵~
    if test -n "$target"; and test -d "$target"
        cd $target
    end

    return $status_code
end
