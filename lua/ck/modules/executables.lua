local log = require("ck.log")
local job = require("ck.utils.job")
local utils = require("ck.utils")

local M = {}

---@return string[]
function M.get_selection()
  local bufnr = vim.api.nvim_get_current_buf()

  return utils.get_visual_selection() or vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
end

---@param lines string[]
---@param opts CommandJob
function M.run_buffer_command(lines, opts)
  local bufnr = vim.api.nvim_get_current_buf()

  return job.run(vim.tbl_extend("force", opts, {
    stdin = lines,
    on_success = function(output)
      log:info("Ran command: %s", opts.command)

      vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, output)
    end,
  }))
end

---@param opts CommandJob
---@param lines? string[]
function M.run_clipboard_command(opts, lines)
  return job.run(vim.tbl_extend("force", opts, {
    stdin = lines,
    on_success = function(output)
      log:info("Copied result of command to clipboard: %s", opts.command)
      vim.fn.setreg(vim.v.register or nvim.system_register, output)
    end,
  }))
end

function M.run_genpass()
  local shada = require("ck.modules.shada")
  local store_key = "RUN_GENPASS_ARGS"
  local stored_value = shada.get(store_key)

  vim.ui.input({
    prompt = "Genpass arguments:",
    highlight = utils.treesitter_highlight("bash"),
    default = stored_value,
    completion = require("ck.modules.completion").flags_for("genpass"),
  }, function(arguments)
    shada.set(store_key, arguments)

    M.run_clipboard_command({
      command = "genpass",
      args = vim.split(arguments or {}, " "),
    })
  end)
end

function M.set_env()
  local store_key = "SET_ENV_VAR"
  local shada = require("ck.modules.shada")
  local stored_value = shada.get(store_key)

  vim.ui.input({
    prompt = "Environment Variable:",
    default = stored_value,
    completion = "environment",
  }, function(env)
    if env == nil then
      log:warn("Nothing to do.")

      return
    end

    shada.set(store_key, env)

    vim.ui.input({
      prompt = "Value:",
      default = vim.env[env],
      completion = "file",
    }, function(val)
      if val == nil then
        log:warn("Nothing to do.")

        return
      end

      vim.env[env] = vim.fn.expand(tostring(val))
    end)
  end)
end

function M.set_kubeconfig()
  local store_key = "KUBECONFIG"
  local shada = require("ck.modules.shada")
  local stored_value = shada.get(store_key)

  vim.ui.input({
    prompt = "Kubeconfig file:",
    default = stored_value,
    completion = "file",
  }, function(arguments)
    if arguments == nil then
      log:warn("Nothing to do.")

      return
    end

    local kubeconfig = vim.fn.expand(arguments)

    if not is_file(kubeconfig) then
      log:warn("Kubeconfig file not found: %s", kubeconfig)

      return
    end

    shada.set(store_key, arguments)

    vim.env["KUBECONFIG"] = kubeconfig
  end)
end

function M.set_kubecontext()
  local stdout, code = job
    .run({
      command = "kubectl",
      timeout = 3000,
      args = { "config", "get-contexts", "-o", "name" },
      env = {
        PATH = ("%s:%s"):format(vim.fn.expand("~/.local/share/mise/shims"), vim.env["PATH"]),
      },
    })
    :wait()

  if code > 0 then
    error("Can not fetch availabe Kubernetes contexts.")
  end

  vim.ui.select(stdout, { prompt = "Select Kubernetes context:" }, function(context)
    if not context then
      return
    end

    job.run({
      command = "kubectx",
      args = { context },
      env = {
        PATH = ("%s:%s"):format(vim.fn.expand("~/.local/share/mise/shims"), vim.env["PATH"]),
      },
      on_success = function()
        log:info("Kubernetes context has been set: %s", context)
      end,
    })
  end)
end

