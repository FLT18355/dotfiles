# ============================================
# XDG 运行时目录
# ============================================

if not set -q XDG_RUNTIME_DIR
    set -l uid (id -u)
    set -l dir /tmp/runtime-$uid

    # /tmp 是公共目录，别人可能抢先建了同名目录喵~
    # 所以建完一定要确认属主是自己，不是就换个带随机后缀的
    if not test -d $dir
        mkdir -p $dir
    end

    if test (stat -c %u $dir 2>/dev/null) = "$uid"
        chmod 700 $dir
        set -gx XDG_RUNTIME_DIR $dir
    else
        set -l safe /tmp/runtime-$uid-(random)
        mkdir -p $safe
        chmod 700 $safe
        set -gx XDG_RUNTIME_DIR $safe
    end
end
