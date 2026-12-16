local M = {
  _ = {
    ---@type table<string, snacks.win>
    terminals = {},
    ---@type snacks.win[]
    ring = {},
    current = 0,
    count = 1000,
    ---@type string?
    kubecontext = nil,
  },
}

local log = require("ck.log")
local job = require("ck.utils.job")

---@class ck.terminal.Spec
---@field name string
---@field cmd? string | string[] shell when omitted
---@field id? string tells apart terminals sharing a name
---@field cwd? string
---@field env? table<string, string>
---@field close_on_exit? boolean defaults to true

function M.setup()
  for key, value in pairs(M.editor_block()) do
    vim.env[key] = value
  end

  nvim.fn.toggle_log_view = M.toggle_log_view

  require("ck.setup").setup_callback(require("ck.plugins.edgy-nvim").name, function(c)
    vim.list_extend(c.bottom, {
      {
        priority = 1000,
        ft = "snacks_terminal",
        size = {
          height = nvim.ui.dimensions.dock("height", "sm"),
        },
        filter = function(_, win)
          return vim.api.nvim_win_get_config(win).relative == ""
        end,
      },
    })

    return c
  end)

  require("ck.setup").init({
    autocmds = {
      {
        event = { "TermOpen" },
        group = "_terminal",
        pattern = "*",
        callback = function(event)
          vim.keymap.set("n", "<LeftRelease>", "<LeftRelease>i", { silent = true, buffer = event.buf })
        end,
      },
    },
    keymaps = function()
      if M.provider() ~= "snacks" then
        return {}
      end

      ---@type KeymapMappings
      return {
        {
          "<F1>",
          function()
            M.ring_toggle()
          end,
          mode = { "n" },
        },
        {
          "<F1>",
          function()
            M.hide_all()
          end,
          mode = { "t" },
        },
        {
          "<F2>",
          function()
            M.ring_cycle(-1)
          end,
          mode = { "n", "t" },
        },
        {
          "<F3>",
          function()
            M.ring_cycle(1)
          end,
          mode = { "n", "t" },
        },
        {
          "<F4>",
          function()
            M.ring_append()
          end,
          mode = { "n", "t" },
        },
        {
          "<F5>",
          function()
            M.ring_append(require("ck.utils.fs").get_buffer_dirpath())
          end,
          mode = { "n", "t" },
        },
        {
          "<F7>",
          function()
            M.bottom()
          end,
          mode = { "n", "t" },
        },
        {
          "<F9>",
          function()
            M.kill_all()
          end,
          mode = { "n", "t" },
        },
      }
    end,
    wk = function(_, categories, fn)
      ---@type WKMappings
      local mappings = {}

      for _, toggler in ipairs(M.togglers()) do
        if vim.fn.executable(toggler.binary) == 1 then
          table.insert(mappings, {
            fn.wk_keystroke({ categories.TERMINAL, toggler.keymap }),
            toggler.open,
            desc = toggler.label,
          })
        end
      end

      if M.provider() ~= "snacks" then
        return mappings
      end

      return vim.list_extend(mappings, {
        {
          fn.wk_keystroke({ categories.TERMINAL, "f" }),
          function()
            M.pick()
          end,
          desc = "list terminals",
        },
        {
          fn.wk_keystroke({ categories.TERMINAL, "b" }),
          function()
            M.ring_append(require("ck.utils.fs").get_buffer_dirpath())
          end,
          desc = "buffer cwd terminal",
        },
        {
          fn.wk_keystroke({ categories.TERMINAL, "B" }),
          function()
            M.bottom()
          end,
          desc = "bottom terminal",
        },
        {
          fn.wk_keystroke({ categories.TERMINAL, "X" }),
          function()
            M.kill_all()
          end,
          desc = "kill all terminals",
        },
      })
    end,
  })
end

---@return "tmux-toggle-popup" | "snacks"
function M.provider()
  if nvim.terminal.provider == "tmux-toggle-popup" and vim.env["TMUX"] then
    return "tmux-toggle-popup"
  end

  return "snacks"
end

---@return table<string, string>
function M.editor_block()
  local editor = "nvim -b"

  return {
    VISUAL = editor,
    EDITOR = editor,
    GIT_EDITOR = editor,
    EDITOR_BLOCK = "1",
  }
end

---@return table<string, string>
function M.editor_async()
  local editor = "nvim"

  return {
    VISUAL = editor,
    EDITOR = editor,
    GIT_EDITOR = editor,
    EDITOR_BLOCK = "",
  }
end

