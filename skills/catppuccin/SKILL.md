---
name: catppuccin
description: Catppuccin 配色——给界面/终端/配置上色时用。用户提到 Catppuccin、色号、配色方案、主题配色，或要新建/修改任何带颜色的界面、TUI、终端主题、CSS、配置文件时使用。
---

# Catppuccin

给东西上色时按这套来。四个 flavor 的完整色号各在一个文件里，本文件不写 hex。

## 色号在哪

- `mocha.md` — 暗色，默认首选
- `macchiato.md` — 暗色，比 Mocha 浅一点
- `frappe.md` — 暗色，更浅
- `latte.md` — 亮色

已经记得色号就直接用；不确定或要精确值时，读对应 flavor 文件再抄，别猜 hex。

## 规则

1. **不要只用蓝色当界面色。** Blue 只是 14 个 accent 里的一个。界面强调色优先 Mauve（用户偏好紫色系），需要第二个就用 Pink / Peach / Green / Teal，按语义分配。
2. **不做彩虹式装饰。** 禁止彩虹色渐变、多条不同色的线条、逐行换色的按钮这类多彩堆叠。装饰元素（分隔线、边框、滚动条、按钮）用**单色**——Surface / Overlay 级别，或一个有语义的 accent 作为整体强调色。
3. **语义化用色**：Red=错误，Green=成功，Yellow=警告，Blue=信息/链接，Mauve=主强调/选中，Pink=次要强调，Peach=提示。
4. **层级靠背景深浅**，不靠颜色：Crust < Mantle < Base < Surface0 < Surface1 < Surface2。
5. **文字用 Text / Subtext1 / Subtext0**，正文别用 accent 当字色；accent 只做强调。
6. **强调色克制**：一个界面 1–2 个主 accent 足够，状态色只在对应状态出现。
7. **选 flavor**：跟随已有配置；没有就暗色用 Mocha、亮色用 Latte。同一个项目只用一套 flavor，不混用。
8. **hex 只从调色板取**，不自创近似值，不用渐变当主色（Catppuccin 本身是扁平配色）。

## 检查清单

上色完成后扫一遍：有没有只用蓝色？有没有彩虹色/渐变式的多彩线条或按钮？层级是不是靠 Surface 而不是颜色？强调色超过两种了吗？
