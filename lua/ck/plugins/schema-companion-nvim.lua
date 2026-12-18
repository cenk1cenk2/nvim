-- https://github.com/cenk1cenk2/schema-companion.nvim
local M = {}

M.name = "cenk1cenk2/schema-companion.nvim"

function M.config()
  require("ck.setup").define_plugin(M.name, true, {
    plugin = function()
      ---@type Plugin
      return {
        "cenk1cenk2/schema-companion.nvim",
        -- dir = "~/development/schema-companion.nvim",
        ft = { "yaml", "helm", "yaml.*", "json*", "toml", "xml" },
      }
    end,
    configure = function(_, fn)
      local lualine = require("ck.plugins.lualine-nvim")
      fn.setup_callback(lualine.name, function(c)
        table.insert(c.sections.y, {
          priority = 1100,
          function()
            local schemas = require("schema-companion").get_current_schemas()
            return ("%s %s"):format(nvim.ui.icons.ui.Table, schemas):sub(-64)
          end,
          color = {
            fg = nvim.ui.colors.purple[600],
            bg = nvim.ui.colors.bg[300],
          },
          cond = function()
            return lualine.conditions.hide_in_width()
              and vim.tbl_contains(
                { "yaml", "helm", "yaml.helm-values", "yaml.compose", "yaml.gitlab-ci", "json", "json5", "jsonc", "toml", "xml" },
                vim.api.nvim_get_option_value("ft", { buf = 0 })
              )
              and is_loaded("schema-companion")
          end,
        })

        return c
      end)
    end,
    setup = function()
      ---@type schema_companion.Config
      return {
        -- log_level = vim.log.levels.DEBUG,
        log_level = require("ck.log"):to_nvim_level(),
      }
    end,
    on_setup = function(c)
      require("schema-companion").setup(c)
    end,
    autocmds = function()
      return {
        require("ck.modules.autocmds").init_with({ "FileType" }, { "yaml", "helm", "yaml.*", "json*", "toml", "xml" }, function(event)
          return {
            keymaps = function(_, fn)
              ---@type KeymapMappings
              return {
                {
                  fn.local_keystroke({ "s" }),
                  function()
                    return require("schema-companion").select_matching_schema()
                  end,
                  desc = "select from matching schema",
                  buf = event.buf,
                },
                {
                  fn.local_keystroke({ "f" }),
                  function()
                    return require("schema-companion").select_schema()
                  end,
                  desc = "select schema",
                  buf = event.buf,
                },
                {
                  fn.local_keystroke({ "R" }),
                  function()
                    require("schema-companion").match()
                  end,
                  desc = "rematch schema",
                  buf = event.buf,
                },
                {
                  fn.local_keystroke({ "k" }),
                  function()
                    require("schema-companion").sources.matchers.kubernetes.change_version()
                  end,
                  desc = "set kubernetes version",
                  buf = event.buf,
                },
              }
            end,
          }
        end),
      }
    end,
  })
end

return M
