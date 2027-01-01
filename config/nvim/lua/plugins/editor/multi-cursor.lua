return {
  {
    "mg979/vim-visual-multi",
    branch = "master",
    -- 启动时加载要 ~33ms，延后到 VeryLazy（不影响 VM_maps 的 init）
    lazy = true,
    event = "VeryLazy",
    init = function()
      -- 手动修复快捷键冲突 (将 <C-n> 的功能映射到 <C-d>)
      vim.g.VM_maps = {
        ["Find Under"] = "<C-d>", -- 原来是 <C-n>
        ["Find Subword Under"] = "<C-d>", -- 原来是 <C-n>
      }
    end,
  },
}
