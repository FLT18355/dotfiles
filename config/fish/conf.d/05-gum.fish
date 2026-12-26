# ============================================
# gum · Catppuccin Mocha 配色（紫色主导）
# ============================================
# gum 会读这些环境变量来决定交互组件的配色喵~
# 主色 Mauve #cba6f7，辅色 Pink / Teal / Text，暗色 Overlay0。

# --- 输入提示符（Mauve：主要视觉焦点）---
set -gx GUM_INPUT_PROMPT "❯ "
set -gx GUM_INPUT_PROMPT_FOREGROUND "#cba6f7"
set -gx GUM_INPUT_PLACEHOLDER_FOREGROUND "#6c7086" # Overlay0（次要）

# --- 选择菜单（Mauve：核心交互）---
set -gx GUM_CHOOSE_CURSOR "❯ "
set -gx GUM_CHOOSE_CURSOR_FOREGROUND "#cba6f7"
set -gx GUM_CHOOSE_HEADER_FOREGROUND "#f5c2e7"    # Pink（标题辅助色）
set -gx GUM_CHOOSE_SELECTED_BACKGROUND "#585b70"  # Surface2（选中背景，比原版稍亮）
set -gx GUM_CHOOSE_SELECTED_FOREGROUND "#1e1e2e"  # Base（选中文字，确保对比度）

# --- 多行输入（Teal：辅助色）---
set -gx GUM_WRITE_HEADER_FOREGROUND "#94e2d5"
set -gx GUM_WRITE_PLACEHOLDER_FOREGROUND "#6c7086" # Overlay0

# --- 确认对话框（Text：基础色）---
set -gx GUM_CONFIRM_PROMPT_FOREGROUND "#cdd6f4"
set -gx GUM_CONFIRM_SELECTED_BACKGROUND "#585b70"  # Surface2
set -gx GUM_CONFIRM_SELECTED_FOREGROUND "#1e1e2e"  # Base
