-- https://github.com/nvim-telescope/telescope.nvim
local M = {}

M.name = "nvim-telescope/telescope.nvim"

function M.config()
  require("ck.setup").define_plugin(M.name, true, {
    plugin = function()
      ---@type Plugin
      return {
        "nvim-telescope/telescope.nvim",
        dependencies = {
          "nvim-lua/plenary.nvim",
          {
            "nvim-telescope/telescope-fzf-native.nvim",
            build = { "make" },
          },
          {
            "tzachar/fuzzy.nvim",
          },
        },
        cmd = { "Telescope" },
      }
    end,
    configure = function(_, fn)
      fn.add_disabled_filetypes({
        "Telescope",
        "TelescopePrompt",
        "TelescopeResults",
      })

      ---@diagnostic disable-next-line: duplicate-set-field
      nvim.lsp.fn.document_symbols = function()
        require("telescope.builtin").lsp_document_symbols()
      end

      ---@diagnostic disable-next-line: duplicate-set-field
      nvim.lsp.fn.implementation = function()
        require("telescope.builtin").lsp_implementations()
      end

      ---@diagnostic disable-next-line: duplicate-set-field
      nvim.lsp.fn.incoming_calls = function()
        require("telescope.builtin").lsp_incoming_calls()
      end

      ---@diagnostic disable-next-line: duplicate-set-field
      nvim.lsp.fn.outgoing_calls = function()
        require("telescope.builtin").lsp_outgoing_calls()
      end

      ---@diagnostic disable-next-line: duplicate-set-field
      nvim.lsp.fn.references = function()
        require("telescope.builtin").lsp_references()
      end

      ---@diagnostic disable-next-line: duplicate-set-field
      nvim.lsp.fn.workspace_symbols = function()
        require("telescope.builtin").lsp_dynamic_workspace_symbols()
      end
    end,
    setup = function()
      local actions = require("telescope.actions")
      local previewers = require("telescope.previewers")
      local sorters = require("telescope.sorters")

      return {
        defaults = {
          vimgrep_arguments = M.default_rg_arguments,
          find_command = "rg",
          layout_config = {
            bottom_pane = {
              height = nvim.ui.dimensions.cells("height", "md"),
              preview_cutoff = 120,
              prompt_position = "top",
            },
            center = {
              height = nvim.ui.dimensions.float.sm,
              preview_cutoff = 40,
              prompt_position = "top",
              width = nvim.ui.dimensions.float.sm,
            },
            cursor = {
              height = nvim.ui.dimensions.float.xl,
              preview_cutoff = 40,
              width = nvim.ui.dimensions.float.lg,
            },
            horizontal = {
              preview_width = 0.55,
              mirror = true,
              width = nvim.ui.dimensions.float.xl,
              height = nvim.ui.dimensions.float.xl,
              prompt_position = "bottom",
            },
            vertical = {
              mirror = false,
              width = nvim.ui.dimensions.float.xl,
              height = nvim.ui.dimensions.float.xl,
              prompt_position = "bottom",
            },
          },
          file_ignore_patterns = {
            "**/yarn.lock",
            "**/node_modules/**",
            "**/package-lock.json",
            "**/.git",
            "**/LICENSE",
            "**/license",
          },
          mappings = {
            i = {
              ["<C-e>"] = actions.cycle_previewers_next,
              ["<C-r>"] = actions.cycle_previewers_prev,
              ["<C-n>"] = actions.move_selection_next,
              ["<C-p>"] = actions.move_selection_previous,
              ["<C-c>"] = actions.close,
              ["<C-j>"] = actions.cycle_history_next,
              ["<C-k>"] = actions.cycle_history_prev,
              ["<C-q>"] = actions.smart_send_to_qflist + actions.open_qflist,
              ["<M-q>"] = actions.send_selected_to_loclist + actions.open_loclist,
              ["<C-/>"] = actions.which_key,
              ["<CR>"] = actions.select_default,
              ["<C-Space>"] = actions.to_fuzzy_refine,
              ["<Tab>"] = actions.toggle_selection + actions.move_selection_worse,
              ["<S-Tab>"] = actions.toggle_selection + actions.move_selection_better,
            },
            n = {
              ["<C-n>"] = actions.move_selection_next,
              ["<C-p>"] = actions.move_selection_previous,
              ["<C-q>"] = actions.smart_send_to_qflist + actions.open_qflist,
              ["?"] = actions.which_key,
            },
          },
          initial_mode = "insert",
          selection_strategy = "reset",
          sorting_strategy = "descending",
          layout_strategy = "horizontal",
          path_display = {},
          winblend = nvim.ui.winblend,
          -- border = {},
          -- borderchars = { "─", "│", "─", "│", "┍", "┒", "┙", "┕" },
          color_devicons = true,
          use_less = true,
          set_env = { ["COLORTERM"] = "truecolor" }, -- default = nil,
          prompt_prefix = nvim.ui.icons.ui.Telescope .. " ",
          selection_caret = nvim.ui.icons.ui.Forward .. " ",
          entry_prefix = "  ",
          get_selection_window = function()
            local wins = vim.api.nvim_list_wins()
            table.insert(wins, 1, vim.api.nvim_get_current_win())
            for _, win in ipairs(wins) do
              local buf = vim.api.nvim_win_get_buf(win)
              if vim.bo[buf].buftype == "" then
                return win
              end
            end
            return 0
          end,
        },
        pickers = {
          -- Your special builtin config goes in here
          buffers = {
            sort_lastused = true,
            theme = "dropdown",
            previewer = true,
            layout_config = {
              width = nvim.ui.dimensions.float.sm,
              height = nvim.ui.dimensions.float.xs,
              prompt_position = "bottom",
            },
            mappings = {
              i = { ["<c-d>"] = "delete_buffer" },
              n = { ["<c-d>"] = require("telescope.actions").delete_buffer },
            },
          },
          find_files = {
            theme = "dropdown",
            hidden = true,
            find_command = { "fd", "--type=file", "--hidden", "--ignore-case", "--exclude", ".git/" },
            previewer = false,
            shorten_path = false,
            layout_config = {
              width = nvim.ui.dimensions.float.sm,
              height = nvim.ui.dimensions.float.xs,
              prompt_position = "bottom",
            },
          },
          oldfiles = {
            theme = "dropdown",
            layout_config = {
              width = nvim.ui.dimensions.float.sm,
              height = nvim.ui.dimensions.float.xs,
              prompt_position = "bottom",
            },
          },
          live_grep = {
            -- @usage don't include the filename in the search results
            only_sort_text = true,
          },
          grep_string = {
            -- @usage don't include the filename in the search results
            only_sort_text = true,
          },
          current_buffer_fuzzy_find = {
            layout_config = {
              prompt_position = "bottom",
            },
          },
        },
        extensions = {
          fzf = {
            fuzzy = true, -- false will only do exact matching
            override_generic_sorter = true, -- override the generic sorter
            override_file_sorter = true, -- override the file sorter
            case_mode = "smart_case", -- or "ignore_case" or "respect_case"
          },
        },
        file_previewer = previewers.vim_buffer_cat.new,
        grep_previewer = previewers.vim_buffer_vimgrep.new,
        qflist_previewer = previewers.vim_buffer_qflist.new,
        file_sorter = sorters.get_fuzzy_file,
        generic_sorter = sorters.get_generic_fuzzy_sorter,
      }
    end,
    on_setup = function(c)
      require("telescope").setup(c)
    end,
    on_done = function(_, fn)
      local telescope = require("telescope")

      local c = fn.get_setup(M.name)

      if c.extensions and c.extensions.fzf then
        telescope.load_extension("fzf")
      end
    end,
    wk = function(_, categories, fn)
      ---@type WKMappings
      return {
        {
          fn.wk_keystroke({ "p" }),
          function()
            M.find_project_files({
              prompt_title = "Find Files",
              no_ignore = false,
            })
          end,
          desc = "find file [project]",
          mode = { "n", "v" },
        },
        {
          fn.wk_keystroke({ "P" }),
          function()
            M.find_project_files({
              prompt_title = "Find Files [all]",
              no_ignore = true,
            })
          end,
          desc = "find file [all]",
          mode = { "n", "v" },
        },
        {
          fn.wk_keystroke({ "o" }),
          function()
            require("telescope.builtin").buffers({
              prompt_title = "Open Buffers",
            })
          end,
          desc = "open buffers",
          mode = { "n", "v" },
        },
        {
          fn.wk_keystroke({ "O" }),
          function()
            require("telescope.builtin").oldfiles({
              prompt_title = "Old Files",
            })
          end,
          desc = "search file history",
          mode = { "n", "v" },
        },
        {
          fn.wk_keystroke({ categories.FIND, ":" }),
          function()
            require("telescope.builtin").command_history()
          end,
          desc = "search command history",
          mode = { "n", "v" },
        },
        {
          fn.wk_keystroke({ categories.FIND, ";" }),
          function()
            require("telescope.builtin").commands()
          end,
          desc = "search available commands",
        },
        {
          fn.wk_keystroke({ categories.FIND, "F" }),
          function()
            require("telescope.builtin").builtin()
          end,
          desc = "telescope list builtin finders",
        },
        {
          fn.wk_keystroke({ categories.FIND, "j" }),
          function()
            require("telescope.builtin").jumplist()
          end,
          desc = "list jumps",
        },
        {
          fn.wk_keystroke({ categories.FIND, "." }),
          function()
            require("telescope.builtin").spell_suggest()
          end,
          desc = "search spell suggestions",
        },

        {
          fn.wk_keystroke({ categories.FIND, "q" }),
          function()
            require("telescope.builtin").quickfixhistory()
          end,
          desc = "quickfix history",
        },
        {
          fn.wk_keystroke({ categories.ACTIONS, "f" }),
          function()
            require("telescope.builtin").filetypes()
          end,
          desc = "select from filetypes",
        },
        {
          fn.wk_keystroke({ categories.GIT, "," }),
          function()
            require("telescope.builtin").git_status()
          end,
          desc = "git status",
        },
        {
          fn.wk_keystroke({ categories.GIT, "e" }),
          function()
            require("telescope.builtin").git_files()
          end,
          desc = "list git tracked files",
        },
        {
          fn.wk_keystroke({ categories.FIND, "k" }),
          function()
            require("telescope.builtin").keymaps()
          end,
          desc = "list keymaps",
        },

        -- searches

        {
          fn.wk_keystroke({ categories.FIND, "f" }),
          function()
            require("telescope.builtin").resume()
          end,
          desc = "resume last search",
        },
        {
          fn.wk_keystroke({ categories.FIND, "a" }),
          function()
            M.set_rg_arguments()
          end,
          desc = "set ripgrep arguments",
        },
        {
          fn.wk_keystroke({ categories.FIND, "A" }),
          function()
            M.set_fd_arguments()
          end,
          desc = "set fd arguments",
        },
        {
          fn.wk_keystroke({ categories.FIND, "b" }),
          function()
            M.rg_grep_buffer_fuzzy({
              prompt_title = "Find in Buffer with fuzzy",
            })
          end,
          desc = "grep fuzzy current buffer",
        },
        {
          fn.wk_keystroke({ categories.FIND, "B" }),
          function()
            M.rg_grep_buffer({
              prompt_title = "Find in Buffer",
            })
          end,
          desc = "grep current buffer",
        },
        {
          fn.wk_keystroke({ categories.FIND, "s" }),
          function()
            local dir = require("ck.utils.fs").get_buffer_dirpath()

            M.rg_string({
              prompt_title = ("Find with fixed-strings in: %s"):format(dir),
              cwd = dir,
              search_dirs = { dir },
              additional_args = {},
            })
          end,
          desc = "find in current subdirectory [fixed-strings]",
        },
        {
          fn.wk_keystroke({ categories.FIND, "S" }),
          function()
            local dir = require("ck.utils.fs").get_buffer_dirpath()

            M.rg_dirty({
              prompt_title = ("Find with dirty in: %s"):format(dir),
              cwd = dir,
              search_dirs = { dir },
              additional_args = {},
            })
          end,
          desc = "find in current subdirectory [dirty]",
        },
        {
          fn.wk_keystroke({ categories.FIND, "p" }),
          function()
            local dir = require("ck.utils.fs").get_buffer_dirpath()

            M.find_project_files({
              prompt_title = ("Find files in: %s"):format(dir),
              cwd = dir,
              search_dirs = { dir },
              additional_args = {},
            })
          end,
          desc = "find files in current subdirectory",
        },
        {
          fn.wk_keystroke({ categories.FIND, "P" }),
          function()
            -- TODO: make this also work
            local dir = require("ck.utils.fs").get_buffer_dirpath()

            M.find_project_files({
              prompt_title = ("Find files only in: %s"):format(dir),
              cwd = dir,
              search_files = { dir },
              additional_args = {},
            })
          end,
          desc = "find files in current subdirectory only",
        },
        {
          fn.wk_keystroke({ categories.FIND, "d" }),
          function()
            M.rg_dirty({
              prompt_title = "Find Dirty",
            })
          end,
          desc = "grep dirty",
        },
        {
          fn.wk_keystroke({ categories.FIND, "D" }),
          function()
            M.rg_dirty({
              prompt_title = "Find Dirty in open buffers",
              grep_open_files = true,
            })
          end,
          desc = "grep dirty for open buffers",
        },
        {
          fn.wk_keystroke({ categories.FIND, "g" }),
          function()
            require("telescope.builtin").grep_string({
              additional_args = M.extend_rg_arguments(),
            })
          end,
          desc = "grep under cursor",
        },
        {
          fn.wk_keystroke({ categories.FIND, "G" }),
          function()
            require("telescope.builtin").grep_string({
              grep_open_files = true,
              additional_args = M.extend_rg_arguments(),
            })
          end,
          desc = "grep under cursor for open buffers",
        },
        {
          fn.wk_keystroke({ categories.FIND, "r" }),
          function()
            require("telescope.builtin").live_grep({
              additional_args = M.extend_rg_arguments(),
              prompt_title = "Find with regexp",
            })
          end,
          desc = "grep with regexp",
        },
        {
          fn.wk_keystroke({ categories.FIND, "R" }),
          function()
            require("telescope.builtin").live_grep({
              grep_open_files = true,
              additional_args = M.extend_rg_arguments(),
              prompt_title = "Find with regexp in open buffers",
            })
          end,
          desc = "grep regexp open buffers",
        },
        {
          fn.wk_keystroke({ categories.FIND, "t" }),
          function()
            M.rg_string({
              prompt_title = "Find with fixed-strings",
            })
          end,
          desc = "grep string",
        },
        {
          fn.wk_keystroke({ categories.FIND, "T" }),
          function()
            M.rg_string({
              prompt_title = "Find with fixed-strings in open files",
              grep_open_files = true,
              additional_args = M.extend_rg_arguments(),
            })
          end,
          desc = "grep string open buffers",
        },
      }
    end,
  })
