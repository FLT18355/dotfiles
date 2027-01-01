-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- 快捷键描述中文化（需在 LazyVim 注册快捷键之前加载）
require("config.keymap_zh")

-- 插入模式用竖线光标
vim.opt.guicursor = "i:ver25"

-- 开启自动换行
vim.opt.wrap = true

-- 设置换行边界（可选，默认80列）
vim.opt.textwidth = 0

-- 换行时自动缩进
vim.opt.breakindent = true

-- 换行时显示的对齐符号（可选）
vim.opt.showbreak = "↪ "

-- 系统剪贴板：优先 termux-api；没装的话走 OSC52（纯终端协议，不依赖 termux-api）
-- 再带一份本地缓存，终端不支持 OSC52 读取时粘贴也不卡住
if vim.fn.executable("termux-clipboard-set") == 1 then
  vim.g.clipboard = "termux"
else
  local osc52 = require("vim.ui.clipboard.osc52")
  local cache = { ["+"] = nil, ["*"] = nil }

  local function copy(reg)
    local send = osc52.copy(reg)
    return function(lines, regtype)
      cache[reg] = { lines, regtype }
      pcall(send, lines)
    end
  end

  local function paste(reg)
    local query = osc52.paste(reg)
    return function()
      -- 终端自报支持 OSC52 时才去读，避免不支持的终端卡 1~10 秒
      if vim.g.termfeatures and vim.g.termfeatures.osc52 then
        local ok, res = pcall(query)
        if ok and type(res) == "table" and #res > 0 then
          return { res, "v" }
        end
      end
      if cache[reg] then
        return cache[reg]
      end
      return { { "" }, "v" }
    end
  end

  vim.g.clipboard = {
    name = "osc52",
    copy = { ["+"] = copy("+"), ["*"] = copy("*") },
    paste = { ["+"] = paste("+"), ["*"] = paste("*") },
  }
end

-- y/yy/dd 等默认进系统剪贴板（可视模式 V 选中后 y 也会复制）
vim.opt.clipboard = "unnamedplus"

-- 指定 python 目录
vim.g.python3_host_prog = "/usr/bin/python3"

-- 强制使用 basedpyright（在启用 lazyvim python 扩展的情况下）
vim.g.lazyvim_python_lsp = "basedpyright"

-- markdown 缩进按文件类型推荐值（少跑一点 ftplugin 逻辑）
vim.g.markdown_recommended_style = 0
