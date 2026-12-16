-- https://github.com/nvim-lualine/lualine.nvim
local M = {}

M.name = "nvim-lualine/lualine.nvim"

function M.config()
  require("ck.setup").define_plugin(M.name, true, {
    plugin = function()
      ---@type Plugin
      return {
        "nvim-lualine/lualine.nvim",
        event = "UIEnter",
      }
    end,
    setup = function()
      local components = M.components()

      return {
        globalstatus = true,
        options = {
          theme = "auto",
          icons_enabled = true,
          component_separators = { left = "", right = "" },
          section_separators = { left = "", right = "" },
          disabled_filetypes = nvim.disabled_filetypes,
        },
        sections = {
          lualine_a = { components.mode },
          lualine_b = {
            components.branch,
            components.git_upstream,
            components.git_diff,
            components.filetype,
            -- components.filename,
            components.diff,
            components.python_env,
          },
          lualine_c = {
            components.noice_message,
          },
          lualine_x = {
            components.searchcount,
            components.snippet,
            components.noice_mode,
            components.noice_command,
          },
          lualine_y = {
            components.yazi,
            components.lazy_updates,
            components.location,
            components.ff,
            components.spaces,
            -- components.encoding,
            components.session,
            components.annotate,
            components.dap,
            components.diagnostics,
            components.treesitter,
            components.schema_companion,
            components.lsp,
          },
          lualine_z = { components.scrollbar },
        },
        inactive_sections = {
          lualine_a = { components.mode },
          lualine_b = {},
          lualine_c = {},
          lualine_x = {},
          lualine_y = {},
          lualine_z = {},
        },
        -- winbar = {
        --   lualine_a = {},
        --   lualine_b = {},
        --   lualine_c = {},
        --   lualine_x = {},
        --   lualine_y = {},
        --   lualine_z = {},
        -- },
        -- inactive_winbar = {
        --   lualine_a = {},
        --   lualine_b = {},
        --   lualine_c = {},
        --   lualine_x = {},
        --   lualine_y = {},
        --   lualine_z = {},
        -- },
        tabline = nil,
        extensions = { "nvim-tree", "aerial", "quickfix", "nvim-dap-ui" },
      }
    end,
    on_setup = function(c)
      require("lualine").setup(c)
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
  })
end

