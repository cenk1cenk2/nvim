local M = {}

local log = require("ck.log")
local job = require("ck.utils.job")

function M.update_repository()
  log:info("Checking for updates...")

  local _, fetch_code = job
    .run({
      timeout = 5000,
      command = "git",
      args = {
        "fetch",
        "--all",
      },
      cwd = get_config_dir(),
    })
    :wait()

  if is_headless() then
    assert(fetch_code == 0, "Failed to fetch configuration")
  end

  local _, code = job
    .run({
      timeout = 10000,
      command = "git",
      args = {
        "diff",
        "@{upstream}",
        "--quiet",
      },
      cwd = get_config_dir(),
      quiet = true,
    })
    :wait()

  if code == 0 then
    log:info("Configuration is already up-to-date.")

    return
  end

  if is_headless() then
    assert(code == 1, "Failed to compare configuration with upstream")
  end

  local _, merge_code = job
    .run({
      timeout = 5000,
      command = "git",
      args = {
        "merge",
        "--ff-only",
        "--progress",
      },
      cwd = get_config_dir(),
      on_success = function(lines)
        log:info("Finished update:\n%s", table.concat(lines, "\n"))
      end,
    })
    :wait()

  if is_headless() then
    assert(merge_code == 0, "Failed to fast-forward configuration")
  end
end

---Get the current neovim development branch
---@return string|nil
function M.get_config_branch()
  local stdout, code = job
    .run({
      timeout = 5000,
      command = "git",
      args = {
        "rev-parse",
        "--abbrev-ref",
        "HEAD",
      },
      cwd = get_config_dir(),
    })
    :wait()

  if code > 0 and #stdout == 0 then
    return
  end

  return unpack(stdout)
end

---Get currently checked-out tag of neovim
---@return string?
function M.get_config_tag()
  local stdout, code = job
    .run({
      timeout = 5000,
      command = "git",
      args = {
        "describe",
        "--tags",
        "--abbrev=0",
      },
      cwd = get_config_dir(),
    })
    :wait()

  if code > 0 and #stdout == 0 then
    return
  end

  return unpack(stdout)
end

---Get the commit hash of currently checked-out commit of neovim
---@return string|nil
function M.get_config_sha()
  local stdout, code = job
    .run({
      timeout = 5000,
      command = "git",
      args = {
        "log",
        "--pretty=format:%h",
        "-1",
      },
      cwd = get_config_dir(),
    })
    :wait()

  if code > 0 and #stdout == 0 then
    return
  end

  return unpack(stdout)
end

---Get currently running version of neovim
---@return string
function M.get_config_version()
  local current_branch = M.get_config_branch()

  if current_branch ~= "HEAD" or "" then
    return ("%s-%s"):format(current_branch, M.get_config_sha())
  end

  return ("v%s"):format(M.get_config_tag())
end

---Get currently installed version of neovim
---@return string?
function M.get_nvim_version()
  local stdout, code = job
    .run({
      timeout = 5000,
      command = "nvim",
      args = { "--version" },
    })
    :wait()

  if code > 0 and #stdout == 0 then
    return
  end

  return unpack(stdout)
end

return M
