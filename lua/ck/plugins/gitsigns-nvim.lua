-- https://github.com/lewis6991/gitsigns.nvim
local M = {}

M.name = "lewis6991/gitsigns.nvim"

function M.config()
  require("ck.setup").define_plugin(M.name, true, {
    plugin = function()
      ---@type Plugin
      return {
        "lewis6991/gitsigns.nvim",
        event = "BufReadPost",
        cmd = { "Gitsigns" },
      }
    end,
    configure = function(_, fn)
      local lualine = require("ck.plugins.lualine-nvim")
      fn.setup_callback(lualine.name, function(c)
        table.insert(c.sections.b, {
          priority = 100,
          "b:gitsigns_head",
          icon = nvim.ui.icons.git.Branch,
          color = { fg = nvim.ui.colors.black, bg = nvim.ui.colors.yellow[300] },
          cond = lualine.conditions.hide_in_width,
        })

        table.insert(c.sections.b, {
          priority = 200,
          function()
            local git = M.git.get()

            local message = {}

            if git.ahead > 0 then
              table.insert(message, ("%s %s"):format(nvim.ui.icons.ui.BoldArrowUp, git.ahead))
            end

            if git.behind > 0 then
              table.insert(message, ("%s %s"):format(nvim.ui.icons.ui.BoldArrowDown, git.behind))
            end

            return table.concat(message, " ")
          end,
          color = { fg = nvim.ui.colors.yellow[600], bg = nvim.ui.colors.bg[400] },
          cond = function()
            local git = M.git.get()

            return lualine.conditions.hide_in_width() and git ~= nil and (git.ahead > 0 or git.behind > 0)
          end,
        })

        table.insert(c.sections.b, {
          priority = 300,
          "diff",
          source = function()
            local git = M.git.get()

            if git then
              return { added = git.added, modified = git.changed, removed = git.removed }
            end
          end,
          symbols = { added = nvim.ui.icons.git.LineAdded .. " ", modified = nvim.ui.icons.git.LineModified .. " ", removed = nvim.ui.icons.git.LineRemoved .. " " },
          diff_color = {
            added = { fg = nvim.ui.colors.green[600] },
            modified = { fg = nvim.ui.colors.blue[600] },
            removed = { fg = nvim.ui.colors.red[600] },
          },
          color = {
            bg = nvim.ui.colors.bg[400],
          },
          cond = function()
            local git = M.git.get()

            return lualine.conditions.hide_in_width() and git ~= nil and (git.added > 0 or git.changed > 0 or git.removed > 0)
          end,
        })

        table.insert(c.sections.b, {
          priority = 500,
          "diff",
          source = function()
            local gitsigns = vim.b.gitsigns_status_dict

            if gitsigns then
              return { added = gitsigns.added, modified = gitsigns.changed, removed = gitsigns.removed }
            end
          end,
          symbols = { added = nvim.ui.icons.git.LineAdded .. " ", modified = nvim.ui.icons.git.LineModified .. " ", removed = nvim.ui.icons.git.LineModified .. " " },
          diff_color = {
            added = { fg = nvim.ui.colors.green[600] },
            modified = { fg = nvim.ui.colors.blue[600] },
            removed = { fg = nvim.ui.colors.red[600] },
          },
          color = {
            bg = nvim.ui.colors.bg[300],
          },
          cond = lualine.conditions.hide_in_width,
        })

        return c
      end)
    end,
    setup = function()
      return {
        signs = {
          add = {
            text = nvim.ui.icons.ui.BoldLineLeft,
          },
          change = {
            text = nvim.ui.icons.ui.BoldLineLeft,
          },
          delete = {
            -- text = nvim.ui.icons.ui.BoldLineLeft,
            text = nvim.ui.icons.ui.BoldDividerRight,
          },
          topdelete = {
            -- text = nvim.ui.icons.ui.BoldLineLeft,
            text = nvim.ui.icons.ui.BoldDividerRight,
          },
          changedelete = {
            text = nvim.ui.icons.ui.BoldLineLeft,
          },
        },
        numhl = false,
        linehl = false,
        signcolumn = true,
        word_diff = false,
        attach_to_untracked = true,
        current_line_blame = false, -- Toggle with `:Gitsigns toggle_current_line_blame`
        current_line_blame_opts = {
          virt_text = true,
          virt_text_pos = "eol", -- 'eol' | 'overlay' | 'right_align'
          delay = 1000,
          ignore_whitespace = false,
          relative_time = false,
        },
        max_file_length = 40000,
        preview_config = {
          -- Options passed to nvim_open_win
          border = nvim.ui.border,
          style = "minimal",
          relative = "cursor",
          row = 0,
          col = 1,
        },
        watch_gitdir = {
          interval = 1000,
          follow_files = true,
        },
        sign_priority = 6,
        update_debounce = 200,
        status_formatter = nil, -- Use default
      }
    end,
    on_setup = function(c)
      require("gitsigns").setup(c)
    end,
    keymaps = function()
      ---@type KeymapMappings
      return {
        {
          "]h",
          ":Gitsigns next_hunk<CR>",
          desc = "next git hunk",
          mode = { "n" },
        },
        {
          "[h",
          ":Gitsigns prev_hunk<CR>",
          desc = "previous git hunk",
          mode = { "n" },
        },
      }
    end,
    autocmds = function()
      ---@type Autocmds
      return {
        {
          event = "BufEnter",
          group = "_lualine_git",
          callback = function()
            if not M.git.get() then
              M.git.refresh(M.git.root())
            end
          end,
        },
        {
          event = { "FocusGained", "DirChanged" },
          group = "_lualine_git",
          callback = function()
            M.git.refresh(M.git.root())
          end,
        },
        {
          event = "User",
          pattern = "GitSignsUpdate",
          group = "_lualine_git",
          callback = function(event)
            M.git.refresh(M.git.root(event.data and event.data.buffer))
          end,
        },
      }
    end,
    wk = function(_, categories, fn)
      ---@type WKMappings
      return {
        {
          fn.wk_keystroke({ categories.GIT, "B" }),
          function()
            vim.cmd([[Gitsigns toggle_current_line_blame]])
          end,
          desc = "git blame",
        },
        {
          fn.wk_keystroke({ categories.GIT, "n" }),
          function()
            vim.cmd([[Gitsigns next_hunk]])
          end,
          desc = "next hunk",
        },
        {
          fn.wk_keystroke({ categories.GIT, "p" }),
          function()
            vim.cmd([[Gitsigns prev_hunk]])
          end,
          desc = "prev hunk",
        },
        {
          fn.wk_keystroke({ categories.GIT, "b" }),
          function()
            vim.cmd([[Gitsigns blame_line]])
          end,
          desc = "git hover blame",
        },
        {
          fn.wk_keystroke({ categories.GIT, "k" }),
          function()
            vim.cmd([[Gitsigns preview_hunk]])
          end,
          desc = "preview hunk",
        },
        {
          fn.wk_keystroke({ categories.GIT, "Q" }),
          function()
            vim.cmd([[Gitsigns refresh]])
          end,
          desc = "refresh",
        },
        {
          fn.wk_keystroke({ categories.GIT, "R" }),
          group = "reset",
        },
        {
          fn.wk_keystroke({ categories.GIT, "R", "R" }),
          function()
            vim.cmd([[Gitsigns reset_buffer]])
          end,
          desc = "reset buffer",
        },
        {
          fn.wk_keystroke({ categories.GIT, "s" }),
          function()
            vim.cmd([[Gitsigns stage_hunk]])
          end,
          desc = "stage hunk",
        },
        {
          fn.wk_keystroke({ categories.GIT, "S" }),
          function()
            vim.cmd([[Gitsigns stage_buffer]])
          end,
          desc = "stage buffer",
        },
        {
          fn.wk_keystroke({ categories.GIT, "u" }),
          function()
            vim.cmd([[Gitsigns undo_stage_hunk]])
          end,
          desc = "undo stage hunk",
        },
        {
          fn.wk_keystroke({ categories.GIT, "U" }),
          function()
            vim.cmd([[Gitsigns reset_hunk]])
          end,
          desc = "reset hunk",
        },
        {
          fn.wk_keystroke({ categories.GIT, "q" }),
          function()
            vim.cmd([[Gitsigns setqflist]])
          end,
          desc = "set quickfix for current buffer changes",
        },
      }
    end,
  })
