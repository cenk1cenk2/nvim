-- https://github.com/folke/noice.nvim
local M = {}

M.name = "folke/noice.nvim"

function M.config()
  require("ck.setup").define_plugin(M.name, true, {
    plugin = function()
      ---@type Plugin
      return {
        "folke/noice.nvim",
        dependencies = {
          "MunifTanjim/nui.nvim",
        },
        event = "UIEnter",
      }
    end,
    configure = function(_, fn)
      fn.add_disabled_filetypes({
        "cmdline_popup",
        "noice",
      })

      -- fn.setup_callback(require("ck.plugins.edgy-nvim").name, function(c)
      --   vim.list_extend(c.bottom, {
      --     {
      --       ft = "noice",
      --       title = "Noice",
      --       size = { height = 35 },
      --     },
      --   })
      --
      --   return c
      -- end)

      fn.setup_callback(require("ck.plugins.lualine-nvim").name, function(c)
        table.insert(c.sections.c, {
          priority = 100,
          function()
            return require("noice").api.status.message.get_hl()
          end,
          cond = function()
            return is_loaded("noice") and require("noice").api.status.message.has()
          end,
        })

        table.insert(c.sections.x, {
          priority = 300,
          function()
            return require("noice").api.status.mode.get()
          end,
          color = { fg = nvim.ui.colors.yellow[600] },
          cond = function()
            return is_loaded("noice") and require("noice").api.status.mode.has()
          end,
        })

        table.insert(c.sections.x, {
          priority = 400,
          function()
            return require("noice").api.statusline.command.get()
          end,
          color = { fg = nvim.ui.colors.blue[600] },
          cond = function()
            return is_loaded("noice") and require("noice").api.statusline.command.has()
          end,
        })

        return c
      end)
    end,
    setup = function()
      ---@type NoiceConfig
      return {
        presets = {
          bottom_search = false, -- use a classic bottom cmdline for search
          command_palette = false, -- position the cmdline and popupmenu together
          long_message_to_split = true, -- long messages will be sent to a split
          inc_rename = false, -- enables an input dialog for inc-rename.nvim
          lsp_doc_border = false, -- add a border to hover docs and signature help
        },
        cmdline = {
          ---@type table<string, CmdlineFormat>
          format = {
            -- conceal: (default=true) This will hide the text in the cmdline that matches the pattern.
            -- view: (default is cmdline view)
            -- opts: any options passed to the view
            -- icon_hl_group: optional hl_group for the icon
            cmdline = { pattern = "^:", icon = nvim.ui.icons.ui.Command },
            search_down = { kind = "search", pattern = "^/", icon = ("%s %s"):format(nvim.ui.icons.ui.Search, nvim.ui.icons.ui.DoubleChevronDown), lang = "regex" },
            search_up = { kind = "search", pattern = "^%?", icon = ("%s %s"):format(nvim.ui.icons.ui.Search, nvim.ui.icons.ui.DoubleChevronUp), lang = "regex" },
            shell = { pattern = "^:%s*!", icon = "$", lang = "bash" },
            read = { pattern = "^:%s*r!", icon = "$", lang = "bash" },
            -- lua = false, -- to disable a format, set to `false`
            lua = { pattern = "^:%s*lua%s+", icon = "", lang = "lua" },
            help = { pattern = "^:%s*he?l?p?%s+", icon = nvim.ui.icons.ui.CircleQuestion },
            -- input = {}, -- Used by input()
          },
        },
        messages = {
          view_search = false, -- view for search count messages. Set to `false` to disable
        },
        notify = {
          -- Noice can be used as `vim.notify` so you can route any notification like other messages
          -- Notification messages have their level and other properties set.
          -- event is always "notify" and kind can be any log level as a string
          -- The default routes will forward notifications to nvim-notify
          -- Benefit of using Noice for this is the routing and consistent history view
          enabled = true,
          view = "notify",
        },
        popupmenu = {
          backend = "cmp", -- backend to use to show regular cmdline completions
        },
        routes = {
          {
            filter = {
              event = "msg_show",
              kind = { "search_count" },
            },
            opts = { skip = true },
          },
          {
            filter = {
              event = "msg_show",
              kind = "",
              -- find = "written",
            },
            opts = { skip = true },
          },
          {
            view = "notify",
            filter = {
              event = "msg_show",
              kind = { "echomsg" },
            },
            opts = { skip = true },
          },
          {
            view = "notify",
            filter = {
              event = "noice",
              kind = { "stats", "debug" },
            },
            opts = { replace = true },
          },
        },
        views = {
          split = {
            backend = "split",
            enter = true,
            relative = "editor",
            position = "bottom",
            size = "40%",
            close = {
              keys = { "q", "<esc>" },
            },
            win_options = {
              winhighlight = { Normal = "NoiceSplit", FloatBorder = "NoiceSplitBorder" },
              wrap = true,
            },
          },
          cmdline_popup = {
            border = {
              style = nvim.ui.border,
              padding = { 0, 1 },
            },
            filter_options = {},
            win_options = {
              winhighlight = { Normal = "NormalFloat", FloatBorder = "FloatBorder" },
            },
          },
          mini = {
            backend = "mini",
            relative = "editor",
            align = "message-left",
            timeout = 1500,
            -- reverse = true,
            -- position = {
            --   col = "50%",
            --   row = "97%",
            -- },
            reverse = true,
            position = {
              row = -2,
              col = -2,
            },
            border = {
              style = nvim.ui.border,
            },
            win_options = {
              winblend = 30,
              winhighlight = {
                Normal = "NoiceMini",
                IncSearch = "",
                Search = "",
              },
            },
          },
          confirm = {
            backend = "popup",
            relative = "editor",
            align = "center",
            position = {
              col = "50%",
              row = "50%",
            },
            border = {
              style = nvim.ui.border,
              padding = { 0, 1 },
              text = {
                top = " Confirm ",
              },
            },
            win_options = {
              winhighlight = {
                Normal = "NoiceConfirm",
                FloatBorder = "NoiceConfirmBorder",
              },
            },
          },
          popup = {
            backend = "popup",
            close = {
              events = { "BufLeave" },
              keys = { "q" },
            },
            border = {
              style = nvim.ui.border,
            },
            position = {
              row = "50%",
              col = "50%",
            },
            size = {
              width = nvim.ui.dimensions.float_pct("lg"),
              height = nvim.ui.dimensions.float_pct("md"),
            },
            win_options = {
              winhighlight = { Normal = "NoicePopup", FloatBorder = "NoicePopupBorder" },
            },
          },
          virtualtext = {
            backend = "virtualtext",
            format = { "{message}" },
            hl_group = "NoiceVirtualText",
          },
          hover = {
            view = "popup",
            relative = "cursor",
            border = {
              style = nvim.ui.border,
              padding = { 0, 0 },
            },
            position = { row = 2, col = 0 },
            win_options = {
              wrap = true,
              linebreak = true,
            },
          },
        },
        lsp = {
          progress = {
            enabled = true,
          },
          override = {
            -- override the default lsp markdown formatter with Noice
            ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
            -- override the lsp markdown formatter with Noice
            ["vim.lsp.util.stylize_markdown"] = true,
            -- override cmp documentation with Noice (needs the other options to work)
            ["cmp.entry.get_documentation"] = false,
          },
          hover = {
            enabled = true,
          },
          signature = {
            enabled = false,
            auto_open = {
              enabled = true,
              throttle = 100, -- Debounce lsp signature help request by 50ms
            },
          },
          -- defaults for hover and signature help
          documentation = {
            opts = {
              border = {
                style = nvim.ui.border,
                padding = { 0, 0 },
              },
            },
          },
        },
        smart_move = {
          -- noice tries to move out of the way of existing floating windows.
          enabled = true, -- you can disable this behaviour here
          -- add any filetypes here, that shouldn't trigger smart move.
          excluded_filetypes = { "cmp_menu", "cmp_docs", "notify" },
        },
      }
    end,
    on_setup = function(c)
      require("noice").setup(c)
      vim.o.cmdheight = M.cmdheight
    end,
    on_done = function(config)
      -- require("telescope").load_extension("noice")

      -- HACK: https://github.com/folke/noice.nvim/issues/1178
      local monkey_patch = function()
        local m = require("noice.ui.cmdline")
        local State = require("noice.ui.state")
        local Manager = require("noice.message.manager")

        m.message_in = false

        local original_show = m.on_show

        ---@diagnostic disable-next-line: duplicate-set-field
        m.on_show = function(event, content, pos, firstc, prompt, indent, level)
          m.message_in = true

          if m.confirm_message and State.skip(event, content, pos, firstc, prompt, indent, level) then
            return
          end

          if m.confirm_message then
            m.skipped = true
            local message = m.confirm_message --[[@as NoiceMessage]]
            message:append(prompt)
            Manager.add(message)
            m._on_hide = function()
              vim.schedule(function()
                Manager.remove(message)
                State.clear(event)
                State.clear(message.event)
                m.confirm_message = nil
                m.skipped = false
              end)
            end
            return
          end

          original_show(event, content, pos, firstc, prompt, indent, level)
        end

        local original_hide = m.on_hide
        ---@diagnostic disable-next-line: duplicate-set-field
        m.on_hide = function(_, level)
          m.message_in = false
          if m._on_hide then
            vim.defer_fn(function()
              if not m.message_in then
                m._on_hide()
                m._on_hide = nil
              end
            end, 10)

            return
          end
          original_hide(_, level)
        end
      end

      monkey_patch()
    end,
    wk = function(_, categories, fn)
      ---@type WKMappings
      return {
        {
          fn.wk_keystroke({ "M" }),
          function()
            vim.cmd([[Noice all]])
          end,
          desc = "messages [noice]",
        },
      }
    end,
    toggles = function(_, categories, fn)
      ---@type WKToggleMappings
      return {
        {
          fn.wk_keystroke({ categories.NEOVIM, "N" }),
          function()
            return require("snacks").toggle.new({
              name = "noice",
              get = function()
                return require("noice.config").is_running()
              end,
              set = function(state)
                if state then
                  require("noice").enable()
                else
                  require("noice").disable()
                end
              end,
            })
          end,
          desc = "noice",
        },
      }
    end,
    autocmds = function()
      ---@type Autocmds
      return {
        -- require("ck.modules.autocmds").set_view_buffer({ "noice" }),
        {
          event = "SafeState",
          group = "_noice_cmdheight",
          callback = function()
            M.restore_cmdheight()
          end,
        },
      }
    end,
  })
end

-- noice renders messages in its own popups, so the builtin message area stays at
-- zero rows.
M.cmdheight = 0

-- A message taller than the message area makes Neovim grow it, and at zero rows
-- it never shrinks back -- the command area keeps every row it took and the
-- windows get squeezed into whatever is left. Put it back as soon as Neovim is
-- idle again.
function M.restore_cmdheight()
  if vim.o.cmdheight ~= M.cmdheight then
    vim.o.cmdheight = M.cmdheight
  end
end

return M
