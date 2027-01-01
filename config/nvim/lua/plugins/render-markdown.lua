return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    dependencies = {
      "nvim-treesitter/nvim-treesitter",
      "nvim-tree/nvim-web-devicons",
    },
    ft = { "markdown" },
    opts = {
      enabled = true,
      render_modes = { "n", "c", "t" },
      max_file_size = 5.0,
      debounce = 100,

      -- 标题：彩虹图标 + 半透明底色条
      heading = {
        enabled = true,
        icons = { "󰲡 ", "󰲣 ", "󰲥 ", "󰲧 ", "󰲩 ", "󰲫 " },
        signs = { "󰫎 " },
        width = "block",
        left_pad = 1,
        right_pad = 1,
        border = true,
        border_virtual = true,
        background = {
          "RenderMarkdownH1Bg",
          "RenderMarkdownH2Bg",
          "RenderMarkdownH3Bg",
          "RenderMarkdownH4Bg",
          "RenderMarkdownH5Bg",
          "RenderMarkdownH6Bg",
        },
      },

      -- 代码块：圆角边框 + 语言图标
      code = {
        enabled = true,
        sign = true,
        width = "block",
        border = "thin",
        left_pad = 1,
        right_pad = 1,
        language_icon = true,
        language_name = true,
        highlight = "RenderMarkdownCode",
        highlight_border = "RenderMarkdownCodeBorder",
        highlight_language = "RenderMarkdownCodeLanguage",
        inline_pad = 1,
      },

      -- 列表符号
      bullet = {
        enabled = true,
        icons = { "●", "○", "◆", "◇" },
        left_pad = 0,
        right_pad = 1,
        scope_highlight = {
          "RenderMarkdownBullet1",
          "RenderMarkdownBullet2",
          "RenderMarkdownBullet3",
          "RenderMarkdownBullet4",
        },
      },

      -- 复选框
      checkbox = {
        enabled = true,
        unchecked = { icon = "󰄱 " },
        checked = { icon = "󰱒 " },
        todo = { icon = "󰥔 " },
      },

      -- 引用块
      quote = {
        enabled = true,
        icon = "▌",
        highlight = "RenderMarkdownQuote",
        repeat_linebreak = true,
      },

      -- 表格：圆角
      table = {
        enabled = true,
        style = "round",
      },

      -- 链接 / 图片 / 脚注
      link = {
        enabled = true,
        icon = "󰌵 ",
        highlight = "RenderMarkdownLink",
      },
      image = {
        enabled = true,
        icon = "󰋩 ",
        highlight = "RenderMarkdownImage",
      },
      footnote = {
        enabled = true,
        before = "󰅂 ",
        after = "󰅀 ",
        highlight = "RenderMarkdownFootnote",
      },

      -- 数学公式不渲染，省点解析开销
      latex = { enabled = false },

      -- 光标行显示原始 markdown
      anti_conceal = {
        enabled = true,
        mode = "n",
      },
    },
    keys = {
      {
        "<leader>mr",
        "<cmd>RenderMarkdown toggle<cr>",
        desc = "切换 Markdown 渲染",
      },
    },
  },
}