end

---@class LualineGitState
---@field ahead number
---@field behind number
---@field added number
---@field changed number
---@field removed number

M.git = {
  ---@type table<string, LualineGitState>
  cache = {},
  ---@type table<string, boolean>
  running = {},
  ---@type table<string, boolean>
  pending = {},
  ---@type table<string, uv.uv_timer_t>
  timers = {},
}

---@param bufnr? number
---@return string | nil
function M.git.root(bufnr)
  if bufnr and not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end
  local status = vim.b[bufnr or 0].gitsigns_status_dict

  return status and status.root
end

---@return LualineGitState | nil
function M.git.get()
  local root = M.git.root()

  return root and M.git.cache[root]
end

---@param root string | nil
function M.git.refresh(root)
  if not root then
    return
  end
  if M.git.running[root] then
    M.git.pending[root] = true
    return
  end

  if M.git.timers[root] then
    M.git.timers[root]:close()
  end
  local timer
  timer = vim.defer_fn(function()
    if M.git.timers[root] == timer then
      M.git.timers[root] = nil
      M.git.update(root)
    end
  end, 150)
  M.git.timers[root] = timer
end

---@param root string
function M.git.update(root)
  M.git.running[root] = true

  ---@type LualineGitState
  local state = { ahead = 0, behind = 0, added = 0, changed = 0, removed = 0 }
  local pending = 2

  local function finish()
    pending = pending - 1

    if pending > 0 then
      return
    end

    M.git.running[root] = nil
    if M.git.pending[root] then
      M.git.pending[root] = nil
      M.git.refresh(root)
    end

    if not vim.deep_equal(M.git.cache[root], state) then
      M.git.cache[root] = state

      vim.cmd.redrawstatus()
    end
  end

  vim.system(
    { "git", "-C", root, "rev-list", "--left-right", "--count", "@{upstream}...HEAD" },
    { text = true },
    vim.schedule_wrap(function(out)
      local behind, ahead = tostring(out.stdout):match("(%d+)%s+(%d+)")

      state.behind = tonumber(behind) or 0
      state.ahead = tonumber(ahead) or 0

      finish()
    end)
  )

  vim.system(
    { "git", "-C", root, "diff", "--unified=0", "HEAD" },
    { text = true },
    vim.schedule_wrap(function(out)
      for line in tostring(out.stdout):gmatch("[^\n]+") do
        -- an omitted hunk length means a single line, so an empty capture counts as one
        local old, new = line:match("^@@ %-%d+,?(%d*) %+%d+,?(%d*) @@")

        if old then
          local removed = tonumber(old) or 1
          local added = tonumber(new) or 1
          local changed = math.min(removed, added)

          state.changed = state.changed + changed
          state.added = state.added + added - changed
          state.removed = state.removed + removed - changed
        end
      end

      finish()
    end)
  )
end

return M
