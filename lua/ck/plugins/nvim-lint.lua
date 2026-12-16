-- https://github.com/mfussenegger/nvim-lint
local M = {}

local tools = require("ck.lsp.tools")

M.name = "mfussenegger/nvim-lint"

local METHOD = tools.METHODS.LINTER

function M.config()
  require("ck.setup").define_plugin(M.name, true, {
    plugin = function()
      ---@type Plugin
      return {
        "mfussenegger/nvim-lint",
        event = { "BufReadPost", "BufNewFile", "BufNew" },
      }
    end,
    setup = function()
      M.extend_tools()
      M.register()

      return tools.read(METHOD)
    end,
    on_setup = function(c)
      require("lint").linters_by_ft = c
    end,
    on_done = function()
      ---@type ToolListFn
      nvim.lsp.tools.list_registered.linters = function(bufnr)
        return require("lint").linters_by_ft[vim.bo[bufnr].ft] or {}
      end
    end,
    autocmds = function()
      for bufnr in pairs(M.timers) do
        M.cancel(bufnr)
      end

      return {
        {
          event = { "TextChanged", "TextChangedI", "BufReadPost", "BufWritePost", "BufUnload", "BufWipeout" },
          group = "__linter",
          clear = true,
          pattern = "*",
          callback = M.on_event,
        },
      }
    end,
  })
end

M.timers = {}

function M.cancel(bufnr)
  local timer = M.timers[bufnr]
  if timer then
    timer:close()
    M.timers[bufnr] = nil
  end
end

function M.on_event(event)
  local bufnr = event.buf
  if event.event == "BufUnload" or event.event == "BufWipeout" or vim.bo[bufnr].buftype ~= "" then
    M.cancel(bufnr)
    return
  end

  local tick = vim.api.nvim_buf_get_changedtick(bufnr)
  local edit = event.event == "TextChanged" or event.event == "TextChangedI"
  if edit and vim.b[bufnr].lint_tick == tick then
    return
  end

  local function run()
    vim.api.nvim_buf_call(bufnr, function()
      vim.b.lint_tick = tick
      local stdin_only = edit or vim.bo.modified or vim.fn.filereadable(vim.api.nvim_buf_get_name(bufnr)) == 0
      require("lint").try_lint(nil, { filter = stdin_only and "stdin" or nil })
    end)
  end

  local delay = nvim.lsp.tools.lint.debounce
  if not edit or delay <= 0 then
    M.cancel(bufnr)
    run()
    return
  end

  local timer = M.timers[bufnr] or assert(vim.uv.new_timer())
  M.timers[bufnr] = timer
  timer:start(
    delay,
    0,
    vim.schedule_wrap(function()
      if M.timers[bufnr] ~= timer or timer:is_active() then
        return
      end

      M.cancel(bufnr)
      if vim.api.nvim_buf_is_loaded(bufnr) and vim.bo[bufnr].buftype == "" and vim.api.nvim_buf_get_changedtick(bufnr) == tick then
        run()
      end
    end)
  )
end

function M.register()
  tools.register(METHOD, "shellcheck", { "sh", "bash" })
  tools.register(METHOD, "zsh", { "zsh" })
  tools.register(METHOD, "hadolint", { "dockerfile" })
  tools.register(METHOD, "proto", { "protolint" })
  -- tools.register(METHOD, "tfvalidate", { "terraform", "tfvars" })
  -- lsp_utils.register(METHOD, "tfsec", { "terraform" })
  -- lsp_utils.register(METHOD, "tflint", { "terraform" })
  tools.register(METHOD, "protolint", { "proto" })
  -- lsp_utils.register(METHOD, "cspell", { "markdown", "text", "gitcommit" })
  tools.register(METHOD, "checkmake", { "make" })

  tools.register(METHOD, "sqruff", { "sql", "mysql", "plsql" })
  tools.register(METHOD, "selene", { "lua" })
  tools.register(METHOD, "phpstan", { "php" })
