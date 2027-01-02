-- heirline 状态栏：替换 LazyVim 默认的 lualine，走 Catppuccin Mocha 紫色系喵~
-- 胶囊风格：模式胶囊 + 文件名胶囊，其余纯文字，强调色只用 mauve
return {
  -- 关掉 LazyVim 默认的 lualine，换 heirline
  { "nvim-lualine/lualine.nvim", enabled = false },
  {
    "rebelot/heirline.nvim",
    event = "VeryLazy",
    -- 加载前先用空状态栏，避免闪一下 Neovim 默认状态栏
    init = function()
      vim.g.heirline_laststatus = vim.o.laststatus
      if vim.fn.argc(-1) > 0 then
        vim.o.statusline = " "
      else
        vim.o.laststatus = 0
      end
    end,
    config = function()
      vim.o.laststatus = vim.g.heirline_laststatus
      local conditions = require("heirline.conditions")
      local utils = require("heirline.utils")

      -- ── 调色板：ColorScheme 事件时重新求值 ─────────────────
      local function setup_colors()
        local p = require("catppuccin.palettes").get_palette("mocha")
        return {
          -- 背景层级 Crust < Mantle < Base < Surface0 < Surface1 < Surface2
          crust = p.crust,
          mantle = p.mantle,
          base = p.base,
          surface0 = p.surface0,
          surface1 = p.surface1,
          surface2 = p.surface2,
          -- 文字层级 Text > Subtext1 > Subtext0
          text = p.text,
          subtext1 = p.subtext1,
          subtext0 = p.subtext0,
          overlay2 = p.overlay2,
          overlay1 = p.overlay1,
          overlay0 = p.overlay0,
          -- 强调色：主色 mauve，次色 lavender / pink
          mauve = p.mauve,
          lavender = p.lavender,
          pink = p.pink,
          -- 语义色
          red = p.red,
          green = p.green,
          yellow = p.yellow,
          peach = p.peach,
          teal = p.teal,
          -- 模式色
          mode_n = p.mauve,
          mode_i = p.green,
          mode_v = p.pink,
          mode_c = p.peach,
          mode_t = p.lavender,
        }
      end

      -- ── 通用组件 ───────────────────────────────────────────
      local Space = { provider = " " }
      local Align = { provider = "%=" }

      -- ── 模式胶囊 ───────────────────────────────────────────
      local mode_names = {
        n = "NORMAL",
        no = "OP-PEND",
        nov = "OP-PEND",
        ["no\22"] = "OP-PEND",
        niI = "NORMAL",
        niR = "NORMAL",
        niV = "NORMAL",
        nt = "NORMAL",
        v = "VISUAL",
        vs = "V-LINE",
        V = "V-LINE",
        Vs = "V-LINE",
        ["\22"] = "V-BLOCK",
        ["\22s"] = "V-BLOCK",
        s = "SELECT",
        S = "S-LINE",
        ["\19"] = "S-BLOCK",
        i = "INSERT",
        ic = "INSERT",
        ix = "INSERT",
        R = "REPLACE",
        Rc = "REPLACE",
        Rx = "REPLACE",
        Rv = "V-REPLACE",
        Rvc = "V-REPLACE",
        Rvx = "V-REPLACE",
        c = "COMMAND",
        cv = "COMMAND",
        r = "PROMPT",
        rm = "MORE",
        ["r?"] = "CONFIRM",
        ["!"] = "SHELL",
        t = "TERMINAL",
      }

      local mode_colors = {
        n = "mode_n",
        i = "mode_i",
        v = "mode_v",
        V = "mode_v",
        ["\22"] = "mode_v",
        c = "mode_c",
        t = "mode_t",
      }

      local ViMode = {
        init = function(self)
          self.mode = vim.fn.mode(1)
        end,
        static = {
          mode_names = mode_names,
          mode_colors = mode_colors,
        },
        update = {
          "ModeChanged",
          pattern = "*:*",
          callback = vim.schedule_wrap(function()
            vim.cmd("redrawstatus")
          end),
        },
        hl = function(self)
          local color = self.mode_colors[self.mode] or self.mode_colors[self.mode:sub(1, 1)] or "mode_n"
          return { fg = "crust", bg = color, bold = true }
        end,
        -- 左圆角（前景=模式色，背景=状态栏底色）
        {
          provider = "",
          hl = function(self)
            local color = self.mode_colors[self.mode] or self.mode_colors[self.mode:sub(1, 1)] or "mode_n"
            return { fg = color, bg = "crust" }
          end,
        },
        {
          provider = function(self)
            local name = self.mode_names[self.mode] or self.mode_names[self.mode:sub(1, 1)] or "NORMAL"
            return " " .. name .. " "
          end,
        },
        -- 右圆角
        {
          provider = "",
          hl = function(self)
            local color = self.mode_colors[self.mode] or self.mode_colors[self.mode:sub(1, 1)] or "mode_n"
            return { fg = color, bg = "crust" }
          end,
        },
      }

      -- ── Git 分支 + 改动数 ──────────────────────────────────
      local Git = {
        condition = conditions.is_git_repo,
        init = function(self)
          self.status_dict = vim.b.gitsigns_status_dict or {}
          self.has_changes = (self.status_dict.added or 0) ~= 0
            or (self.status_dict.removed or 0) ~= 0
            or (self.status_dict.changed or 0) ~= 0
        end,
        hl = { fg = "lavender" },
        {
          provider = function(self)
            return "  " .. (self.status_dict.head or "HEAD") .. " "
          end,
          hl = { fg = "lavender", bold = true },
        },
        {
          condition = function(self)
            return self.has_changes
          end,
          provider = "(",
          hl = { fg = "overlay1" },
        },
        {
          condition = function(self)
            return (self.status_dict.added or 0) > 0
          end,
          provider = function(self)
            return " " .. (self.status_dict.added or 0)
          end,
          hl = { fg = "green" },
        },
        {
          condition = function(self)
            return (self.status_dict.changed or 0) > 0
          end,
          provider = function(self)
            return " " .. (self.status_dict.changed or 0)
          end,
          hl = { fg = "yellow" },
        },
        {
          condition = function(self)
            return (self.status_dict.removed or 0) > 0
          end,
          provider = function(self)
            return " " .. (self.status_dict.removed or 0)
          end,
          hl = { fg = "red" },
        },
        {
          condition = function(self)
            return self.has_changes
          end,
          provider = ") ",
          hl = { fg = "overlay1" },
        },
      }

      -- ── 诊断 ───────────────────────────────────────────────
      local Diagnostics = {
        condition = conditions.has_diagnostics,
        init = function(self)
          self.errors = #vim.diagnostic.get(0, { severity = vim.diagnostic.severity.ERROR })
          self.warnings = #vim.diagnostic.get(0, { severity = vim.diagnostic.severity.WARN })
          self.info = #vim.diagnostic.get(0, { severity = vim.diagnostic.severity.INFO })
          self.hints = #vim.diagnostic.get(0, { severity = vim.diagnostic.severity.HINT })
        end,
        update = { "DiagnosticChanged", "BufEnter" },
        {
          condition = function(self)
            return self.errors > 0
          end,
          provider = function(self)
            return " " .. self.errors
          end,
          hl = { fg = "red", bold = true },
        },
        {
          condition = function(self)
            return self.warnings > 0
          end,
          provider = function(self)
            return " " .. self.warnings
          end,
          hl = { fg = "yellow", bold = true },
        },
        {
          condition = function(self)
            return self.info > 0
          end,
          provider = function(self)
            return " " .. self.info
          end,
          hl = { fg = "mauve" },
        },
        {
          condition = function(self)
            return self.hints > 0
          end,
          provider = function(self)
            return " " .. self.hints
          end,
          hl = { fg = "teal" },
        },
      }

      -- ── 文件名胶囊 ─────────────────────────────────────────
      local FileNameBlock = {
        init = function(self)
          self.filename = vim.api.nvim_buf_get_name(0)
        end,
        hl = { bg = "surface0" },
        {
          provider = "",
          hl = { fg = "surface0", bg = "crust" },
        },
        {
          init = function(self)
            local extension = vim.fn.fnamemodify(self.filename, ":e")
            self.icon, self.icon_color =
              require("nvim-web-devicons").get_icon_color(self.filename, extension, { default = true })
          end,
          provider = function(self)
            return self.icon and (self.icon .. " ") or ""
          end,
          hl = function(self)
            return { fg = self.icon_color, bg = "surface0" }
          end,
        },
        {
          provider = function(self)
            local filename = vim.fn.fnamemodify(self.filename, ":.")
            if filename == "" then
              return " [No Name] "
            end
            if not conditions.width_percent_below(#filename, 0.25) then
              filename = vim.fn.pathshorten(filename)
            end
            return " " .. filename
          end,
          hl = function()
            if vim.bo.modified then
              return { fg = "mauve", bg = "surface0", bold = true }
            end
            return { fg = "subtext1", bg = "surface0" }
          end,
        },
        {
          condition = function()
            return vim.bo.modified
          end,
          provider = " ●",
          hl = { fg = "mauve", bg = "surface0", bold = true },
        },
        {
          condition = function()
            return not vim.bo.modifiable or vim.bo.readonly
          end,
          provider = " ",
          hl = { fg = "peach", bg = "surface0" },
        },
        {
          provider = " ",
          hl = { bg = "surface0" },
        },
        {
          provider = "",
          hl = { fg = "surface0", bg = "crust" },
        },
        { provider = "%<" },
      }

      -- ── LSP 服务器名 ───────────────────────────────────────
      local LSPActive = {
        condition = conditions.lsp_attached,
        update = { "LspAttach", "LspDetach" },
        provider = function()
          local names = {}
          for _, server in pairs(vim.lsp.get_clients({ bufnr = 0 })) do
            table.insert(names, server.name)
          end
          return " " .. table.concat(names, " ")
        end,
        hl = { fg = "overlay2" },
      }

      -- ── 文件类型 ───────────────────────────────────────────
      local FileType = {
        provider = function()
          local ft = vim.bo.filetype
          return ft ~= "" and string.upper(ft) or ""
        end,
        hl = { fg = "overlay2" },
      }

      -- ── 编码 / 格式 ────────────────────────────────────────
      local FileEncoding = {
        provider = function()
          local enc = (vim.bo.fenc ~= "" and vim.bo.fenc) or vim.o.enc
          return enc ~= "utf-8" and enc:upper() or ""
        end,
        hl = { fg = "overlay1" },
      }

      local FileFormat = {
        provider = function()
          local fmt = vim.bo.fileformat
          return fmt ~= "unix" and fmt:upper() or ""
        end,
        hl = { fg = "overlay1" },
      }

      -- ── 位置 / 进度 ────────────────────────────────────────
      local Ruler = {
        provider = function()
          return string.format("%d:%d", vim.fn.line("."), vim.fn.col("."))
        end,
        hl = { fg = "subtext0" },
      }

      local Progress = {
        provider = "%P",
        hl = { fg = "overlay1" },
      }

      -- ── 时间 ───────────────────────────────────────────────
      local Clock = {
        provider = function()
          return os.date("%H:%M")
        end,
        hl = { fg = "overlay2" },
      }

      -- ── 状态栏装配 ─────────────────────────────────────────
      local DefaultStatusline = {
        ViMode,
        Git,
        Space,
        Diagnostics,
        Align,
        FileNameBlock,
        Space,
        LSPActive,
        Space,
        FileType,
        Space,
        FileEncoding,
        Space,
        FileFormat,
        Space,
        Ruler,
        Space,
        Progress,
        Space,
        Clock,
        Space,
      }

      local StatusLine = {
        hl = { bg = "crust" },
        fallthrough = false,
        DefaultStatusline,
      }

      require("heirline").setup({
        statusline = StatusLine,
        opts = { colors = setup_colors },
      })

      -- colorscheme 变更时刷新颜色别名
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup("HeirlineColors", { clear = true }),
        callback = function()
          utils.on_colorscheme(setup_colors)
        end,
      })
    end,
  },
}
