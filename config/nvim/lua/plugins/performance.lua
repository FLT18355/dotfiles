-- 打开文件时先保证不卡：把加载较慢的 LazyFile 插件推迟到 VeryLazy
return {
  {
    "lewis6991/gitsigns.nvim",
    event = function()
      return "VeryLazy"
    end,
  },
  {
    "folke/todo-comments.nvim",
    event = function()
      return "VeryLazy"
    end,
  },
  {
    "windwp/nvim-ts-autotag",
    event = function()
      return "VeryLazy"
    end,
  },
  {
    "mfussenegger/nvim-lint",
    event = function()
      return "VeryLazy"
    end,
  },
  {
    "folke/persistence.nvim",
    event = function()
      return "VeryLazy"
    end,
  },
  {
    -- 没缓存 venv 时不需要在打开 py 文件时自动加载，按需用 :VenvSelect / <leader>cv
    "linux-cultist/venv-selector.nvim",
    ft = function()
      return {}
    end,
  },
}
