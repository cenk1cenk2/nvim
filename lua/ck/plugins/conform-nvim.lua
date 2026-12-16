-- https://github.com/stevearc/conform.nvim
local M = {}
local tools = require("ck.lsp.tools")

M.name = "stevearc/conform.nvim"

local METHOD = tools.METHODS.FORMATTER

function M.config()
  require("ck.setup").define_plugin(M.name, true, {
    plugin = function()
      ---@type Plugin
      return {
        "stevearc/conform.nvim",
        event = { "BufReadPost", "BufNewFile", "BufNew" },
      }
    end,
    setup = function()
      M.extend_tools()
      M.register()

      ---@type conform.setupOpts
      return {
        default_format_opts = {
          lsp_format = nvim.lsp.tools.format.lsp_format,
        },

        -- Map of filetype to formatters
        formatters_by_ft = tools.read(METHOD),
        -- If this is set, Conform will run the formatter on save.
        -- It will pass the table to conform.format().
        -- This can also be a function that returns the table.
        format_on_save = nil,
        -- If this is set, Conform will run the formatter asynchronously after save.
        -- It will pass the table to conform.format().
        -- This can also be a function that returns the table.
        -- format_after_save = function(bufnr)
        --   return {
        --   }
        -- end,
        -- Set the log level. Use `:ConformInfo` to see the location of the log file.
        log_level = vim.log.levels.ERROR,
        -- Conform will notify you when a formatter errors
        notify_on_error = true,
      }
    end,
    on_setup = function(c)
      require("conform").setup(c)
    end,
    on_done = function()
      table.insert(nvim.lsp.buffer_options, function(_, bufnr)
        vim.bo[bufnr].formatexpr = function()
          return require("conform").formatexpr()
        end
      end)

      ---@type ToolListFn
      nvim.lsp.tools.list_registered.formatters = function(bufnr)
        local registered = vim.tbl_extend("force", {
          lsp_format = nvim.lsp.tools.format.lsp_format,
        }, require("ck.lsp.tools").list_registered(require("ck.lsp.tools").METHODS.FORMATTER, bufnr))

        local formatters = {}

        if registered.lsp_format ~= "prefer" then
          for key, value in ipairs(registered) do
            if type(key) == "number" then
              table.insert(formatters, value)
            end
          end
        end

        if registered.lsp_format ~= "never" and not (registered.lsp_format == "fallback" and #formatters > 0) then
          local lsp = vim.lsp.get_clients({ bufnr = bufnr, method = "textDocument/formatting" })

          if registered.lsp_format == "first" then
            formatters = vim.list_extend(
              vim.tbl_map(function(client)
                return ("%s [lsp]"):format(client.name)
              end, lsp),
              formatters
            )
          else
            formatters = vim.list_extend(
              formatters,
              vim.tbl_map(function(client)
                return ("%s [lsp]"):format(client.name)
              end, lsp)
            )
          end
        end

        formatters = vim.tbl_filter(function(formatter)
          if type(formatter) == "string" and vim.list_contains(M.default_formatters, formatter) then
            return false
          elseif type(formatter) == "table" and formatter.name and vim.list_contains(M.default_formatters, formatter.name) then
            return false
          end

          return true
        end, formatters)

        return formatters
      end

      ---@param opts? conform.FormatOpts
      ---@diagnostic disable-next-line: duplicate-set-field
      nvim.lsp.fn.format = function(opts)
        return require("conform").format(vim.tbl_extend(
          "force",
          ---@type conform.FormatOpts
          {
            bufnr = vim.api.nvim_get_current_buf(),
            timeout_ms = nvim.lsp.tools.format.timeout,
            filter = nvim.lsp.tools.format.filter,
            undojoin = true,
          },
          opts or {}
        ))
      end
    end,
    autocmds = function()
      return {
        require("ck.modules.autocmds").on_lspattach(function(bufnr)
          return {
            wk = function(_, categories, fn)
              ---@type WKMappings
              return {
                {
                  fn.wk_keystroke({ categories.LSP, categories.LOGS, "f" }),
                  function()
                    vim.cmd([[ConformInfo]])
                  end,
                  desc = "formatter logs",
                  buffer = bufnr,
                },
              }
            end,
          }
        end),
      }
    end,
  })
end

M.default_formatters = {
  "trim_whitespace",
  "trim_newlines",
  "trim_multiple_newlines",
}

function M.register()
  tools.register(METHOD, { "trim_whitespace", "trim_newlines", "trim_multiple_newlines" }, {
    "*",
    "!diff",
  })

  tools.register(METHOD, "injected", {
    "hurl",
    "markdown",
    "gotmpl",
  })

  tools.register(
    METHOD,
    ---@type conform.FormatOpts
    {
      lsp_format = "last",
    },
    {
      "javascript",
      "typescript",
      "javascriptreact",
      "typescriptreact",
      "vue",
      "svelte",
    }
  )

  tools.register(
    METHOD,
    ---@type conform.FormatOpts
    {
      lsp_format = "first",
      "pint",
    },
    {
      "php",
    }
  )

  tools.register(METHOD, "prettierd", {
    "javascript",
    "typescript",
    "javascriptreact",
    "typescriptreact",
    "vue",
    "svelte",
    "yaml",
    "yaml.ansible",
    "yaml.compose",
    "yaml.gitlab-ci",
    "yaml.helm-values",
    "json",
    "jsonc",
    "html",
    "htmldjango",
    "scss",
    "css",
    "markdown",
    "graphql",
    -- "helm",
    -- "xml",
  })

  -- lsp_utils.register(METHOD, "eslint_d", {
  --   "javascript",
  --   "typescript",
  --   "javascriptreact",
  --   "typescriptreact",
  --   "vue",
  --   "svelte",
  -- })

  tools.register(METHOD, "stylua", { "lua" })

  -- tools.register(METHOD, { "golines", "goimports" }, {
  --   "go",
  -- })

  tools.register(METHOD, { "golangci-lint" }, { "go" })

  tools.register(METHOD, "sqruff", { "sql", "mysql", "plsql" })
  -- tools.register(METHOD, "prettierd", { "sql", "mysql", "plsql" })

  tools.register(METHOD, "shfmt", { "sh", "bash" })
  -- lsp_utils.register(METHOD, "beautysh", {
  --   "sh",
  --   "bash",
  --   "zsh",
  -- })

  -- lsp_utils.register(METHOD, "terraform_fmt", {
  --   "terraform",
  --   "tfvars",
  -- })
end

function M.extend_tools()
  local conform = require("conform")

  conform.formatters["prettierd"] = vim.tbl_deep_extend("force", require("conform.formatters.prettierd"), {
    env = {
      ["PRETTIERD_DEFAULT_CONFIG"] = vim.fn.expand("~/.config/nvim/utils/linter-config/.prettierrc.mjs"),
    },
  })

  conform.formatters["markdown-toc"] = vim.tbl_deep_extend("force", require("conform.formatters.markdown-toc"), {
    prepend_args = { "--bullets='-'" },
  })

  conform.formatters["golines"] = vim.tbl_deep_extend("force", require("conform.formatters.golines"), {
    prepend_args = { "-m", "180" },
  })

  conform.formatters["trim_multiple_newlines"] = {
    meta = {
      url = "https://www.gnu.org/software/gawk/manual/gawk.html",
      description = "Trim multiple new lines with awk.",
    },
    command = "awk",
    args = function(_, ctx)
      return {
        "-v",
        ("max=%d"):format(vim.bo[ctx.buf].filetype == "python" and 2 or 1),
        "!NF {if (++n <= max) print; next}; {n=0;print}",
      }
    end,
  }
end

return M
