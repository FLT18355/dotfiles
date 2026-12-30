# ============================================
# fzf · Catppuccin Mocha 配色 + 统一的交互外观
# ============================================
# 所有 fzf 弹窗（Ctrl+T / Alt+C / Tab 补全）都吃这套基础选项喵~
# 颜色用新版命名（current-bg 等），预览窗也一并上色。
# ⚠ fzf 的预览命令用 $SHELL -c 执行，这里是 fish，所以预览得写 fish 语法喵~

set -gx FZF_DEFAULT_OPTS "\
--height=60% --layout=reverse --border=rounded --info=inline-right \
--header='fzf · 搜索' --separator='─' \
--pointer='▶' --marker='✓ ' --prompt='❯ ' --scrollbar='▐' \
--bind='ctrl-/:toggle-preview' \
--walker-skip=.git,node_modules,target,dist,build,__pycache__,.venv,.cache \
--color=bg:#1e1e2e,bg+:#313244,fg:#cdd6f4,fg+:#f5e0dc \
--color=hl:#f38ba8,hl+:#f5c2e7,selected-bg:#45475a,selected-fg:#f5e0dc,selected-hl:#f5c2e7 \
--color=preview-bg:#181825,preview-border:#6c7086,list-border:#6c7086,input-border:#cba6f7 \
--color=separator:#45475a,scrollbar:#585b70,gutter:#1e1e2e,alt-bg:#1e1e2e,ghost:#6c7086 \
--color=info:#cba6f7,label:#cba6f7,header:#f5c2e7,border:#6c7086 \
--color=prompt:#cba6f7,query:#94e2d5,pointer:#f5c2e7,marker:#cba6f7,spinner:#f5c2e7,disabled:#6c7086"

# Ctrl+T · 文件选择：目录用 eza 树预览，文件用 bat 预览
set -gx FZF_CTRL_T_OPTS "\
--preview 'if test -d {}; eza --tree --level=2 --color=always --icons=always {}; else; bat --color=always --style=numbers --wrap=character --terminal-width \$FZF_PREVIEW_COLUMNS {}; end' \
--preview-window=right:60%:wrap"

# Alt+C · 目录跳转：同样给个树预览，选之前先看看里面长啥样
set -gx FZF_ALT_C_OPTS "--preview 'eza --tree --level=2 --color=always --icons=always {}' --preview-window=right:60%:wrap"
