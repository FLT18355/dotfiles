-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

local map = vim.keymap.set

-- 粘贴模式开关
map("n", "<F9>", function()
  vim.o.paste = not vim.o.paste
  vim.notify("粘贴模式" .. (vim.o.paste and "开启" or "关闭"), vim.log.levels.INFO)
end, { desc = "切换粘贴模式" })

-- 格式化当前文件（conform，失败时退回 LSP）
map({ "n", "v" }, "<F2>", function()
  require("conform").format({ async = true, lsp_format = "fallback" })
end, { desc = "格式化文件" })

-- 切换终端
map("n", "<leader>tt", function()
  Snacks.terminal()
end, { desc = "切换终端" })

-- 缓冲区切换
map("n", "<Tab>", "<cmd>bnext<cr>", { desc = "下一个缓冲区" })
map("n", "<S-Tab>", "<cmd>bprevious<cr>", { desc = "上一个缓冲区" })

-- 窗口切换（适配手机键盘）
map("n", "<C-h>", "<C-w>h", { desc = "切换到左窗口" })
map("n", "<C-j>", "<C-w>j", { desc = "切换到下窗口" })
map("n", "<C-k>", "<C-w>k", { desc = "切换到上窗口" })
map("n", "<C-l>", "<C-w>l", { desc = "切换到右窗口" })

-- 保存（终端里 Ctrl+S 会被 XOFF 拦住，补一个 leader 映射）
map("n", "<leader>fs", "<cmd>w<cr>", { desc = "保存文件" })

-- 清空搜索高亮
map("n", "<Esc>", "<cmd>nohlsearch<cr>", { desc = "清除搜索高亮" })
