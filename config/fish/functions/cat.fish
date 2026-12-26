# cat · bat 优先，参数不兼容就退回系统 cat 喵~
function cat --description 'bat 优先，参数不兼容就退回系统 cat'
    if type -q bat
        for a in $argv
            if string match -qr -- '^-[a-zA-Z]*[AevtsE]' $a
                command cat $argv
                return $status
            end
        end
        bat --paging=never $argv
    else
        command cat $argv
    end
end
