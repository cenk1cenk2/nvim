local M = {}

local log = require("ck.log")

---
---@param force? boolean Always run this.
function M.setup(force)
  if is_headless() and not force then
    log:debug("Headless mode detected, skipping setting lsp support.")

    return
  end

  log:debug("Setting up LSP support")

  require("neoconf").setup({
    jsonls = {
      configured_servers_only = false,
    },
  })

  require("lspconfig")

  require("ck.lsp.handlers").setup()
  require("ck.lsp.loader").setup()

  require("ck.lsp.mason").setup(not force and not is_headless())

  require("ck.keys.lsp").setup()
  require("ck.lsp.commands").setup()
  require("ck.lsp.format").setup()

  nvim.lsp.fn.set_log_level(log:to_level(nvim.lsp.log.level))
end

return M
