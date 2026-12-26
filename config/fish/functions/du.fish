# du · dust 优先，没装就退回系统 du 喵~
function du --description 'dust 优先，没有就退回系统 du'
    if type -q dust
        dust $argv
    else
        command du $argv
    end
end
