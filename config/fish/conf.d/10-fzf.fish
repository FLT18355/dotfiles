set -gx FZF_DEFAULT_OPTS "\
--color=bg+:#313244,bg:#1E1E2E,spinner:#F5C2E7,hl:#A6E3A1 \
--color=fg:#CDD6F4,header:#CBA6F7,info:#CBA6F7,pointer:#F5C2E7 \
--color=marker:#F5C2E7,fg+:#CDD6F4,prompt:#CBA6F7,hl+:#FAB387 \
--color=selected-bg:#45475A \
--color=border:#6C7086,label:#CBA6F7"

set -gx FZF_CTRL_T_OPTS "--preview 'bat --color=always --style=numbers --wrap=character --terminal-width \$FZF_PREVIEW_COLUMNS {}' --preview-window=right:60%:wrap"
