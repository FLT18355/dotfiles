# cat · bat 优先，没装就退回系统 cat 喵~
function cat --description 'bat 优先，没有就退回系统 cat'
    if type -q bat
        bat --paging=never $argv
    else
        command cat $argv
    end
end
