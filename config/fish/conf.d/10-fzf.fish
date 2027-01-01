# ============================================
# fzf · Catppuccin Mocha 紫色系配色 + 统一的交互外观
# ============================================
# 所有 fzf 弹窗（Ctrl+T / Alt+C / Tab 补全）都吃这套基础选项喵~
# 颜色用新版命名（current-bg 等），预览窗也一并上色。
# ⚠ fzf 的预览命令用 $SHELL -c 执行，这里是 fish，所以预览得写 fish 语法喵~

set -gx FZF_DEFAULT_OPTS "\
--color=bg+:#313244,bg:#1E1E2E,spinner:#F5C2E7,hl:#CBA6F7 \
--color=fg:#CDD6F4,header:#CBA6F7,info:#B4BEFE,pointer:#F5C2E7 \
--color=marker:#B4BEFE,fg+:#CDD6F4,prompt:#CBA6F7,hl+:#F5C2E7 \
--color=selected-bg:#45475A \
--color=border:#6C5B8F,label:#CDD6F4"


# Ctrl+T · 文件选择：目录用 eza 树预览，文件用 bat 预览
set -gx FZF_CTRL_T_OPTS "\
--preview 'if test -d {}; eza --tree --level=2 --color=always --icons=always {}; else; bat --color=always --style=numbers --wrap=character --terminal-width \$FZF_PREVIEW_COLUMNS {}; end' \
--preview-window=right:60%:wrap"

# Alt+C · 目录跳转：同样给个树预览，选之前先看看里面长啥样
set -gx FZF_ALT_C_OPTS "--preview 'eza --tree --level=2 --color=always --icons=always {}' --preview-window=right:60%:wrap"