function M.components()
  local window_width_limit = 70

  local conditions = {
    buffer_not_empty = function()
      return vim.fn.empty(vim.fn.expand("%:t")) ~= 1
    end,
    hide_in_width = function()
      return vim.fn.winwidth(0) > window_width_limit
    end,
  }

  local components = {
    mode = {
      function()
        local mode_name = {
          c = "COMMAND",
          i = "INSERT",
          ic = "INSERT COMP",
          ix = "INSERT COMP",
          multi = "MULTI",
          n = "NORMAL",
          ni = "(INSERT)",
          no = "OP PENDING",
          R = "REPLACE",
          Rv = "V REPLACE",
          s = "SELECT",
          S = "S-LINE",
          [""] = "S-BLOCK",
          t = "TERMINAL",
          v = "VISUAL",
          V = "V-LINE",
          [""] = "V-BLOCK",
        }

        return mode_name[vim.fn.mode()]
      end,
      padding = { left = 1, right = 1 },
      color = { fg = nvim.ui.colors.black },
    },
    branch = {
      "b:gitsigns_head",
      icon = nvim.ui.icons.git.Branch,
      color = { fg = nvim.ui.colors.black, bg = nvim.ui.colors.yellow[300] },
      cond = conditions.hide_in_width,
    },
    git_upstream = {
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

        return conditions.hide_in_width() and git ~= nil and (git.ahead > 0 or git.behind > 0)
      end,
    },
    git_diff = {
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

        return conditions.hide_in_width() and git ~= nil and (git.added > 0 or git.changed > 0 or git.removed > 0)
      end,
    },
    filetype = {
      "filetype",
      cond = conditions.hide_in_width,
      color = {
        fg = nvim.ui.colors.fg,
        bg = nvim.ui.colors.bg[300],
      },
    },
    filename = {
      "filename",
      color = {
        fg = nvim.ui.colors.fg,
        bg = nvim.ui.colors.bg[300],
      },
    },
    diff = {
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
      cond = conditions.hide_in_width,
    },
    python_env = {
      function()
        local utils = require("ck.core.lualine.utils")
        if vim.bo.filetype == "python" then
          local venv = os.getenv("CONDA_DEFAULT_ENV") or os.getenv("VIRTUAL_ENV")
          if venv then
            return string.format("  (%s)", utils.env_cleanup(venv))
          end
        end
        return ""
      end,
      color = {
        fg = nvim.ui.colors.green[300],
        bg = nvim.ui.colors.bg[300],
      },
      cond = conditions.hide_in_width,
    },
    schema_companion = {
      function()
        local schemas = require("schema-companion").get_current_schemas()
        return ("%s %s"):format(nvim.ui.icons.ui.Table, schemas):sub(-64)
      end,
      color = {
        fg = nvim.ui.colors.purple[600],
        bg = nvim.ui.colors.bg[300],
      },
      cond = function()
        return conditions.hide_in_width()
          and vim.tbl_contains(
            { "yaml", "helm", "yaml.helm-values", "yaml.compose", "yaml.gitlab-ci", "json", "json5", "jsonc", "toml" },
            vim.api.nvim_get_option_value("ft", { buf = 0 })
          )
          and is_loaded("schema-companion")
      end,
    },
    annotate = {
      "annotate",
      icon = nvim.ui.icons.ui.Note,
      color = {
        fg = nvim.ui.colors.yellow[600],
        bg = nvim.ui.colors.bg[300],
      },
      cond = conditions.hide_in_width,
    },
    diagnostics = {
      "diagnostics",
      sources = { "nvim_diagnostic" },
      symbols = {
        error = nvim.ui.icons.diagnostics.Error .. " ",
        warn = nvim.ui.icons.diagnostics.Warning .. " ",
        info = nvim.ui.icons.diagnostics.Information .. " ",
        hint = nvim.ui.icons.diagnostics.Hint .. " ",
      },
      cond = conditions.hide_in_width,
    },
    session = {
      function()
        return ("%s"):format(nvim.ui.icons.ui.History)
      end,
      color = function()
        return {
          fg = nvim.ui.colors.green[300],
          bg = nvim.ui.colors.bg[300],
        }
      end,
      cond = function()
        if not is_loaded("possession") or require("possession").session_name == "" then
          return false
        end

        return conditions.hide_in_width()
      end,
    },
    dap = {
      function()
        return ("%s - %s"):format(nvim.ui.icons.ui.Bug, require("dap").status())
      end,
      color = function()
        return {
          fg = nvim.ui.colors.yellow[300],
          bg = nvim.ui.colors.bg[300],
        }
      end,
      cond = function()
        if not is_loaded("dap") or require("dap").status() == "" then
          return false
        end

        return conditions.hide_in_width()
      end,
    },
    treesitter = {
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
      cond = conditions.hide_in_width,
    },
    lsp = {
      function(msg)
        local bufnr = vim.api.nvim_get_current_buf()

        local buf_clients = vim.tbl_map(function(client)
          return client.name
        end, vim.lsp.get_clients({ bufnr = bufnr }))

        -- add formatter
        local message = { table.concat(buf_clients or { nvim.ui.icons.ui.Close }, ", ") }

        local supported_linters = nvim.lsp.tools.list_registered.linters(bufnr)

        if supported_linters and not vim.tbl_isempty(supported_linters) then
          vim.list_extend(message, { ("%s %s"):format(nvim.ui.icons.ui.DoubleChevronRight, table.concat(supported_linters, ", ")) })
        end

        local supported_formatters = nvim.lsp.tools.list_registered.formatters(bufnr)

        if supported_formatters and not vim.tbl_isempty(supported_formatters) then
          vim.list_extend(message, { ("%s %s"):format(nvim.ui.icons.ui.DoubleChevronRight, table.concat(supported_formatters, ", ")) })
        end

        return table.concat(message, " ")
      end,
      color = { fg = nvim.ui.colors.fg, bg = nvim.ui.colors.bg[300] },
    },
    snippet = {
      function()
        return ("%s%s%s"):format(
          require("luasnip").locally_jumpable(1) and nvim.ui.icons.ui.BoxLeft or "",
          nvim.ui.icons.kind.Snippet,
          require("luasnip").locally_jumpable(-1) and nvim.ui.icons.ui.BoxRight or ""
        )
      end,
      color = { fg = nvim.ui.colors.white, bg = nvim.ui.colors.orange[300] },
      cond = function()
        if not is_loaded("luasnip") then
          return false
        end

        return conditions.hide_in_width() and (require("luasnip").locally_jumpable(1) or require("luasnip").locally_jumpable(-1))
      end,
    },
    progress = {
      "progress",
      cond = conditions.hide_in_width,
      color = {},
    },
    location = {
      "location",
      color = { fg = nvim.ui.colors.blue[300], bg = nvim.ui.colors.bg[300] },
    },
    ff = {
      "fileformat",
      cond = conditions.hide_in_width,
      color = { fg = nvim.ui.colors.bg[600], bg = nvim.ui.colors.bg[300] },
    },
    spaces = {
      function()
        if not vim.bo.expandtab then
          return ("%s %s"):format(nvim.ui.icons.ui.Tab, vim.bo.tabstop)
        end
        local size = vim.bo.shiftwidth
        if size == 0 then
          size = vim.bo.tabstop
        end

        return ("%s %s"):format(nvim.ui.icons.ui.Space, size)
      end,
      cond = conditions.hide_in_width,
      fmt = string.upper,
      color = { fg = nvim.ui.colors.bg[600], bg = nvim.ui.colors.bg[300] },
    },
    encoding = {
      "encoding",
      fmt = string.upper,
      color = { fg = nvim.ui.colors.bg[600], bg = nvim.ui.colors.bg[300] },
      cond = conditions.hide_in_width,
    },
    scrollbar = {
      function()
        local current_line = vim.fn.line(".")
        local total_lines = vim.fn.line("$")
        local chars = { "__", "▁▁", "▂▂", "▃▃", "▄▄", "▅▅", "▆▆", "▇▇", "██" }
        local line_ratio = current_line / total_lines
        local index = math.ceil(line_ratio * #chars)
        return chars[index]
      end,
      padding = { left = 0, right = 0 },
      color = { fg = nvim.ui.colors.yellow[300], bg = nvim.ui.colors.gray[300] },
      cond = nil,
    },
    lazy_updates = {
      function()
        return require("lazy.status").updates()
      end,
      cond = function()
        return is_loaded("lazy") and require("lazy.status").has_updates()
      end,
      color = { fg = nvim.ui.colors.yellow[900] },
    },
    searchcount = {
      function()
        -- local searchcount = vim.fn.searchcount({ recompute = 1 })
        --
        -- if searchcount.total == 0 then
        --   return ""
        -- end

        -- return ("%s %s/%s"):format(nvim.ui.icons.ui.Search, searchcount.current, searchcount.total == 100 and "99+" or searchcount.total)
        return nvim.ui.icons.ui.Search .. " "
      end,
      cond = function()
        return conditions.hide_in_width() and vim.o.hlsearch
      end,
      color = { fg = nvim.ui.colors.white, bg = nvim.ui.colors.magenta[300] },
    },
    noice_message = {
      function()
        return require("noice").api.status.message.get_hl()
      end,
      cond = function()
        return is_loaded("noice") and require("noice").api.status.message.has()
      end,
    },
    noice_search = {
      function()
        return require("noice").api.status.search.get()
      end,
      color = { fg = nvim.ui.colors.cyan[600] },
      cond = function()
        return is_loaded("noice") and require("noice").api.status.search.has()
      end,
    },
    noice_mode = {
      function()
        return require("noice").api.status.mode.get()
      end,
      color = { fg = nvim.ui.colors.yellow[600] },
      cond = function()
        return is_loaded("noice") and require("noice").api.status.mode.has()
      end,
    },
    noice_command = {
      function()
        return require("noice").api.statusline.command.get()
      end,
      color = { fg = nvim.ui.colors.blue[600] },
      cond = function()
        return is_loaded("noice") and require("noice").api.statusline.command.has()
      end,
    },
    yazi = {
      function()
        return nvim.ui.icons.ui.FolderOpen
      end,
      color = { bg = nvim.ui.colors.yellow[600], fg = nvim.ui.colors.black },
      cond = function()
        local env = vim.env["YAZI_LEVEL"]
        return conditions.hide_in_width() and env and env ~= ""
      end,
    },
  }

  return components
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