---@return { keymap: string, label: string, binary: string, open: fun() }[]
function M.togglers()
  return {
    {
      keymap = "g",
      label = "lazygit",
      binary = "lazygit",
      open = function()
        M.open({ name = "lazygit", cmd = { "lazygit" } })
      end,
    },
    {
      keymap = "d",
      label = "lazydocker",
      binary = "lazydocker",
      open = function()
        M.open({ name = "lazydocker", cmd = { "lazydocker" } })
      end,
    },
    {
      keymap = "n",
      label = "dust",
      binary = "dust",
      open = function()
        M.open({ name = "dust", cmd = { "dust" }, close_on_exit = false })
      end,
    },
    {
      keymap = "k",
      label = "k9s",
      binary = "k9s",
      open = function()
        local context = M._.kubecontext
        if context then
          log:info("Overwriting kubecontext with local state: %s", context)
        else
          context = M.kubectl({ "config", "current-context" })[1]
        end

        M.k9s(context)
      end,
    },
    {
      keymap = "K",
      label = "k9s (with context)",
      binary = "k9s",
      open = function()
        local contexts = M.kubectl({ "config", "get-contexts", "-o", "name" })

        vim.ui.select(vim.list_extend({ "reset" }, contexts), { prompt = "Select Kubernetes context:" }, function(context)
          if not context or context == "reset" then
            M._.kubecontext = nil
            log:info("Kubecontext cleared for current session.")

            context = M.kubectl({ "config", "current-context" })[1]
          else
            M._.kubecontext = context
            log:info("Kubecontext set for current session: %s", context)
          end

          M.k9s(context)
        end)
      end,
    },
    {
      keymap = "y",
      label = "yazi",
      binary = "yazi",
      open = function()
        M.open({ name = "yazi", cmd = { "yazi" }, env = M.editor_async() })
      end,
    },
    {
      keymap = "l",
      label = "linear-kilic",
      binary = "zsh",
      open = function()
        M.open({ name = "linear-kilic", cmd = "zsh -ic 'linear-k'", env = M.editor_async() })
      end,
    },
    {
      keymap = "L",
      label = "linear-laravel",
      binary = "zsh",
      open = function()
        M.open({ name = "linear-laravel", cmd = "zsh -ic 'linear-l'", env = M.editor_async() })
      end,
    },
  }
end

---@param args string[]
---@return string[]
function M.kubectl(args)
  local stdout, code = job
    .create({
      command = "kubectl",
      args = args,
      log = {
        on_success = false,
      },
    })
    :sync(3000)

  if code > 0 then
    error(("Can not run kubectl %s."):format(table.concat(args, " ")))
  end

  return stdout
end

---@param context string
function M.k9s(context)
  M.open({ name = "k9s", id = context, cmd = { "k9s", "--context", context } })
end

---Toggles a named terminal on the active provider.
---@param spec ck.terminal.Spec
function M.open(spec)
  if M.provider() == "tmux-toggle-popup" then
    return require("ck.plugins.tmux-toggle-popup-nvim").create_terminal({
      name = spec.name,
      id_format = spec.id and ("#{session_name}/%s/%s"):format(spec.name, spec.id) or nil,
      command = type(spec.cmd) == "string" and { spec.cmd } or spec.cmd,
      env = spec.env,
      flags = {
        start_directory = spec.cwd,
        close_on_exit = spec.close_on_exit,
      },
    })
  end

  return M.toggle(spec)
end

---Toggles a named snacks terminal, creating it on first use.
---@param spec ck.terminal.Spec
---@param win? snacks.win.Config
---@return snacks.win
function M.toggle(spec, win)
  local key = spec.id and ("%s/%s"):format(spec.name, spec.id) or spec.name
  local terminal = M._.terminals[key]

  if terminal and terminal:buf_valid() then
    terminal:toggle()
    if terminal:win_valid() then
      terminal:focus()
    end

    return terminal
  end

  terminal = M.create(spec, win)
  M._.terminals[key] = terminal

  return terminal
end

---Opens a new floating snacks terminal that is never reused.
---@param spec ck.terminal.Spec
---@return snacks.win
function M.float(spec)
  local terminal = M.create(spec)
  M._.terminals[("%s #%d"):format(spec.name, M._.count)] = terminal

  return terminal
end

---@param spec ck.terminal.Spec
---@param win? snacks.win.Config
---@return snacks.win
function M.create(spec, win)
  M._.count = M._.count + 1

  local name = spec.id and ("%s/%s"):format(spec.name, spec.id) or spec.name

  local terminal = require("snacks").terminal.open(spec.cmd, {
    cwd = spec.cwd,
    env = spec.env,
    count = M._.count,
    auto_close = false,
    win = vim.tbl_extend("force", {
      position = "float",
      width = function()
        return nvim.ui.dimensions.overlay("width")
      end,
      height = function()
        return nvim.ui.dimensions.overlay("height")
      end,
      border = nvim.ui.border,
      title = name,
      backdrop = false,
      wo = { winblend = nvim.ui.winblend },
    }, win or {}),
  })

  vim.b[terminal.buf].ck_terminal = name

  vim.api.nvim_create_autocmd("TermClose", {
    buffer = terminal.buf,
    once = true,
    callback = function()
      M.forget(terminal)

      if spec.close_on_exit ~= false and vim.v.event.status == 0 then
        vim.schedule(function()
          terminal:close()
        end)

        return
      end

      vim.schedule(function()
        if not terminal:buf_valid() then
          return
        end

        for _, key in ipairs({ "q", "<CR>", "i" }) do
          vim.keymap.set({ "n", "t" }, key, function()
            terminal:close()
          end, { silent = true, nowait = true, buffer = terminal.buf })
        end
      end)
    end,
  })

  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = terminal.buf,
    once = true,
    callback = function()
      M.forget(terminal)
    end,
  })

  return terminal
