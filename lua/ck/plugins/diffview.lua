-- https://github.com/dlyongemallo/diffview-plus.nvim
local M = {}

local log = require("ck.log")

M.name = "dlyongemallo/diffview-plus.nvim"

function M.config()
  require("ck.setup").define_plugin(M.name, true, {
    plugin = function()
      ---@type Plugin
      return {
        "dlyongemallo/diffview-plus.nvim",
        cmd = {
          "DiffviewClose",
          "DiffviewDiffDirs",
          "DiffviewDiffFiles",
          "DiffviewFileHistory",
          "DiffviewFocusFiles",
          "DiffviewLog",
          "DiffviewMergeFiles",
          "DiffviewOpen",
          "DiffviewRefresh",
          "DiffviewToggle",
          "DiffviewToggleFiles",
        },
      }
    end,
    configure = function(_, fn)
      fn.add_disabled_filetypes({
        "DiffviewFiles",
        "DiffviewFileHistory",
      })

      fn.setup_callback(require("ck.plugins.edgy-nvim").name, function(c)
        vim.list_extend(c.left, {
          {
            ft = "DiffviewFiles",
            title = "Diffview",
            size = {
              width = nvim.ui.dimensions.dock("width", "sm"),
            },
          },
        })

        return c
      end)

      fn.setup_callback(require("ck.plugins.possession-nvim").name, function(c)
        local before_save = c.hooks.before_save
        c.hooks.before_save = function(name)
          pcall(function()
            if is_loaded("diffview") then -- and next(require("diffview.lib").views) ~= nil then
              vim.cmd("DiffviewClose")
            end
          end)

          return before_save(name)
        end

        return c
      end)
    end,
    setup = function()
      local actions = require("diffview.actions")

      return {
        diff_binaries = false, -- Show diffs for binaries
        enhanced_diff_hl = true, -- Better contrast between diff highlights (fork-recommended)
        use_icons = true, -- Requires nvim-web-devicons
        file_panel = { win_config = { width = nvim.ui.dimensions.cells("width", "sm") } },
        view = {
          -- Configure the layout and behavior of different types of views.
          -- Available layouts:
          --  'diff1_plain'
          --    |'diff2_horizontal'
          --    |'diff2_vertical'
          --    |'diff3_horizontal'
          --    |'diff3_vertical'
          --    |'diff3_mixed'
          --    |'diff4_mixed'
          -- For more info, see |diffview-config-view.x.layout|.
          default = {
            -- Config for changed files, and staged files in diff views.
            layout = "diff2_horizontal",
          },
          merge_tool = {
            -- Config for conflicted files in diff views during a merge or rebase.
            layout = "diff3_horizontal",
            disable_diagnostics = true, -- Temporarily disable diagnostics for conflict buffers while in the view.
          },
          file_history = {
            -- Config for changed files in file history views.
            layout = "diff2_horizontal",
          },
        },
        keymaps = {
          disable_defaults = true, -- Disable the default keymaps
          view = vim.list_extend({
            { "n", "g?", actions.help({ "view", "diff1" }), { desc = "help" } },
            -- The `view` bindings are active in the diff buffers, only when the current
            -- tabpage is a Diffview.
            { "n", "<C-n>", actions.select_next_entry, { desc = "open the diff for the next file" } },
            { "n", "<C-p>", actions.select_prev_entry, { desc = "open the diff for the previous file" } },
            { "n", "gf", actions.goto_file_edit, { desc = "goto file" } },
            { "n", "<localleader>o", actions.goto_file_edit, { desc = "open file" } },
            { "n", "<localleader>v", actions.goto_file_split, { desc = "goto file in split" } },
            { "n", "<localleader>n", actions.goto_file_tab, { desc = "goto file in tab" } },
            { "n", "<localleader>e", actions.toggle_files, { desc = "toggle the file panel." } },
            { "n", "<localleader>.", actions.focus_files, { desc = "bring focus to the file panel" } },
            { "n", "<localleader>w", actions.cycle_layout, { desc = "cycle through available layouts." } },
            { "n", "<localleader>co", actions.conflict_choose("ours"), { desc = "choose the ours version of a conflict" } },
            { "n", "<localleader>ao", actions.conflict_choose_all("ours"), { desc = "[all] choose the ours version of a conflict" } },
            { "n", "<localleader>ct", actions.conflict_choose("theirs"), { desc = "choose the theirs version of a conflict" } },
            { "n", "<localleader>at", actions.conflict_choose_all("theirs"), { desc = "[all] choose the theirs version of a conflict" } },
            { "n", "<localleader>cB", actions.conflict_choose("base"), { desc = "choose the base version of a conflict" } },
            { "n", "<localleader>aB", actions.conflict_choose_all("base"), { desc = "[all] choose the base version of a conflict" } },
            { "n", "<localleader>cb", actions.conflict_choose("all"), { desc = "choose all the versions of a conflict" } },
            { "n", "<localleader>ab", actions.conflict_choose_all("all"), { desc = "[all] choose all the versions of a conflict" } },
            { "n", "<localleader>cn", actions.conflict_choose("none"), { desc = "delete the conflict region" } },
            { "n", "<localleader>an", actions.conflict_choose_all("none"), { desc = "[all] delete the conflict region" } },
            { "n", "<localleader>cso", actions.conflict_choose_side("ours"), { desc = "replace the merged buffer with the entire ours side" } },
            { "n", "<localleader>cst", actions.conflict_choose_side("theirs"), { desc = "replace the merged buffer with the entire theirs side" } },
            { "n", "<localleader>csb", actions.conflict_choose_side("base"), { desc = "replace the merged buffer with the entire base side" } },
            { "n", "[x", actions.prev_conflict, { desc = "in the merge_tool: jump to the previous conflict" } },
            { "n", "]x", actions.next_conflict, { desc = "in the merge_tool: jump to the next conflict" } },
            { "n", "[F", actions.select_first_entry, { desc = "open the diff for the first file" } },
            { "n", "]F", actions.select_last_entry, { desc = "open the diff for the last file" } },
            { "n", "gx", actions.open_file_external, { desc = "open the file with the system application" } },
            { "n", "<localleader>t", actions.open_in_new_tab, { desc = "open diffview in a new tab" } },
            { "n", "gl", actions.toggle_lfs_smudge, { desc = "toggle git-lfs smudge for the current file" } },
          }, actions.compat.fold_cmds),
          diff1 = { --[[ Mappings in single window diff layouts ]]
            { "n", "g?", actions.help({ "view", "diff1" }), { desc = "help" } },
          },
          diff1_inline = {
            { "n", "g?", actions.help({ "view", "diff1", "diff1_inline" }), { desc = "help" } },
            { "n", "]c", actions.next_inline_hunk, { desc = "jump to the next inline-diff hunk" } },
            { "n", "[c", actions.prev_inline_hunk, { desc = "jump to the previous inline-diff hunk" } },
            { { "n", "x" }, "do", actions.diffget_inline, { desc = "obtain the diff hunk from the old side" } },
          },
          diff2 = { --[[ Mappings in 2-way diff layouts ]]
            { "n", "g?", actions.help({ "view", "diff2" }), { desc = "help" } },
          },
          diff3 = {
            { "n", "g?", actions.help({ "view", "diff3" }), { desc = "help" } },
            -- Mappings in 3-way diff layouts
            { { "n", "x" }, "2do", actions.diffget("ours") }, -- Obtain the diff hunk from the OURS version of the file
            { { "n", "x" }, "3do", actions.diffget("theirs") }, -- Obtain the diff hunk from the THEIRS version of the file
          },
          diff4 = {
            { "n", "g?", actions.help({ "view", "diff4" }), { desc = "help" } },
            -- Mappings in 4-way diff layouts
            { { "n", "x" }, "1do", actions.diffget("base") }, -- Obtain the diff hunk from the BASE version of the file
            { { "n", "x" }, "2do", actions.diffget("ours") }, -- Obtain the diff hunk from the OURS version of the file
            { { "n", "x" }, "3do", actions.diffget("theirs") }, -- Obtain the diff hunk from the THEIRS version of the file
          },
          file_panel = {
            { "n", "g?", actions.help("file_panel"), { desc = "help" } },
            { "n", "<localleader>e", actions.toggle_files, { desc = "toggle the file panel." } },
            { "n", "<localleader>.", actions.focus_files, { desc = "bring focus to the file panel" } },
            { "n", "<localleader>w", actions.cycle_layout, { desc = "cycle through available layouts." } },
            { "n", "gf", actions.goto_file, { desc = "goto file" } },
            { "n", "<localleader>o", actions.goto_file_edit, { desc = "open file" } },
            { "n", "<localleader>v", actions.goto_file_split, { desc = "goto file in split" } },
            { "n", "<localleader>n", actions.goto_file_tab, { desc = "goto file in tab" } },
            { "n", "j", actions.next_entry, { desc = "bring the cursor to the next file entry" } },
            { "n", "<down>", actions.next_entry, { desc = "bring the cursor to the next file entry." } },
            { "n", "k", actions.prev_entry, { desc = "bring the cursor to the previous file entry." } },
            { "n", "<up>", actions.prev_entry, { desc = "bring the cursor to the previous file entry." } },
            { "n", "l", actions.select_entry, { desc = "open the diff for the selected entry." } },
            { "n", "<cr>", actions.select_entry, { desc = "open the diff for the selected entry." } },
            { "n", "o", actions.select_entry, { desc = "select entry" } },
            { "n", "<2-LeftMouse>", actions.select_entry, { desc = "select entry" } },
            { "n", "s", actions.toggle_stage_entry, { desc = "stage / unstage the selected entry." } },
            { "n", "S", actions.stage_all, { desc = "stage all entries." } },
            { "n", "U", actions.unstage_all, { desc = "unstage all entries." } },
            { "n", "X", actions.restore_entry, { desc = "restore entry to the state on the left side." } },
            { "n", "L", actions.open_commit_log, { desc = "open the commit log panel." } },
            { "n", "<c-b>", actions.scroll_view(-0.25), { desc = "scroll the view up" } },
            { "n", "<c-f>", actions.scroll_view(0.25), { desc = "scroll the view down" } },
            { "n", "<tab>", actions.select_next_entry, { desc = "next entry" } },
            { "n", "<s-tab>", actions.select_prev_entry, { desc = "previous entry" } },
            { "n", "i", actions.listing_style, { desc = "toggle between 'list' and 'tree' views" } },
            { "n", "f", actions.toggle_flatten_dirs, { desc = "flatten empty subdirectories in tree listing style." } },
            { "n", "R", actions.refresh_files, { desc = "Update stats and entries in the file list." } },
            { "n", "[x", actions.prev_conflict, { desc = "previous conflict" } },
            { "n", "]x", actions.next_conflict, { desc = "next conflict" } },
            { "n", "[F", actions.select_first_entry, { desc = "open the diff for the first file" } },
            { "n", "]F", actions.select_last_entry, { desc = "open the diff for the last file" } },
            { "n", "gx", actions.open_file_external, { desc = "open the file with the system application" } },
            { "n", "<localleader>t", actions.open_in_new_tab, { desc = "open diffview in a new tab" } },
            { "n", "gl", actions.toggle_lfs_smudge, { desc = "toggle git-lfs smudge for the entry" } },
            { "n", "gL", actions.open_commit_log_file, { desc = "open the commit log filtered to the file" } },
            { { "n", "x" }, "w", actions.toggle_select_entry, { desc = "toggle file selection" } },
            { "n", "C", actions.clear_select_entries, { desc = "clear all file selections" } },
            { "n", "H", actions.toggle_hide_selected, { desc = "toggle hiding reviewed files" } },
            { "n", "zo", actions.open_fold, { desc = "expand fold" } },
            { "n", "h", actions.close_fold, { desc = "collapse fold" } },
            { "n", "zc", actions.close_fold, { desc = "collapse fold" } },
            { "n", "za", actions.toggle_fold, { desc = "toggle fold" } },
            { "n", "zR", actions.open_all_folds, { desc = "expand all folds" } },
            { "n", "zM", actions.close_all_folds, { desc = "collapse all folds" } },
            { "n", "<localleader>cO", actions.conflict_choose_all("ours"), { desc = "[all] choose the ours version of a conflict" } },
            { "n", "<localleader>cT", actions.conflict_choose_all("theirs"), { desc = "[all] choose the theirs version of a conflict" } },
            { "n", "<localleader>cB", actions.conflict_choose_all("base"), { desc = "[all] choose the base version of a conflict" } },
            { "n", "<localleader>cA", actions.conflict_choose_all("all"), { desc = "[all] choose all the versions of a conflict" } },
            { "n", "dX", actions.conflict_choose_all("none"), { desc = "[all] delete the conflict region" } },
          },
          file_history_panel = {
            { "n", "g!", actions.options, { desc = "open the option panel" } },
            { "n", "g?", actions.help("file_history_panel"), { desc = "Open the help panel" } },
            { "n", "<localleader>e", actions.toggle_files, { desc = "toggle the file panel." } },
            { "n", "<localleader>.", actions.focus_files, { desc = "bring focus to the file panel" } },
            { "n", "<localleader>w", actions.cycle_layout, { desc = "cycle through available layouts." } },
            { "n", "gf", actions.goto_file, { desc = "goto file" } },
            { "n", "<localleader>o", actions.goto_file_edit, { desc = "open file" } },
            { "n", "<localleader>v", actions.goto_file_split, { desc = "goto file in split" } },
            { "n", "<localleader>n", actions.goto_file_tab, { desc = "goto file in tab" } },
            { "n", "<localleader>d", actions.open_in_diffview, { desc = "open the entry under the cursor in a diffview" } },
            { "n", "y", actions.copy_hash, { desc = "copy the commit hash of the entry under the cursor" } },
            { "n", "L", actions.open_commit_log, { desc = "commit log" } },
            { "n", "zR", actions.open_all_folds, { desc = "open all folds" } },
            { "n", "zM", actions.close_all_folds, { desc = "close all folds" } },
            { "n", "j", actions.next_entry, { desc = "next entry" } },
            { "n", "<down>", actions.next_entry, { desc = "next entry" } },
            { "n", "k", actions.prev_entry, { desc = "previous entry" } },
            { "n", "<up>", actions.prev_entry, { desc = "previous entry" } },
            { "n", "<cr>", actions.select_entry, { desc = "select entry" } },
            { "n", "l", actions.select_entry, { desc = "select entry" } },
            { "n", "o", actions.select_entry, { desc = "select entry" } },
            { "n", "<2-LeftMouse>", actions.select_entry, { desc = "select entry" } },
            { "n", "<c-b>", actions.scroll_view(-0.25), { desc = "scroll down" } },
            { "n", "<c-f>", actions.scroll_view(0.25), { desc = "scroll up" } },
            { "n", "<tab>", actions.select_next_entry, { desc = "next entry" } },
            { "n", "<s-tab>", actions.select_prev_entry, { desc = "previous entry" } },
            { "n", "[F", actions.select_first_entry, { desc = "open the diff for the first file" } },
            { "n", "]F", actions.select_last_entry, { desc = "open the diff for the last file" } },
            { "n", "gx", actions.open_file_external, { desc = "open the file with the system application" } },
            { "n", "H", actions.diff_against_head, { desc = "diff head against the commit under the cursor" } },
            { "n", "X", actions.restore_entry, { desc = "restore file to the state from the selected entry" } },
            { "n", "zo", actions.open_fold, { desc = "expand fold" } },
            { "n", "h", actions.close_fold, { desc = "collapse fold" } },
            { "n", "zc", actions.close_fold, { desc = "collapse fold" } },
            { "n", "za", actions.toggle_fold, { desc = "toggle fold" } },
          },
          option_panel = {
            { "n", "g?", actions.help("option_panel"), { desc = "help" } },
            { "n", "<tab>", actions.select_entry, { desc = "select entry" } },
            { "n", "q", actions.close, { desc = "close" } },
          },
          help_panel = {
            { "n", "q", actions.close, { desc = "close" } },
            { "n", "<esc>", actions.close, { desc = "close" } },
          },
          commit_log_panel = {
            { "n", "q", actions.close, { desc = "close" } },
            { "n", "<esc>", actions.close, { desc = "close" } },
          },
          worktree_overview = {
            { "n", "g?", actions.help("worktree_overview"), { desc = "help" } },
            { "n", "j", actions.next_entry, { desc = "next worktree" } },
            { "n", "<down>", actions.next_entry, { desc = "next worktree" } },
            { "n", "k", actions.prev_entry, { desc = "previous worktree" } },
            { "n", "<up>", actions.prev_entry, { desc = "previous worktree" } },
            { "n", "R", actions.refresh_files, { desc = "re-scan worktrees" } },
            { "n", "<cr>", actions.worktree_overview_enter, { desc = "open diffview for the worktree" } },
            { "n", "o", actions.worktree_overview_enter, { desc = "open diffview for the worktree" } },
            { "n", "l", actions.worktree_overview_enter, { desc = "open diffview for the worktree" } },
            { "n", "<2-LeftMouse>", actions.worktree_overview_enter, { desc = "open diffview for the worktree" } },
          },
        },
      }
    end,
    on_setup = function(c)
      require("diffview").setup(c)

      -- Compat patch: guard `nvim_win_close` in `init_layout` against an
      -- already-invalid window id. Some callers (notably gitlab.nvim's
      -- reviewer) invoke `:DiffviewOpen` from a window that gets reused or
      -- closed during `cur_layout:create()`, leaving `curwin` invalid by
      -- the time the close call runs — producing "Invalid window id" errors.
      -- TODO: remove once fixed upstream in dlyongemallo/diffview-plus.nvim.
      local api = vim.api
      local standard_view = require("diffview.scene.views.standard.standard_view")
      local diffview_config = require("diffview.config")

      function standard_view.StandardView:init_layout()
        local first_init = not vim.t[self.tabpage].diffview_view_initialized
        local curwin = api.nvim_get_current_win()

        self:use_layout(standard_view.StandardView.get_temp_layout())
        self.cur_layout:create()
        vim.t[self.tabpage].diffview_view_initialized = true

        if first_init and api.nvim_win_is_valid(curwin) then
          api.nvim_win_close(curwin, false)
        end

        local show_panel = diffview_config.get_config().file_panel.show
        self.panel:focus(not show_panel)
        self.emitter:emit("post_layout")
      end

      -- Compat patch: guard `wipe_named_buffer` against E444 ("Cannot close
      -- last window"). `_get_null_buffer` finds an orphan `diffview://null`
      -- buffer from a prior session (or a previous open in the same session)
      -- that's still attached to a last-window somewhere, and tries to close
      -- that window, which fails. The rename+delete steps that follow don't
      -- require the close to succeed — we just want the old buffer out of
      -- the way so the new one can take its name.
      -- TODO: remove once fixed upstream in dlyongemallo/diffview-plus.nvim.
      local diffview_utils = require("diffview.utils")
      local orig_wipe_named_buffer = diffview_utils.wipe_named_buffer
      function diffview_utils.wipe_named_buffer(name, opt)
        local bn = diffview_utils.find_named_buffer(name, opt)
        if bn then
          local win_ids = vim.fn.win_findbuf(bn)
          for _, id in ipairs(win_ids) do
            if vim.fn.win_gettype(id) ~= "autocmd" then
              pcall(api.nvim_win_close, id, true)
            end
          end

          pcall(api.nvim_buf_set_name, bn, "")
          vim.schedule(function()
            pcall(api.nvim_buf_delete, bn, {})
          end)
        end
      end
      -- Retain reference for potential rollback.
      diffview_utils._orig_wipe_named_buffer = orig_wipe_named_buffer
    end,
    wk = function(_, categories, fn)
      ---@type WKMappings
      return {
        {
          fn.wk_keystroke({ categories.GIT, "a" }),
          function()
            vim.cmd([[DiffviewFileHistory %]])
          end,
          desc = "buffer commits",
          mode = { "n", "v" },
        },
        {
          fn.wk_keystroke({ categories.GIT, "A" }),
          function()
            vim.cmd([[DiffviewFileHistory --base=LOCAL %]])
          end,
          desc = "buffer commits [HEAD]",
          mode = { "n", "v" },
        },
        {
          fn.wk_keystroke({ categories.GIT, "d" }),
          function()
            if next(require("diffview.lib").views) == nil then
              vim.cmd("DiffviewOpen")
            else
              vim.cmd("DiffviewClose")
            end
          end,
          desc = "diff view toggle",
        },
        {
          fn.wk_keystroke({ categories.GIT, "D" }),
          function()
            if next(require("diffview.lib").views) == nil then
              vim.cmd([[DiffviewOpen --base=LOCAL]])
            else
              vim.cmd([[DiffviewClose]])
            end
          end,
          desc = "diff with head",
        },
        {
          fn.wk_keystroke({ categories.GIT, "w" }),
          function()
            vim.cmd([[DiffviewFileHistory]])
          end,
          desc = "workspace commits",
        },
        {
          fn.wk_keystroke({ categories.GIT, "W" }),
          function()
            vim.cmd([[DiffviewFileHistory --base=LOCAL]])
          end,
          desc = "workspace commits [HEAD]",
        },
        {
          fn.wk_keystroke({ categories.GIT, "c" }),
          function()
            M.compare_with_branch()
          end,
          desc = "compare with branch",
        },
        {
          fn.wk_keystroke({ categories.GIT, "C" }),
          function()
            M.compare_buffer_with_branch()
          end,
          desc = "compare buffer with branch",
        },
        {
          fn.wk_keystroke({ categories.GIT, "f" }),
          function()
            M.compare_files()
          end,
          desc = "compare files",
        },
        {
          fn.wk_keystroke({ categories.GIT, "F" }),
          function()
            M.compare_directories()
          end,
          desc = "compare directories",
        },
      }
    end,
  })
end

function M.compare_with_branch()
  M.pick_branch("Compare with branch", function(branch)
    log:info("Comparing with branch: %s", branch)

    vim.cmd(":DiffviewOpen " .. branch)
  end)
end

function M.compare_buffer_with_branch()
  local filepath = require("ck.utils.fs").get_project_buffer_filepath()

  M.pick_branch("Compare buffer with branch", function(branch)
    log:info("Comparing buffer with branch: %s -> %s", filepath, branch)

    vim.cmd(":DiffviewOpen " .. branch .. " -- %")
  end)
end

---Picks a branch with telescope, falling back to the typed prompt for arbitrary revisions like `HEAD~3`.
---@param prompt_title string
---@param on_select fun(branch: string)
function M.pick_branch(prompt_title, on_select)
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")

  require("telescope.builtin").git_branches({
    prompt_title = prompt_title,
    attach_mappings = function(prompt_bufnr)
      actions.select_default:replace(function()
        local entry = action_state.get_selected_entry()
        local branch = entry and entry.value or action_state.get_current_line()

        actions.close(prompt_bufnr)

        if branch == "" then
          log:warn("Nothing to compare.")

          return
        end

        on_select(branch)
      end)

      return true
    end,
  })
end

function M.compare_files()
  vim.ui.input({
    prompt = "First file path:",
    completion = "file",
  }, function(file_a)
    if file_a == nil or file_a == "" then
      log:warn("No file selected.")

      return
    end

    local expanded_a = vim.fn.expand(file_a)
    if vim.fn.filereadable(expanded_a) == 0 then
      log:error("File not found: %s", expanded_a)

      return
    end

    vim.ui.input({
      prompt = "Second file path:",
      completion = "file",
    }, function(file_b)
      if file_b == nil or file_b == "" then
        log:warn("No file selected.")

        return
      end

      local expanded_b = vim.fn.expand(file_b)
      if vim.fn.filereadable(expanded_b) == 0 then
        log:error("File not found: %s", expanded_b)

        return
      end

      log:info("Comparing files: %s <-> %s", expanded_a, expanded_b)
      vim.cmd(string.format(":DiffviewDiffFiles %s %s", vim.fn.fnameescape(expanded_a), vim.fn.fnameescape(expanded_b)))
    end)
  end)
end

function M.compare_directories()
  vim.ui.input({
    prompt = "First directory path:",
    completion = "dir",
  }, function(dir_a)
    if dir_a == nil or dir_a == "" then
      log:warn("No directory selected.")

      return
    end

    local expanded_a = vim.fn.expand(dir_a)
    if vim.fn.isdirectory(expanded_a) == 0 then
      log:error("Directory not found: %s", expanded_a)

      return
    end

    vim.ui.input({
      prompt = "Second directory path:",
      completion = "dir",
    }, function(dir_b)
      if dir_b == nil or dir_b == "" then
        log:warn("No directory selected.")

        return
      end

      local expanded_b = vim.fn.expand(dir_b)
      if vim.fn.isdirectory(expanded_b) == 0 then
        log:error("Directory not found: %s", expanded_b)

        return
      end

      log:info("Comparing directories: %s <-> %s", expanded_a, expanded_b)
      vim.cmd(string.format(":DiffviewDiffDirs %s %s", vim.fn.fnameescape(expanded_a), vim.fn.fnameescape(expanded_b)))
    end)
  end)
end

return M