end

M.default_rg_arguments = {
  "rg",
  "--color=never",
  "--no-heading",
  "--with-filename",
  "--line-number",
  "--column",
  "--smart-case",
  "--hidden",
  "--glob=!.git/",
}

M.default_fd_arguments = {
  "fd",
  "--type",
  "f",
  "--color",
  "never",
  "--hidden",
  "-E",
  ".git",
  "-E",
  "node_modules",
  "-E",
  "vendor",
  "-E",
  "virtualenvs",
  "-E",
  ".venv",
  "-E",
  ".cache",
}

M.RG_ARGS_ENV_VAR = "NVIM_RG_ARGS"
M.FD_ARGS_ENV_VAR = "NVIM_FD_ARGS"

---Extends the arguments.
---@param env string
---@param ... table<string>
function M.extend_args(env, ...)
  local target = {}

  if ... and vim.tbl_count(...) > 0 then
    for _, args in ipairs(...) do
      if args then
        if type(args) == "string" then
          args = { args }
        end

        vim.list_extend(target, args)
      end
    end
  end

  local args = vim.env[env]

  if args == nil or args == "" then
    return target
  end

  local chunks = {}

  for substring in args:gmatch("%S+") do
    table.insert(chunks, substring)
  end

  return vim.list_extend(chunks, target)
