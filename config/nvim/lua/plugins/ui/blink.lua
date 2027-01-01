-- blink.cmp 补全框美化（圆角 + 紫色主调，配色在 colorscheme.lua 里覆盖）
return {
  "saghen/blink.cmp",
  opts = {
    appearance = {
      nerd_font_variant = "mono",
      -- 用 nerd font 图标区分补全类型（无 emoji）
      kind_icons = {
        Text = "󰉿",
        Method = "󰆧",
        Function = "󰊕",
        Constructor = "󰒓",
        Field = "󰜢",
        Variable = "󰀫",
        Property = "󰖷",
        Class = "󱡠",
        Interface = "󱡠",
        Struct = "󱡠",
        Module = "󰅩",
        Unit = "󰪚",
        Value = "󰦨",
        Enum = "󰦨",
        EnumMember = "󰦨",
        Keyword = "󰻾",
        Constant = "󰏿",
        Snippet = "󱄽",
        Color = "󰏘",
        File = "󰈔",
        Reference = "󰬲",
        Folder = "󰉋",
        Event = "󱐋",
        Operator = "󰪚",
        TypeParameter = "󰬛",
      },
    },
    completion = {
      menu = {
        border = "rounded",
        max_height = 12,
        scrolloff = 2,
        scrollbar = true,
        -- 左：图标 / 名字 + 参数细节 / 右侧对齐的类型标签
        draw = {
          padding = { 1, 1 },
          gap = 1,
          columns = {
            { "kind_icon" },
            { "label", "label_description", gap = 1 },
            { "kind", gap = 1 },
          },
          treesitter = { "lsp" },
        },
      },
      documentation = {
        auto_show = true,
        auto_show_delay_ms = 200,
        window = {
          border = "rounded",
          max_width = 70,
          max_height = 16,
          scrollbar = true,
        },
      },
    },
    -- 函数参数签名提示：圆角浮窗
    signature = {
      enabled = true,
      window = {
        border = "rounded",
        scrollbar = true,
      },
    },
  },
}
