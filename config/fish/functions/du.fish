# du · dust 优先，参数不兼容时退回系统 du 喵~
function du --description 'dust 优先，参数不兼容就退回系统 du'
    if type -q dust
        # dust 不认 du 的 -s / -h 等，遇到就交给系统 du 喵~
        for a in $argv
            if string match -qr -- '^-[a-zA-Z]*[sh]' $a
                command du $argv
                return $status
            end
        end
        dust $argv
    else
        command du $argv
    end
end
