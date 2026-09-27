return {
  "folke/snacks.nvim",

  opts = {
    notifier = {
      enabled = true,

      timeout = 3000,

      style = "minimal",

      -- No padding / tight stacking
      padding = false,
      gap = 0,

      -- Small notification width
      width = {
        min = 1,
        max = 0.4,
      },

      height = {
        min = 1,
        max = 0.3,
      },

      -- Your icons
      icons = {
        error = "xx ",
        warn = "!!! ",
        info = "✓ ",
        debug = "• ",
        trace = "• ",
      },

      -- New notifications appear at the bottom
      top_down = false,
    },

    styles = {
      notification = {
        border = "none",

        wo = {
          winblend = 0,
          wrap = true,
        },
      },
    },
  },
}
