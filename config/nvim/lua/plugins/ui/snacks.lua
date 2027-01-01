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
    dashboard = {
      width = 64,
      padding = { 0, 1 },
      preset = {
        header = [[
███████╗██╗  ████████╗██╗   ██╗██╗███╗   ███╗
██╔════╝██║  ╚══██╔══╝██║   ██║██║████╗ ████║
█████╗  ██║     ██║   ██║   ██║██║██╔████╔██║
██╔══╝  ██║     ██║   ╚██╗ ██╔╝██║██║╚██╔╝██║
██║     ███████╗██║    ╚████╔╝ ██║██║ ╚═╝ ██║
╚═╝     ╚══════╝╚═╝     ╚═══╝  ╚═╝╚═╝     ╚═╝]],
        -- stylua: ignore
        keys = {
          { icon = "󰉋 ", key = "f", desc = "查找文件", action = ":lua Snacks.dashboard.pick('files')" },
          { icon = "󰱼 ", key = "g", desc = "全文搜索", action = ":lua Snacks.dashboard.pick('live_grep')" },
          { icon = "󰋚 ", key = "r", desc = "最近文件", action = ":lua Snacks.dashboard.pick('oldfiles')" },
          { icon = "󰈔 ", key = "n", desc = "新建文件", action = ":ene | startinsert" },
          { icon = "󰒓 ", key = "c", desc = "配置目录", action = ":lua Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})" },
          { icon = "󰁯 ", key = "s", desc = "恢复会话", section = "session" },
          { icon = "󰏖 ", key = "l", desc = "插件管理", action = ":Lazy", enabled = package.loaded.lazy ~= nil },
          { icon = "󰈆 ", key = "q", desc = "退出", action = ":qa" },
        },
      },
      sections = {
        { section = "header" },
        function()
          return {
            align = "center",
            padding = 1,
            text = {
              { "～ 欢迎FLT18355喵 ～", hl = "title" },
              { string.rep("─", 46), hl = "SnacksDashboardRule" },
            },
          }
        end,
        { section = "keys", gap = 1, padding = 1 },
        function()
          local stats = require("lazy.stats").stats()
          local ms = math.floor(stats.startuptime * 100 + 0.5) / 100
          return {
            align = "center",
            padding = 1,
            text = {
              { "󰚩 已加载 ", hl = "footer" },
              { stats.loaded .. "/" .. stats.count, hl = "special" },
              { " 个插件，用时 ", hl = "footer" },
              { ms .. "ms", hl = "special" },
            },
          }
        end,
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
