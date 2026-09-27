return {
  "L3MON4D3/LuaSnip",
  lazy = true,
  dependencies = {
    {
      "rafamadriz/friendly-snippets",
      config = function()
        require("luasnip.loaders.from_vscode").lazy_load({
          exclude = { "css", "html" },
        })

        require("luasnip.loaders.from_vscode").lazy_load({
          paths = { vim.fn.stdpath("config") .. "/snippets" },
        })
      end,
    },
  },
  opts = {
    history = true,
    delete_check_events = "TextChanged,InsertLeave",
    region_check_events = "CursorMoved,CursorMovedI",
  },
}
