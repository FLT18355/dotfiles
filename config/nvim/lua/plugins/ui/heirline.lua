-- heirline 状态栏：替换 LazyVim 默认的 lualine，走 Catppuccin Mocha 紫色系喵~
-- 造型参考 szorfein/dotfiles 的 vibe 主题：统一圆角胶囊，颜色按语义分配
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
        }
      end

      -- 状态栏底色用 mantle（和原来 lualine 一样深），胶囊用 surface0
      local BAR = "mantle"
      local PILL = "surface0"

      -- ── 通用 ───────────────────────────────────────────────
      local Align = { provider = "%=" }

      -- 圆角胶囊：分隔符和内容都是胶囊色，外侧透出状态栏底色
      local function pill(widget, cond)
        return {
          condition = cond,
          { provider = "", hl = { fg = PILL } },
          widget,
          { provider = "", hl = { fg = PILL } },
        }
      end

      local function pill_hl(fg, extra)
        local hl = { fg = fg, bg = PILL }
        if extra then
          for k, v in pairs(extra) do
            hl[k] = v
          end
        end
        return hl
      end

      -- ── 模式胶囊 ───────────────────────────────────────────
      -- 参考 szorfein 的短名写法，配一个图标
      local mode_names = {
        n = "N",
        niI = "Ni",
        niR = "Nr",
        niV = "Nv",
        no = "O",
        nov = "Ov",
        noV = "oV",
        ["no\22"] = "O?",
        i = "I",
        ic = "Ic",
        ix = "Ix",
        R = "R",
        Rc = "Rc",
        Rx = "Rx",
        Rv = "Rv",
        Rvc = "Rv",
        Rvx = "Rv",
        v = "V",
        vs = "V",
        V = "V_",
        Vs = "Vs",
        ["\22"] = "^V",
        ["\22s"] = "^V",
        s = "S",
        S = "S_",
        ["\19"] = "^S",
        c = "C",
        cv = "Ex",
        ce = "Ce",
        r = "...",
        rm = "M",
        ["r?"] = "?",
        ["!"] = "!",
        t = "T",
      }

      -- 紫色系为主，语义色只在对应模式出现
      local mode_colors = {
        n = "mauve",
        i = "green",
        v = "pink",
        V = "pink",
        ["\22"] = "pink",
        c = "peach",
        t = "lavender",
        R = "red",
        r = "peach",
        ["!"] = "red",
      }

      local function mode_color(self)
        local m = self.mode or ""
        return mode_colors[m] or mode_colors[m:sub(1, 1)] or "mauve"
      end

      local ViMode = pill({
        init = function(self)
          self.mode = vim.fn.mode(1)
        end,
        static = { mode_names = mode_names, mode_colors = mode_colors },
        update = {
          "ModeChanged",
          pattern = "*:*",
          callback = vim.schedule_wrap(function()
            vim.cmd("redrawstatus")
          end),
        },
        provider = function(self)
          local name = self.mode_names[self.mode] or self.mode_names[self.mode:sub(1, 1)] or "N"
          return " " .. name .. " "
        end,
        hl = function(self)
          return pill_hl(mode_color(self), { bold = true })
        end,
      })

      -- ── Git 胶囊 ───────────────────────────────────────────
      local Git = pill(
        {
          condition = conditions.is_git_repo,
          init = function(self)
            self.status_dict = vim.b.gitsigns_status_dict or {}
            self.has_changes = (self.status_dict.added or 0) ~= 0
              or (self.status_dict.removed or 0) ~= 0
              or (self.status_dict.changed or 0) ~= 0
          end,
          {
            provider = function(self)
              return "  " .. (self.status_dict.head or "HEAD") .. " "
            end,
            hl = { fg = "lavender", bg = PILL, bold = true },
          },
          {
            condition = function(self)
              return self.has_changes
            end,
            provider = "(",
            hl = { fg = "overlay1", bg = PILL },
          },
          {
            condition = function(self)
              return (self.status_dict.added or 0) > 0
            end,
            provider = function(self)
              return " " .. (self.status_dict.added or 0)
            end,
            hl = { fg = "green", bg = PILL },
          },
          {
            condition = function(self)
              return (self.status_dict.changed or 0) > 0
            end,
            provider = function(self)
              return " " .. (self.status_dict.changed or 0)
            end,
            hl = { fg = "yellow", bg = PILL },
          },
          {
            condition = function(self)
              return (self.status_dict.removed or 0) > 0
            end,
            provider = function(self)
              return " " .. (self.status_dict.removed or 0)
            end,
            hl = { fg = "red", bg = PILL },
          },
          {
            condition = function(self)
              return self.has_changes
            end,
            provider = ") ",
            hl = { fg = "overlay1", bg = PILL },
          },
        },
        conditions.is_git_repo
      )

      -- ── 诊断胶囊 ───────────────────────────────────────────
      local Diagnostics = pill(
        {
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
              return "  " .. self.errors
            end,
            hl = { fg = "red", bg = PILL, bold = true },
          },
          {
            condition = function(self)
              return self.warnings > 0
            end,
            provider = function(self)
              return "  " .. self.warnings
            end,
            hl = { fg = "yellow", bg = PILL, bold = true },
          },
          {
            condition = function(self)
              return self.info > 0
            end,
            provider = function(self)
              return "  " .. self.info
            end,
            hl = { fg = "mauve", bg = PILL },
          },
          {
            condition = function(self)
              return self.hints > 0
            end,
            provider = function(self)
              return "  " .. self.hints
            end,
            hl = { fg = "teal", bg = PILL },
          },
          { provider = " " },
        },
        conditions.has_diagnostics
      )

      -- ── 文件名胶囊 ─────────────────────────────────────────
      local FileName = pill({
        init = function(self)
          self.filename = vim.api.nvim_buf_get_name(0)
          local extension = vim.fn.fnamemodify(self.filename, ":e")
          self.icon, self.icon_color =
            require("nvim-web-devicons").get_icon_color(self.filename, extension, { default = true })
        end,
        {
          provider = function(self)
            return self.icon and (self.icon .. " ") or ""
          end,
          hl = function(self)
            return { fg = self.icon_color, bg = PILL }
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
            return " " .. filename .. " "
          end,
          hl = function()
            if vim.bo.modified then
              return { fg = "mauve", bg = PILL, bold = true }
            end
            return { fg = "subtext1", bg = PILL }
          end,
        },
        {
          condition = function()
            return vim.bo.modified
          end,
          provider = "●",
          hl = { fg = "mauve", bg = PILL, bold = true },
        },
        {
          condition = function()
            return not vim.bo.modifiable or vim.bo.readonly
          end,
          provider = " ",
          hl = { fg = "peach", bg = PILL },
        },
        {
          condition = function()
            return vim.bo.modified or not vim.bo.modifiable or vim.bo.readonly
          end,
          provider = " ",
          hl = { bg = PILL },
        },
      })

      -- ── LSP 胶囊 ───────────────────────────────────────────
      local LSPActive = pill(
        {
          condition = conditions.lsp_attached,
          update = { "LspAttach", "LspDetach" },
          provider = function()
            local names = {}
            for _, server in pairs(vim.lsp.get_clients({ bufnr = 0 })) do
              table.insert(names, server.name)
            end
            return " 󰌵 " .. table.concat(names, " ") .. " "
          end,
          hl = { fg = "overlay2", bg = PILL },
        },
        conditions.lsp_attached
      )

      -- ── 文件类型胶囊 ───────────────────────────────────────
      local FileType = pill({
        provider = function()
          local ft = vim.bo.filetype
          return ft ~= "" and (" 󱀺 " .. string.lower(ft) .. " ") or " 󱀺 - "
        end,
        hl = { fg = "yellow", bg = PILL },
      })

      -- ── 行列 / 进度胶囊 ────────────────────────────────────
      local Ruler = pill({
        {
          provider = "%l",
          hl = { fg = "red", bg = PILL },
        },
        { provider = "  ", hl = { fg = "overlay1", bg = PILL } },
        {
          provider = "%2c",
          hl = { fg = "mauve", bg = PILL },
        },
        { provider = "  ", hl = { fg = "overlay1", bg = PILL } },
        {
          provider = "%P",
          hl = { fg = "lavender", bg = PILL },
        },
        { provider = " ", hl = { bg = PILL } },
      })

      -- ── 时间胶囊 ───────────────────────────────────────────
      local Clock = pill({
        provider = function()
          return " 󰥔 " .. os.date("%H:%M") .. " "
        end,
        hl = { fg = "overlay2", bg = PILL },
      })

      -- ── 装配 ───────────────────────────────────────────────
      local DefaultStatusline = {
        ViMode,
        Git,
        Diagnostics,
        Align,
        FileName,
        LSPActive,
        FileType,
        Ruler,
        Clock,
      }

      local StatusLine = {
        hl = { fg = "text", bg = BAR },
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