end

function M.extend_tools()
  local lint = require("lint")

  -- libuv pipes cannot be reopened as /dev/stdin, and Zsh omits line numbers with -s.
  lint.linters.zsh = vim.tbl_extend("force", require("lint.linters.zsh"), {
    args = { "--no-exec", "--no-rcs", "--no-globalrcs", "-s" },
    parser = require("lint.parser").from_errorformat("zsh:%l: %m,zsh: %m", { source = "zsh" }),
  })

  ---@type lint.Linter
  lint.linters["shellcheck"] = vim.tbl_deep_extend("force", require("lint.linters.shellcheck"), {
    args = {
      "--format",
      "json1",
      "-s",
      "bash",
      "-",
    },
  })

  ---@type lint.Linter
  lint.linters["protolint"] = {
    name = "protolint",
    cmd = "protolint",
    stdin = false, -- or false if it doesn't support content input via stdin. In that case the filename is automatically added to the arguments.
    append_fname = true, -- Automatically append the file name to `args` if `stdin = false` (default: true)
    args = { "--reporter", "json" }, -- list of arguments. Can contain functions with zero arguments that will be evaluated once the linter is used.
    stream = "stderr", -- ('stdout' | 'stderr' | 'both') configure the stream to which the linter outputs the linting result.
    ignore_exitcode = true, -- set this to true if the linter exits with a code != 0 and that's considered normal.
    env = nil, -- custom environment table to use with the external process. Note that this replaces the *entire* environment, it is not additive.
    parser = function(output)
      local diagnostics = {}

      local decoded = vim.json.decode(output, { object = true, array = true })

      if decoded == nil or decoded.lints == nil then
        return diagnostics
      end

      for _, message in ipairs(decoded.lints) do
        table.insert(diagnostics, {
          source = "protolint",
          lnum = message.line - 1,
          col = message.column - 1,
          -- end_lnum = decoded.location["end"].line - 1,
          -- end_col = decoded.location["end"].column - 1,
          severity = vim.diagnostic.severity.WARN,
          message = ("%s [%s]"):format(message.message, message.rule),
        })
      end

      return diagnostics
    end,
  }

  ---@type lint.Linter
  lint.linters["tfvalidate"] = {
    name = "tfvalidate",
    cmd = "terraform",
    stdin = false, -- or false if it doesn't support content input via stdin. In that case the filename is automatically added to the arguments.
    append_fname = false, -- Automatically append the file name to `args` if `stdin = false` (default: true)
    args = { "validate", "-json" }, -- list of arguments. Can contain functions with zero arguments that will be evaluated once the linter is used.
    stream = "stdout", -- ('stdout' | 'stderr' | 'both') configure the stream to which the linter outputs the linting result.
    ignore_exitcode = true, -- set this to true if the linter exits with a code != 0 and that's considered normal.
    env = nil, -- custom environment table to use with the external process. Note that this replaces the *entire* environment, it is not additive.
    parser = function(output, bufnr)
      local diagnostics = {}

      local decoded = vim.json.decode(output, { object = true, array = true })

      if decoded == nil or decoded.diagnostics == nil then
        return diagnostics
      end

      local filename = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":t")

      for _, message in ipairs(decoded.diagnostics) do
        if message.range.filename == filename then
          local m = vim.split(message.detail, ":")

          if message.severity == "warning" then
            message.severity = vim.diagnostic.severity.WARN
          end

          table.insert(diagnostics, {
            source = "tfvalidate",
            severity = message.severity,
            file = filename,
            lnum = message.range["start"].line - 1,
            col = message.range["start"].column - 1,
            end_lnum = message.range["end"].line - 1,
            end_col = message.range["end"].column - 1,
            message = vim.trim(m[3] or m[1] or message.detail),
            code = message.summary,
          })
        end
      end

      return diagnostics
    end,
  }
end

return M
