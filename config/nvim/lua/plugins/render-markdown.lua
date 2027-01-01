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

      -- 标题：色条 + 边框
      heading = {
        width = "block",
        left_pad = 1,
        right_pad = 1,
        border = true,
        border_virtual = true,
      },

      -- 代码块：圆角细边框
      code = {
        width = "block",
        border = "thin",
        left_pad = 1,
        right_pad = 1,
        inline_pad = 1,
      },

      -- 引用块
      quote = {
        icon = "▌",
        repeat_linebreak = true,
      },

      -- 表格：圆角
      pipe_table = {
        preset = "round",
      },

      -- 链接 / 图片 / 脚注图标
      link = {
        hyperlink = "󰌵 ",
        image = "󰋩 ",
        footnote = {
          enabled = true,
          icon = "󰅂 ",
        },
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
