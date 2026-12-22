local M = {}

local log = require("ck.log")

---@class CommandJob
---@field command string
---@field args? string[]
---@field cwd? string
---@field env? table<string, string>
---@field stdin? string[]
---@field timeout? integer
---@field on_success? fun(lines: string[])
---@field quiet? boolean

---@param command CommandJob
function M.run(command)
  local argv = vim.list_extend({ command.command }, command.args or {})
  log:debug("Will run job: %s", table.concat(argv, " "))

  local task = vim.async.run(function()
    local result = vim.async.await(3, vim.system, argv, {
      cwd = command.cwd,
      env = command.env,
      stdin = command.stdin,
      timeout = command.timeout,
      detach = true,
      text = true,
    })
    vim.async.await(1, vim.schedule)

    local stdout = result.stdout or ""
    local lines = stdout == "" and {} or vim.split((stdout:gsub("\n$", "")), "\n", { plain = true })
    local code = result.code == 0 and result.signal ~= 0 and 128 + result.signal or result.code
    if code == 0 then
      if command.on_success then
        command.on_success(lines)
      end
    elseif not command.quiet then
      log:error("Command failed with exit code %d: %s\n%s", code, command.command, result.stderr)
    end

    return lines, code
  end)

  task:on_complete(function(err)
    if err and not command.quiet then
      log:error("Command failed to run: %s\n%s", command.command, err)
    end
  end)

  return task
end

return M
