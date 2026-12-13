-- https://github.com/cenk1cenk2/scratch.nvim
local M = {}

M.name = "cenk1cenk2/scratch.nvim"

function M.config()
  require("ck.setup").define_plugin(M.name, true, {
    plugin = function()
      ---@type Plugin
      return {
        "cenk1cenk2/scratch.nvim",
        -- dir = "~/development/scratch.nvim",
      }
    end,
    setup = function()
      return {
        log_level = require("ck.log"):to_nvim_level(),
      }
    end,
    on_setup = function(c)
      require("scratch").setup(c)
    end,
    wk = function(_, categories, fn)
      ---@type WKMappings
      return {
        {
          fn.wk_keystroke({ categories.RUN, "s" }),
          function()
            require("scratch").create()
          end,
          desc = "create scratch buffer",
        },
        {
          fn.wk_keystroke({ categories.RUN, "S" }),
          function()
            require("scratch").execute(function(opts)
              require("ck.modules.terminal").float({
                name = "scratch",
                cmd = ("%s -c '%s %s'"):format(vim.o.shell, opts.command, opts.path),
                cwd = require("ck.utils.fs").get_cwd(),
                close_on_exit = false,
              })
            end)
          end,
          desc = "execute current scratch buffer",
        },
      }
    end,
  })
end

return M
