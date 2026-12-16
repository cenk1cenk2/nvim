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
      local sections = M.sections()

      return {
        globalstatus = true,
        options = {
          theme = "auto",
          icons_enabled = true,
          component_separators = { left = "", right = "" },
          section_separators = { left = "", right = "" },
          disabled_filetypes = nvim.disabled_filetypes,
        },
        sections = sections,
        inactive_sections = { a = { sections.a[1] }, b = {}, c = {}, x = {}, y = {}, z = {} },
        extensions = {
          { "nvim-tree", priority = 100 },
          { "quickfix", priority = 300 },
        },
      }
    end,
    on_setup = function(c, _, fn)
      for _, key in ipairs({ "sections", "inactive_sections" }) do
        local sections = {}
        for section, entries in pairs(c[key]) do
          sections["lualine_" .. section] = fn.resolve_ordered(entries, nil, "lualine." .. key .. "." .. section)
        end
        c[key] = sections
      end
      c.extensions = fn.resolve_ordered(c.extensions, 1, "lualine.extensions")

      require("lualine").setup(c)
    end,
  })
end

M.conditions = {
  hide_in_width = function()
    return vim.fn.winwidth(0) > 70
  end,
}

function M.sections()
  return {
    a = {
      {
        priority = 100,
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
    },
    b = {
      {
        priority = 400,
        "filetype",
        cond = M.conditions.hide_in_width,
        color = {
          fg = nvim.ui.colors.fg,
          bg = nvim.ui.colors.bg[300],
        },
      },
      {
        priority = 600,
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
        cond = M.conditions.hide_in_width,
      },
    },
    c = {},
    x = {
      {
        priority = 100,
        function()
          return nvim.ui.icons.ui.Search .. " "
        end,
        cond = function()
          return M.conditions.hide_in_width() and vim.o.hlsearch
        end,
        color = { fg = nvim.ui.colors.white, bg = nvim.ui.colors.magenta[300] },
      },
    },
    y = {
      {
        priority = 100,
        function()
          return nvim.ui.icons.ui.FolderOpen
        end,
        color = { bg = nvim.ui.colors.yellow[600], fg = nvim.ui.colors.black },
        cond = function()
          local env = vim.env["YAZI_LEVEL"]
          return M.conditions.hide_in_width() and env and env ~= ""
        end,
      },
      {
        priority = 300,
        "location",
        color = { fg = nvim.ui.colors.blue[300], bg = nvim.ui.colors.bg[300] },
      },
      {
        priority = 400,
        "fileformat",
        cond = M.conditions.hide_in_width,
        color = { fg = nvim.ui.colors.bg[600], bg = nvim.ui.colors.bg[300] },
      },
      {
        priority = 500,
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
        cond = M.conditions.hide_in_width,
        fmt = string.upper,
        color = { fg = nvim.ui.colors.bg[600], bg = nvim.ui.colors.bg[300] },
      },
      {
        priority = 900,
        "diagnostics",
        sources = { "nvim_diagnostic" },
        symbols = {
          error = nvim.ui.icons.diagnostics.Error .. " ",
          warn = nvim.ui.icons.diagnostics.Warning .. " ",
          info = nvim.ui.icons.diagnostics.Information .. " ",
          hint = nvim.ui.icons.diagnostics.Hint .. " ",
        },
        cond = M.conditions.hide_in_width,
      },
    },
    z = {
      {
        priority = 100,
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
    },
  }
end

return M
