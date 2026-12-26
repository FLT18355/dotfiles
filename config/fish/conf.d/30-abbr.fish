# ============================================
# 缩写 (Abbreviations) · 输入时展开，看得见
# ============================================
# 只放"展开后还要接东西"和"必须看清再执行"的命令喵~
# 短映射请去 31-alias.fish，覆盖系统命令的见 functions/

# ---- GitHub Actions ----
abbr --add gha 'gh workflow'
abbr --add gal 'gh run list'
abbr --add gaw 'gh run watch'
abbr --add gav 'gh run view'
abbr --add gaf 'gh run view --log-failed'
abbr --add gad 'gh run download'
abbr --add gwr 'gh workflow run'
abbr --add grr 'gh run rerun'

# ---- 系统 ----
abbr --add pcm 'sudo pacman'
abbr --add mk 'mkdir -p'

# ---- 任务运行 ----
abbr --add mr 'mise run'

# ---- 安全网 (要看见 -i 才安心) ----
abbr --add cp 'cp -iv'
abbr --add mv 'mv -iv'
abbr --add rm 'rm -i'
abbr --add ln 'ln -s'
abbr --add rmrf 'rm -rf'

# ---- 压缩解压 ----
abbr --add untar 'tar -xvf'
abbr --add untgz 'tar -xzvf'
abbr --add unbz2 'tar -xjvf'
abbr --add zipf 'zip -r'
abbr --add un7z '7z x'

# ---- 导航 ----
abbr --add th 'cd ~'

# ---- 需要接参数的 ----
abbr --add lt 'eza --tree --level=2'
abbr --add wget 'wget --show-progress'

# ---- 其他工具 ----
abbr --add mse 'magpie serve'
