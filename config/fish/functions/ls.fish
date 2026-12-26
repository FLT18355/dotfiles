# ls · eza 优先，没装就退回系统 ls 喵~
function ls --description 'eza 优先，没有就退回系统 ls'
    if type -q eza
        eza --icons --color=always $argv
    else
        command ls $argv
    end
end
