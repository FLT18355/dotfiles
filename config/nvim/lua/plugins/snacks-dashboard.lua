return {
  {
    "folke/snacks.nvim",
    opts = {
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
 ╚═╝     ╚══════╝╚═╝     ╚═══╝  ╚═╝╚═╝     ╚═╝
          ～ 欢迎FLT18355喵 ～              ]],
          -- stylua: ignore
          keys = {
            { icon = "󰉋 ", key = "f", desc = "查找文件", action = ":lua Snacks.dashboard.pick('files')" },
            { icon = "󰱼 ", key = "g", desc = "全文搜索", action = ":lua Snacks.dashboard.pick('live_grep')" },
            { icon = "󰋚 ", key = "r", desc = "最近文件", action = ":lua Snacks.dashboard.pick('oldfiles')" },
            { icon = "󰈔 ", key = "n", desc = "新建文件", action = ":ene | startinsert" },
            { icon = "󰏖 ", key = "l", desc = "插件管理", action = ":Lazy", enabled = package.loaded.lazy ~= nil },
            { icon = "󰈆 ", key = "q", desc = "退出", action = ":qa" },
          },
        },
        sections = {
          { section = "header" },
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
  },
}
