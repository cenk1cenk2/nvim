-- https://github.com/cenk1cenk2/tmux-toggle-popup.nvim
local M = {}

M.name = "cenk1cenk2/tmux-toggle-popup.nvim"

local log = require("ck.log")

function M.config()
  require("ck.setup").define_plugin(M.name, nvim.terminal.provider == "tmux-toggle-popup", {
    plugin = function()
      ---@type Plugin
      return {
        "cenk1cenk2/tmux-toggle-popup.nvim",
        -- dir = "~/development/tmux-toggle-popup.nvim",
      }
    end,
    setup = function()
      ---@type tmux-toggle-popup.Config
      return {
        -- log_level = vim.log.levels.DEBUG,
        log_level = require("ck.log"):to_nvim_level(),
        -- matches @popup-socket-name in tmux.conf
        socket_name = "popup",
        inherit_vim_env = false,
        inherit_env = true,
        -- terminal overlay: near-fullscreen, larger on small screens (see nvim.ui.dimensions.overlay).
        width = function(columns)
          return math.floor(columns * nvim.ui.dimensions.overlay("width"))
        end,
        height = function(lines)
          return math.floor(lines * nvim.ui.dimensions.overlay("height"))
        end,
        env = function()
          local all = vim.fn.environ()
          local env = {}
          for _, k in pairs({
            "VISUAL",
            "EDITOR",
            "GIT_EDITOR",
            "EDITOR_BLOCK",
            "KUBECONFIG",
            "KUBECONFIG_FILE",
            "AWS_REGION",
            "AWS_DEFAULT_REGION",
            "AWS_PROFILE",
          }) do
            env[k] = all[k]
          end

          return env
        end,
        on_init = {
          "set exit-empty on",
          "set -g status on",
        },
        toggle = {
          key = "-n F1",
          mode = "force-close",
        },
      }
    end,
    on_setup = function(c)
      require("tmux-toggle-popup").setup(c)
    end,
    keymaps = function()
      if require("ck.modules.terminal").provider() ~= "tmux-toggle-popup" then
        return {}
      end

      ---@type nil|tmux-toggle-popup.Session
      local buffer_terminal = nil

      ---@type KeymapMappings
      return {
        {
          "<F1>",
          function()
            require("tmux-toggle-popup").open({
              name = "nvim",
            })
          end,
          desc = "toggle tmux popup",
        },
        {
          "<F5>",
          function()
            if buffer_terminal then
              if require("tmux-toggle-popup.api").has_session(buffer_terminal) then
                log:info("Reusing existing buffer terminal: %s", buffer_terminal.name)
              else
                log:warn("No buffer terminal exists: %s", buffer_terminal.name)
                buffer_terminal = nil
              end
            end

            if not buffer_terminal then
              local dir = require("ck.utils.fs").get_buffer_dirpath()

              buffer_terminal = {
                name = dir,
                flags = {
                  start_directory = dir,
                },
              }
            end

            M.create_terminal(buffer_terminal)
          end,
          desc = "create buffer terminal",
        },
      }
    end,
    wk = function(_, categories, fn)
      if require("ck.modules.terminal").provider() ~= "tmux-toggle-popup" then
        return {}
      end

      ---@type WKMappings
      return {
        {
          fn.wk_keystroke({ categories.TERMINAL, "s" }),
          function()
            require("tmux-toggle-popup").save()
          end,
          desc = "save session for main terminal",
        },
        {
          fn.wk_keystroke({ categories.TERMINAL, "S" }),
          function()
            require("tmux-toggle-popup").save_all()
          end,
          desc = "save session for all terminals",
        },
        {
          fn.wk_keystroke({ categories.TERMINAL, "x" }),
          function()
            require("tmux-toggle-popup").kill()
          end,
          desc = "kill session for main terminal",
        },
        {
          fn.wk_keystroke({ categories.TERMINAL, "X" }),
          function()
            require("tmux-toggle-popup").kill_all()
          end,
          desc = "kill session for all terminals",
        },
      }
    end,
  })
end

---@param opts tmux-toggle-popup.Session
---@return tmux-toggle-popup.Session
function M.create_terminal(opts)
  return require("tmux-toggle-popup").open(vim.tbl_extend("keep", opts, { on_init = { "set status off" } }))
end

return M
