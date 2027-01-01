return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    dependencies = {
      "nvim-treesitter/nvim-treesitter",
      "nvim-tree/nvim-web-devicons",
    },
    ft = { "markdown" },
    opts = {
      -- 大文件跳过渲染，加快打开速度
      max_file_size = 5.0,

      -- 标题：圆角色块 + 图标（不额外占边框行）
      heading = {
        width = "block",
        left_pad = 1,
        right_pad = 1,
        sign = false,
        border = false,
      },

      -- 代码块：细线边框 + 语言图标
      code = {
        width = "block",
        border = "thin",
        language_border = "─",
        left_pad = 1,
        right_pad = 1,
        inline_pad = 1,
        sign = false,
      },

      -- 列表：留点呼吸空间
      bullet = {
        icons = { "●", "○", "◆", "◇" },
        left_pad = 1,
        right_pad = 1,
      },

      -- 引用块
      quote = {
        icon = "▌",
        repeat_linebreak = true,
      },

      -- 表格：圆角边框
      pipe_table = {
        preset = "round",
        cell = "padded",
        padding = 1,
      },

      -- 分隔线
      dash = {
        icon = "─",
        width = "full",
      },

      -- 链接 / 图片 / 脚注 / 邮箱图标
      link = {
        hyperlink = "󰌵 ",
        image = "󰋩 ",
        email = "󰀓 ",
        footnote = {
          enabled = true,
          icon = "󰅂 ",
        },
      },

      -- 提示块中文化
      callout = {
        note = { raw = "[!NOTE]", rendered = "󰋽 注意", highlight = "RenderMarkdownInfo", category = "github" },
        tip = { raw = "[!TIP]", rendered = "󰌶 提示", highlight = "RenderMarkdownSuccess", category = "github" },
        important = {
          raw = "[!IMPORTANT]",
          rendered = "󰅾 重要",
          highlight = "RenderMarkdownHint",
          category = "github",
        },
        warning = {
          raw = "[!WARNING]",
          rendered = "󰀪 警告",
          highlight = "RenderMarkdownWarn",
          category = "github",
        },
        caution = {
          raw = "[!CAUTION]",
          rendered = "󰳦 危险",
          highlight = "RenderMarkdownError",
          category = "github",
        },
      },

      -- 自动换行时引用块图标不遮挡文字
      win_options = {
        breakindentopt = { default = vim.o.breakindentopt, rendered = "" },
        showbreak = { default = vim.o.showbreak, rendered = "  " },
      },

      -- 数学公式不渲染，省解析开销
      latex = { enabled = false },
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