function M.setup()
  require("ck.setup").init({
    wk = function(_, categories, fn)
      ---@type WKMappings
      return {
        {
          fn.wk_keystroke({ categories.RUN, "d" }),
          function()
            local lines = M.get_selection()
            local cb = function(item)
              if item == nil then
                log:warn("Nothing to do.")

                return
              end

              if type(item.cb) == "function" then
                item.cb(lines, item)

                return
              end

              M.run_clipboard_command(item, lines)
            end

            vim.ui.select({
              {
                command = "ansible-vault",
                args = { "decrypt" },
                cb = function(l, i)
                  return M.run_buffer_command(l, i)
                end,
              },
              { command = "sttr", args = { "ascii85-decode" } },
              { command = "sttr", args = { "base32-decode" } },
              { command = "sttr", args = { "base64-decode" } },
              { command = "sttr", args = { "base64url-decode" } },
              { command = "sttr", args = { "hex-decode" } },
              { command = "sttr", args = { "html-decode" } },
              { command = "sttr", args = { "json-unescape" } },
              { command = "sttr", args = { "url-decode" } },
              { command = "sttr", args = { "zeropad" } },
            }, {
              prompt = "decrypt",
              format_item = function(item)
                return ("%s %s"):format(item.command, table.concat(item.args, " "))
              end,
            }, function(item)
              cb(item)
            end)
          end,
          desc = "decode",
          mode = { "n", "v" },
        },
        {
          fn.wk_keystroke({ categories.RUN, "D" }),
          function()
            local lines = M.get_selection()
            local cb = function(item)
              if item == nil then
                log:warn("Nothing to do.")

                return
              end

              if type(item.cb) == "function" then
                item.cb(lines, item)

                return
              end

              M.run_clipboard_command(item, lines)
            end

            vim.ui.select({
              {
                command = "ansible-vault",
                args = { "encrypt" },
                cb = function(l, i)
                  M.run_buffer_command(l, i)
                end,
              },
              { command = "sttr", args = { "ascii85-encode" } },
              { command = "sttr", args = { "base32-encode" } },
              { command = "sttr", args = { "base64-encode" } },
              { command = "sttr", args = { "base64url-encode" } },
              { command = "sttr", args = { "hex-encode" } },
              { command = "sttr", args = { "html-encode" } },
              { command = "sttr", args = { "url-encode" } },

              { command = "sttr", args = { "bcrypt" } },
              { command = "sttr", args = { "count-chars" } },
              { command = "sttr", args = { "count-lines" } },
              { command = "sttr", args = { "count-words" } },
              { command = "sttr", args = { "escape-quotes" } },
              { command = "sttr", args = { "extract-emails" } },
              { command = "sttr", args = { "extract-ip" } },
              { command = "sttr", args = { "extract-url" } },
              { command = "sttr", args = { "hex-rgb" } },
              { command = "sttr", args = { "json" } },
              { command = "sttr", args = { "json-escape" } },
              { command = "sttr", args = { "json-msgpack" } },
              { command = "sttr", args = { "json-yaml" } },
              { command = "sttr", args = { "markdown-html" } },
              { command = "sttr", args = { "md5" } },
              { command = "sttr", args = { "morse-encode" } },
              { command = "sttr", args = { "msgpack-json" } },
              { command = "sttr", args = { "remove-newlines" } },
              { command = "sttr", args = { "remove-spaces" } },
              { command = "sttr", args = { "reverse" } },
              { command = "sttr", args = { "reverse-lines" } },
              { command = "sttr", args = { "rot13" } },
              { command = "sttr", args = { "sha1" } },
              { command = "sttr", args = { "sha224" } },
              { command = "sttr", args = { "sha256" } },
              { command = "sttr", args = { "sha384" } },
              { command = "sttr", args = { "sha512" } },
              { command = "sttr", args = { "slug" } },
              { command = "sttr", args = { "unique-lines" } },
              { command = "sttr", args = { "yaml-json" } },
            }, {
              prompt = "encode",
              format_item = function(item)
                return ("%s %s"):format(item.command, table.concat(item.args, " "))
              end,
            }, function(item)
              cb(item)
            end)
          end,
          desc = "encode",
          mode = { "n", "v" },
        },
        {
          fn.wk_keystroke({ categories.RUN, "e" }),
          function()
            M.set_env()
          end,
          desc = "set environment variable",
        },
        {
          fn.wk_keystroke({ categories.RUN, "g" }),
          function()
            M.run_genpass()
          end,
          desc = "run genpass",
        },
        {
          fn.wk_keystroke({ categories.RUN, "k" }),
          function()
            M.set_kubecontext()
          end,
          desc = "set kubecontext",
        },
        {
          fn.wk_keystroke({ categories.RUN, "K" }),
          function()
            M.set_kubeconfig()
          end,
          desc = "set kubeconfig",
        },
      }
    end,
  })
end

return M
