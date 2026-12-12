# ============================================
# 缩写 (Abbreviations)
# ============================================

# ---- Git ----
abbr --add g git
abbr --add gst "git status"
abbr --add ga "git add"
abbr --add gc "git commit"
abbr --add gd "git diff"
abbr --add gp "git push"
abbr --add gl "git pull"

# ---- GitHub Actions ----
abbr --add gha "gh workflow"
abbr --add gal "gh run list"
abbr --add gaw "gh run watch"
abbr --add gav "gh run view"
abbr --add gaf "gh run view --log-failed"
abbr --add gar2 "gh run rerun"
abbr --add gad "gh run download"
abbr --add gar "gh workflow run"

# ---- pacman (btw = sudo pacman) ----
abbr --add btw "sudo pacman"
abbr --add btwi "btw -S"
abbr --add btwy "btw -Sy"
abbr --add btwyy "btw -Syy"
abbr --add btwu "btw -Syu"

# ---- 目录导航 ----
abbr -a th 'cd ~'

# ---- 文件列表 ----
abbr -a ls 'eza --icons --color=always --group-directories-first'
abbr -a ll 'eza --icons --color=always -la --git'
abbr -a la 'eza --icons --color=always -a'
abbr -a lt 'eza --icons --color=always --tree --level=2'

# ---- 文件操作 ----
abbr -a mk 'mkdir -p'
abbr -a cp 'cp -iv'
abbr -a mv 'mv -iv'
abbr -a rm 'rm -i'
abbr -a ln 'ln -s'
abbr -a tch 'touch'
abbr -a cat 'bat --paging=never'

# ---- 压缩解压 ----
abbr -a untar 'tar -xvf'
abbr -a untgz 'tar -xzvf'
abbr -a unbz2 'tar -xjvf'
abbr -a zipf 'zip -r'
abbr -a unzipf 'unzip'
abbr -a 7zz '7z'
abbr -a un7z '7z x'

# ---- 开发工具 ----
abbr -a py 'python3'
abbr -a v 'nvim'
abbr -a grep 'rg'
abbr -a find 'fd'
abbr -a rust 'cargo'

# ---- 下载 ----
abbr -a wget 'wget --show-progress'

# ---- 系统维护 ----
abbr -a du 'dust'
abbr -a cl 'clear'
abbr -a blue 'brew'
abbr -a gdu 'gdu-go'

# ---- 杂项工具 ----
abbr -a f fresh
abbr -a ffc fastfetch
abbr -a h herdr
abbr -a l lazygit
abbr -a j just
abbr -a tbh toolbox-hub
abbr -a fs 'fish'
abbr -a e 'exit'
abbr -a met 'metrocity'
abbr -a n 'neko'