-- https://github.com/neovim/nvim-lspconfig
local M = {}

M.name = "neovim/nvim-lspconfig"

function M.config()
  require("ck.setup").define_plugin(M.name, true, {
    plugin = function()
      ---@type Plugin
      return {
        "neovim/nvim-lspconfig",
        event = { "BufReadPost", "BufNewFile", "BufNew" },
        init = false,
        config = function()
          require("ck.lsp").setup()
        end,
      }
    end,
    configure = function(_, fn)
      fn.setup_callback(require("ck.plugins.lualine-nvim").name, function(c)
        table.insert(c.sections.y, {
          priority = 1200,
          function()
            local bufnr = vim.api.nvim_get_current_buf()

            local buf_clients = vim.tbl_map(function(client)
              return client.name
            end, vim.lsp.get_clients({ bufnr = bufnr }))

            local message = { table.concat(buf_clients or { nvim.ui.icons.ui.Close }, ", ") }

            local supported_linters = nvim.lsp.tools.list_registered.linters(bufnr)

            if supported_linters and not vim.tbl_isempty(supported_linters) then
              vim.list_extend(message, { ("%s %s"):format(nvim.ui.icons.ui.DoubleChevronRight, table.concat(supported_linters, ", ")) })
            end

            local supported_formatters = nvim.lsp.tools.list_registered.formatters(bufnr)

            if supported_formatters and not vim.tbl_isempty(supported_formatters) then
              vim.list_extend(message, { ("%s %s"):format(nvim.ui.icons.ui.DoubleChevronRight, table.concat(supported_formatters, ", ")) })
            end

            return table.concat(message, " ")
          end,
          color = { fg = nvim.ui.colors.fg, bg = nvim.ui.colors.bg[300] },
        })

        return c
      end)
    end,
  })
end

return M