end

---Extends the arguments of rg command.
---@param ... table<string>
function M.extend_rg_arguments(...)
  return M.extend_args(M.RG_ARGS_ENV_VAR, ...)
end

---Extends the arguments of rg command.
---@param ... table<string>
function M.extend_fd_arguments(...)
  return M.extend_args(M.FD_ARGS_ENV_VAR, ...)
end

---Set the arguments.
---@param command string
---@param env string
function M.set_arguments(command, env)
  vim.ui.input({
    prompt = ("%s arguments:"):format(command),
    default = vim.env[env],
    completion = require("ck.modules.completion").flags_for(command),
  }, function(val)
    if val == nil then
      return
    end

    vim.env[env] = vim.fn.expand(tostring(val))
  end)
end

---Set the rg arguments from outside.
function M.set_rg_arguments()
  return M.set_arguments("rg", M.RG_ARGS_ENV_VAR)
end

---Set the fd arguments from outside.
function M.set_fd_arguments()
  return M.set_arguments("fd", M.FD_ARGS_ENV_VAR)
end

---Ripgreps with fixed-strings.
---@param options table
function M.rg_string(options)
  options = options or {}
  options = vim.tbl_extend("force", options, {
    additional_args = M.extend_rg_arguments({ "--fixed-strings" }, options.additional_args),
  })

  require("telescope.builtin").live_grep(options)
