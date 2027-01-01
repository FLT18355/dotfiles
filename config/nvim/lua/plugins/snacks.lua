return {
  "folke/snacks.nvim",
  opts = {
    winbar = { enabled = true, style = "rounded" },
    zen = {
      enabled = true,
      win = {
        width = vim.o.columns,
        height = vim.o.lines,
        backdrop = {
          transparent = false,
          blend = 0,
        },
      },
      toggles = {
        number = true,
        relativenumber = true,
        signcolumn = true,
        tabline = true,
        statusline = true,
        foldcolumn = true,
        laststatus = true,
      },
    },
    statuscolumn = {
      enabled = true,
      right = { "fold", "git" },
      left = { "mark", "sign" },
    },
    explorer = {
      enabled = true,
      replace_netrw = true,
    },
    picker = {
      sources = {
        explorer = {
          hidden = true,
        },
        files = {
          hidden = true,
        },
      },
    },
  },
  keys = {
    {
      "<leader>fe",
      function()
        Snacks.explorer()
      end,
      desc = "文件管理器（项目根目录）",
    },
    {
      "<leader>fE",
      function()
        Snacks.explorer({ cwd = vim.uv.cwd() })
      end,
      desc = "文件管理器（当前目录）",
    },
  },
}
