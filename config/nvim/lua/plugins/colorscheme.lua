return {
  -- 已用 catppuccin，禁用 LazyVim 默认的 tokyonight 省点启动时间
  { "folke/tokyonight.nvim", enabled = false },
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
            -- markdown 渲染配色：统一紫色系
            RenderMarkdownCode = { bg = mocha.mantle },
            RenderMarkdownCodeInline = { bg = mocha.surface0, fg = mocha.pink },
            RenderMarkdownCodeBorder = { fg = mocha.surface2 },
            RenderMarkdownCodeInfo = { fg = mocha.mauve },
            RenderMarkdownH1 = { fg = mocha.pink, style = { "bold" } },
            RenderMarkdownH2 = { fg = mocha.mauve, style = { "bold" } },
            RenderMarkdownH3 = { fg = mocha.lavender },
            RenderMarkdownH4 = { fg = mocha.blue },
            RenderMarkdownH5 = { fg = mocha.sky },
            RenderMarkdownH6 = { fg = mocha.teal },
            RenderMarkdownH1Bg = { bg = "#3b2f57" },
            RenderMarkdownH2Bg = { bg = "#352f52" },
            RenderMarkdownH3Bg = { bg = "#302f4d" },
            RenderMarkdownH4Bg = { bg = "#2b2e48" },
            RenderMarkdownH5Bg = { bg = "#282d45" },
            RenderMarkdownH6Bg = { bg = "#262c42" },
            RenderMarkdownBullet = { fg = mocha.mauve },
            RenderMarkdownQuote = { fg = mocha.mauve },
            RenderMarkdownDash = { fg = mocha.surface2 },
            RenderMarkdownLink = { fg = mocha.lavender },
            RenderMarkdownLinkTitle = { fg = mocha.overlay2 },
            RenderMarkdownTableHead = { fg = mocha.pink, style = { "bold" } },
            RenderMarkdownTableRow = { fg = mocha.text },
            RenderMarkdownUnchecked = { fg = mocha.overlay2 },
            RenderMarkdownChecked = { fg = mocha.green },
            RenderMarkdownTodo = { fg = mocha.yellow },
            Pmenu = { bg = mocha.surface0 },

            -- blink.cmp 补全框：圆角 + 紫色主调
            BlinkCmpMenu = { bg = mocha.mantle },
            BlinkCmpMenuBorder = { fg = mocha.mauve, bg = mocha.mantle },
            BlinkCmpMenuSelection = { bg = "#3b2f57", style = { "bold" } },
            BlinkCmpLabel = { fg = mocha.subtext1 },
            BlinkCmpLabelMatch = { fg = mocha.pink, style = { "bold" } },
            BlinkCmpLabelDetail = { fg = mocha.overlay1 },
            BlinkCmpLabelDescription = { fg = mocha.overlay1 },
            BlinkCmpLabelDeprecated = { fg = mocha.overlay0, style = { "strikethrough" } },
            BlinkCmpKind = { fg = mocha.mauve },
            BlinkCmpSource = { fg = mocha.overlay0, style = { "italic" } },
            BlinkCmpDoc = { bg = mocha.mantle },
            BlinkCmpDocBorder = { fg = mocha.mauve, bg = mocha.mantle },
            BlinkCmpSignatureHelpBorder = { fg = mocha.mauve, bg = mocha.mantle },
            BlinkCmpScrollBarGutter = { bg = mocha.surface1 },
            BlinkCmpScrollBarThumb = { bg = mocha.mauve },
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
            SnacksDashboardRule = { fg = "#6c5b8f" },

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
