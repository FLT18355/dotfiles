return {
  {
    -- 不用 ruff：只保留 ty 做类型检查/LSP，减少启动和诊断开销
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        ruff = { enabled = false },
        ruff_lsp = { enabled = false },
      },
    },
  },
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        python = {},
      },
    },
  },
}
