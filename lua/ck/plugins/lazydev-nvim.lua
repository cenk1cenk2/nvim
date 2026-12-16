-- https://github.com/folke/lazydev.nvim
local M = {}

M.name = "folke/lazydev.nvim"

function M.config()
  require("ck.setup").define_plugin(M.name, true, {
    plugin = function()
      ---@type Plugin
      return {
        "folke/lazydev.nvim",
        ft = { "lua" },
        dependencies = {
          "Bilal2453/luvit-meta",
        },
        cmd = {
          "LazyDev",
        },
      }
    end,
    configure = function(_, fn)
      fn.setup_callback(require("ck.plugins.blink-cmp").name, function(c)
        c.sources.providers.lazydev = {
          name = "LD",
          module = "lazydev.integrations.blink",
          score_offset = 15,
        }

        local sources = c.sources.per_filetype
        sources.lua = sources.lua or {}
        sources.lua.inherit_defaults = true
        table.insert(sources.lua, { "lazydev", priority = 100 })

        return c
      end)
    end,
    setup = function()
      ---@type lazydev.Config
      return {
        library = {
          { path = "luvit-meta/library", words = { "vim%.uv" } },
          { path = "lazy.nvim" },
          { path = "plenary.nvim" },
          { path = "which-key.nvim" },
        },
      }
    end,
    on_setup = function(c)
      require("lazydev").setup(c)
    end,
  })
end

return M
