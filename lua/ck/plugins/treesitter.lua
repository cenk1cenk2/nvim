-- https://github.com/nvim-treesitter/nvim-treesitter
local M = {}

M.name = "nvim-treesitter/nvim-treesitter"

-- local log = require("ck.log")

M.parsers_dir = join_paths(get_data_dir(), "parsers")

function M.config()
  require("ck.setup").define_plugin(M.name, true, {
    plugin = function()
      ---@type Plugin
      return {
        "nvim-treesitter/nvim-treesitter",
        build = ":TSUpdate",
        branch = "main", -- Changed from "master" to "main"
        event = { "BufReadPre", "BufNewFile", "BufNew" },
        cmd = { "TSInstall", "TSUninstall", "TSUpdate" },
        dependencies = {
          {
            "windwp/nvim-ts-autotag",
            dependencies = { "nvim-treesitter/nvim-treesitter" },
            event = { "BufReadPost", "BufNewFile", "BufNew" },
          },
        },
      }
    end,
    configure = function(_, fn)
      local lualine = require("ck.plugins.lualine-nvim")
      fn.setup_callback(lualine.name, function(c)
        table.insert(c.sections.y, {
          priority = 1000,
          function()
            return nvim.ui.icons.ui.Tree
          end,
          color = function()
            local buf = vim.api.nvim_get_current_buf()
            local ok, parser = pcall(vim.treesitter.get_parser, buf)

            return {
              fg = ok and parser and nvim.ui.colors.green[300] or nvim.ui.colors.red[300],
              bg = nvim.ui.colors.bg[300],
            }
          end,
          cond = lualine.conditions.hide_in_width,
        })

        return c
      end)
    end,
    setup = function()
      vim.opt.runtimepath:prepend(M.parsers_dir)

      -- Main branch uses a simplified setup
      return {
        install_dir = M.parsers_dir,
      }
    end,
    on_setup = function(c)
      require("nvim-treesitter").setup(c)

      -- template queries inject the filetype under the template extension, `foo.yaml.j2` gets yaml
      vim.treesitter.query.add_directive("inject-underlying-filetype!", function(_, _, source, _, metadata)
        local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(source), ":r")
        -- shell detection returns nothing while `did_filetype()` is set, which holds during the first parse
        local ft = vim.filetype.match({ filename = name }) or vim.fn.fnamemodify(name, ":e")
        local lang = ft ~= "" and vim.treesitter.language.get_lang(ft)

        if lang and vim.treesitter.language.add(lang) then
          metadata["injection.language"] = lang
        end
      end, { force = true })

      -- has to be registered before installing, since `install()` drops the parser table and reads it back through this event
      if next(nvim.treesitter.custom_parsers) then
        vim.api.nvim_create_autocmd("User", {
          pattern = "TSUpdate",
          callback = function()
            local parser_config = require("nvim-treesitter.parsers")
            for key, value in pairs(nvim.treesitter.custom_parsers) do
              parser_config[key] = vim.tbl_extend("force", value, {
                tier = 2, -- Important: tier 2 for custom parsers (unstable)
              })
            end
          end,
        })
      end

      local installed = require("nvim-treesitter.config").get_installed("parsers")
      local not_installed = vim.tbl_filter(function(parser)
        return not vim.tbl_contains(installed, parser)
      end, nvim.treesitter.parsers)

      if #not_installed > 0 then
        local task = require("nvim-treesitter").install(not_installed, { summary = false })
        if is_headless() then
          M.install_task = task
        end
      end
    end,
    on_done = function()
      for parser, filetypes in pairs(nvim.treesitter.ft_parsers) do
        vim.treesitter.language.register(parser, filetypes)
      end

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("_treesitter", { clear = true }),
        pattern = "*",
        callback = function(event)
          local bufnr = event.buf
          local ft = event.match

          -- skip if treesitter is not available for this filetype
          if ft == "" then
            return
          end

          -- Get the mapped language for this filetype
          local lang = vim.treesitter.language.get_lang(ft)

          -- Enable syntax highlighting with the correct language
          if not lang or not pcall(vim.treesitter.start, bufnr, lang) then
            return
          end

          vim.bo[bufnr].indentexpr = function()
            return require("nvim-treesitter").indentexpr()
          end

          for _, win in ipairs(vim.fn.win_findbuf(bufnr)) do
            vim.wo[win][0].foldmethod = "expr"
            vim.wo[win][0].foldexpr = function()
              return vim.treesitter.foldexpr()
            end
          end
        end,
      })
    end,
    keymaps = function()
      return {
        {
          "<S-CR>",
          function()
            require("vim.treesitter._select").select_parent(vim.v.count1)
          end,
          desc = "start/grow treesitter selection",
          mode = { "n", "v" },
        },
        {
          "<CR>",
          function()
            require("vim.treesitter._select").select_parent(vim.v.count1)
          end,
          desc = "grow treesitter selection",
          mode = { "v", "o" },
        },
        {
          "<BS>",
          function()
            require("vim.treesitter._select").select_child(vim.v.count1)
          end,
          desc = "shrink treesitter selection",
          mode = { "v", "o" },
        },
      }
    end,
    wk = function(_, categories, fn)
      ---@type WKMappings
      return {
        {
          fn.wk_keystroke({ categories.TREESITTER, "i" }),
          function()
            vim.cmd([[TSConfigInfo]])
          end,
          desc = "treesitter info",
        },
        {
          fn.wk_keystroke({ categories.TREESITTER, "k" }),
          function()
            vim.cmd([[Inspect]])
          end,
          desc = "inspect node",
        },
        {
          fn.wk_keystroke({ categories.TREESITTER, "K" }),
          function()
            vim.cmd([[InspectTree]])
          end,
          desc = "inspect tree",
        },
        {
          fn.wk_keystroke({ categories.TREESITTER, "u" }),
          function()
            vim.cmd([[TSUpdate]])
          end,
          desc = "update installed treesitter packages",
        },
        {
          fn.wk_keystroke({ categories.TREESITTER, "X" }),
          function()
            vim.cmd([[TSUninstall all]])
          end,
          desc = "uninstall all treesitter packages",
        },
        {
          fn.wk_keystroke({ categories.TREESITTER, "R" }),
          function()
            local installed = require("nvim-treesitter.config").get_installed("parsers")
            for _, parser in ipairs(installed) do
              vim.cmd(("TSInstall! %s"):format(parser))
            end
          end,
          desc = "reinstall all treesitter packages",
        },
      }
    end,
    toggles = function(_, categories, fn)
      ---@type WKToggleMappings
      return {
        {
          fn.wk_keystroke({ categories.TREESITTER, "t" }),
          function()
            return require("snacks").toggle.treesitter()
          end,
          desc = "treesitter",
        },
      }
    end,
  })
end

return M
