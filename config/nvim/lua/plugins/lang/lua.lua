-- 本机不通过 Mason 安装/格式化 Lua 相关工具
return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        lua_ls = { mason = false },
      },
    },
  },
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        lua = {},
      },
    },
  },
}