end

---Ripgreps with dirty fuzzy searching.
---@param options table
function M.rg_dirty(options)
  options = options or {}
  options = vim.tbl_extend("force", options, {
    shorten_path = true,
    word_match = "-w",
    search = "",
    additional_args = M.extend_rg_arguments(options.additional_args),
  })

  require("telescope.builtin").grep_string(options)
end

---Ripgreps current buffer.
---@param options table
function M.rg_grep_buffer(options)
  options = options or {}
  options = vim.tbl_extend("force", options, {
    additional_args = { "--no-ignore" },
    search_dirs = { "%:p" },
    layout_config = {
      prompt_position = "bottom",
    },
  })

  require("telescope.builtin").live_grep(options)
end

---Ripgreps current buffer with fuzzy.
---@param options table
function M.rg_grep_buffer_fuzzy(options)
  options = options or {}
  options = vim.tbl_extend("force", options, {
    additional_args = { "--no-ignore" },
  })

  require("telescope.builtin").current_buffer_fuzzy_find(options)
end

---Find in project files.
---@param options table
function M.find_project_files(options)
  options = options or {}
  options = vim.tbl_deep_extend("force", {
    find_command = nvim.fn.get_fd_args(),
    hidden = true,
    previewer = true,
  }, options)

  require("telescope.builtin").find_files(options)
end

---Returns the arguments.
---@param defaults table The target for default arguments.
---@param fn? function(...: table<string>): table<string>
---@param flags_only? boolean Without the first element.
---@param extend? table<string>
---@return table<string>
function M.get_args(defaults, fn, flags_only, extend)
  local args = vim.deepcopy(defaults)

  if flags_only then
    table.remove(args, 1)
  end

  if fn then
    vim.list_extend(args, fn((extend or {})))
  end

  return args
end

--- Returns the arguments to be passed to telescope.
---@param flags_only? boolean Without the first element.
---@param extend? table<string>
---@return table<string>
function nvim.fn.get_telescope_args(flags_only, extend)
  return M.get_args(M.default_rg_arguments, M.extend_rg_arguments, flags_only, extend)
end

--- Returns the arguments to be passed to telescope.
---@param flags_only? boolean Without the first element.
---@param extend? table<string>
---@return table<string>
function nvim.fn.get_fd_args(flags_only, extend)
  return M.get_args(M.default_fd_arguments, M.extend_fd_arguments, flags_only, extend)
end

return M
