#!/bin/bash
# 软糖包计数喵~（pacman 为主，brew 已移除，不再白等 timeout）
set -uo pipefail

# 定义 Catppuccin 颜色
C_ARCH="\e[38;2;137;180;250m"   # Arch 蓝
C_NUM="\e[1;38;2;205;214;244m"  # 加粗亮白 (数字)
C_LABEL="\e[38;2;166;173;200m"  # Subtext0：清晰的浅灰蓝
C_RESET="\e[0m"

if command -v pacman &> /dev/null; then
    PACMAN_COUNT=$(pacman -Q 2>/dev/null | wc -l)
    printf "%b\n" "${C_ARCH}󰣇 ${C_NUM}${PACMAN_COUNT} ${C_LABEL}pacman${C_RESET}"
else
    printf "无\n"
fi
