return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
    opts = {
      flavour = "mocha",
      transparent_background = false,
      term_colors = true,
      -- 关闭自动扫描插件（每次启动都要遍历 rtp，慢 ~45ms），下面手动列集成
      auto_integrations = false,
      -- 全局紫色主色调：把偏蓝/青的调色板换成 mauve / lavender 系
      color_overrides = {
        mocha = {
          blue = "#cba6f7",
          sky = "#b4befe",
          sapphire = "#b4befe",
          teal = "#d8b4fe",
        },
      },
      integrations = {
        mini = {
          enabled = true,
          indentscope_color = "sky",
        },
        noice = true,
        treesitter = true,
        notify = true,
        gitsigns = true,
        flash = true,
        blink_cmp = true,
        mason = true,
        snacks = true,
      },
      highlight_overrides = {
        mocha = function(mocha)
          return {
            CursorLineNr = { fg = mocha.yellow },
            FlashCurrent = { bg = mocha.peach, fg = mocha.base },
            FlashMatch = { bg = mocha.red, fg = mocha.base },
            FlashLabel = { bg = mocha.teal, fg = mocha.base },
            -- 浮窗背景用 mantle 更柔和
            NormalFloat = { bg = mocha.mantle },
            FloatBorder = { bg = mocha.mantle },
            FloatTitle = { bg = mocha.mantle },
            RenderMarkdownCode = { bg = mocha.mantle },
            Pmenu = { bg = mocha.surface0 },
            Comment = { bg = nil, style = {} },
            Conditional = { style = { "underline" } },
            Keyword = { style = { "bold" } },
            Repeat = { style = { "bold" } },

            WinBar = { fg = mocha.blue, bg = mocha.surface0 },
            WinBarNC = { fg = mocha.overlay0, bg = mocha.surface0 },

            CursorLine = { bg = mocha.surface0 },
            StatusLine = { bg = nil, fg = mocha.text }, -- 状态栏透明

            -- dashboard 紫色主色调
            SnacksDashboardHeader = { fg = mocha.mauve },
            SnacksDashboardIcon = { fg = mocha.lavender, style = { "bold" } },
            SnacksDashboardKey = { fg = mocha.pink },
            SnacksDashboardDesc = { fg = mocha.mauve },
            SnacksDashboardFooter = { fg = mocha.lavender, style = { "italic" } },
            SnacksDashboardSpecial = { fg = mocha.pink },
            SnacksDashboardTitle = { fg = mocha.mauve },
            SnacksDashboardFile = { fg = mocha.lavender },
            SnacksDashboardDir = { fg = mocha.overlay1 },

            DiagnosticUnderlineError = { style = { "undercurl", "bold" }, sp = mocha.red },
            DiagnosticUnderlineWarn = { style = { "undercurl" }, sp = mocha.yellow },
            DiagnosticUnderlineInfo = { style = { "undercurl" }, sp = mocha.blue },
            DiagnosticUnderlineHint = { style = { "undercurl" }, sp = mocha.teal },
          }
        end,
      },
    },
  },
  {
    -- 统一由 LazyVim 加载主题，避免 init.lua 里重复设置
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "catppuccin-mocha",
    },
  },
}