end

---@param terminal snacks.win
function M.forget(terminal)
  for key, t in pairs(M._.terminals) do
    if t == terminal then
      M._.terminals[key] = nil
    end
  end

  for i, t in ipairs(M._.ring) do
    if t == terminal then
      table.remove(M._.ring, i)

      if M._.current > #M._.ring or i < M._.current then
        M._.current = math.max(M._.current - 1, #M._.ring > 0 and 1 or 0)
      end

      M.number_ring()

      return
    end
  end
end

function M.ring_toggle()
  local terminal = M._.ring[M._.current]
  if not terminal then
    return M.ring_append()
  end

  terminal:toggle()
  if terminal:win_valid() then
    terminal:focus()
  end

  return terminal
end

---@param cwd? string
---@return snacks.win
function M.ring_append(cwd)
  M.hide_all()

  local terminal = M.create({ name = cwd and vim.fn.fnamemodify(cwd, ":~") or "shell", cwd = cwd })
  table.insert(M._.ring, terminal)
  M._.current = #M._.ring
  M.number_ring()

  log:debug("Terminal created: %s -> %s", M._.current, cwd or vim.uv.cwd())

  return terminal
end

function M.number_ring()
  for i, terminal in ipairs(M._.ring) do
    if terminal:buf_valid() then
      terminal:set_title(("%d: %s"):format(i, vim.b[terminal.buf].ck_terminal))
    end
  end
end

---@param step integer
function M.ring_cycle(step)
  if #M._.ring == 0 then
    return M.ring_append()
  end

  M.hide_all()

  M._.current = (M._.current - 1 + step) % #M._.ring + 1

  local terminal = M._.ring[M._.current]
  terminal:show()
  terminal:focus()

  return terminal
end

function M.bottom()
  return M.toggle({ name = "bottom" }, {
    position = "bottom",
    height = nvim.ui.dimensions.ratio("height", "md"),
    border = "none",
  })
end

---@return { name: string, terminal: snacks.win }[]
function M.list()
  local terminals = {}

  for i, terminal in ipairs(M._.ring) do
    table.insert(terminals, { name = ("%d: %s"):format(i, vim.b[terminal.buf].ck_terminal), terminal = terminal })
  end

  for name, terminal in pairs(M._.terminals) do
    table.insert(terminals, { name = name, terminal = terminal })
  end

  return vim.tbl_filter(function(entry)
    return entry.terminal:buf_valid()
  end, terminals)
end

function M.pick()
  require("snacks").picker.pick({
    title = "Terminals",
    finder = function()
      return vim.tbl_map(function(entry)
        local cwd = vim.b[entry.terminal.buf].snacks_terminal.cwd or vim.uv.cwd()

        return {
          text = ("%s %s"):format(entry.name, cwd),
          name = entry.name,
          cwd = cwd,
          buf = entry.terminal.buf,
          terminal = entry.terminal,
        }
      end, M.list())
    end,
    format = function(item)
      return {
        { ("%-20s"):format(item.name), "SnacksPickerLabel" },
        { item.cwd, "SnacksPickerComment" },
      }
    end,
    preview = "file",
    confirm = function(picker, item)
      picker:close()

      if item then
        M.hide_all()
        item.terminal:show()
        item.terminal:focus()
      end
    end,
    actions = {
      terminal_kill = function(picker)
        for _, item in ipairs(picker:selected({ fallback = true })) do
          item.terminal:close()
        end

        picker:refresh()
      end,
    },
    win = {
      input = {
        keys = {
          ["<C-x>"] = { "terminal_kill", mode = { "n", "i" } },
        },
      },
    },
  })
end

---@return boolean closed whether any terminal was visible
function M.hide_all()
  local closed = false

  for _, entry in ipairs(M.list()) do
    if entry.terminal:win_valid() then
      entry.terminal:hide()
      closed = true
    end
  end

  return closed
end

---Hides whatever terminal covers the editor on the active provider.
---@return boolean
function M.close()
  if M.provider() == "tmux-toggle-popup" then
    return require("tmux-toggle-popup").close()
  end

  return M.hide_all()
end

function M.kill_all()
  for _, entry in ipairs(M.list()) do
    entry.terminal:close()
  end

  M._.terminals = {}
  M._.ring = {}
  M._.current = 0
end

---@param file string the fullpath to the logfile
function M.toggle_log_view(file)
  log:debug("Attempting to open log file: %s", file)

  return M.open({
    name = "log",
    id = file,
    cmd = { nvim.log.viewer.cmd, file },
  })
end

return M
