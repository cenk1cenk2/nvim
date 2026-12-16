local M = {}

local log = require("ck.log")
local registry = require("mason-registry")
local has_installer, installer = pcall(require, "mason-tool-installer")
local refreshing = false
local pending = 0
local published
local registry_changed = false

registry:on("update:success", function()
  registry_changed = true
end)

registry:on("update:failed", function()
  published = nil
end)

local function busy(pkg)
  return pkg:is_installing() or pkg:is_uninstalling()
end

local function inventory()
  local packages = {}
  local ok, mappings = pcall(function()
    return require("mason-lspconfig.mappings").get_mason_map().lspconfig_to_package
  end)
  if not ok then
    log:error("Cannot resolve Mason package names: %s", mappings)
    mappings = {}
  end

  local names = vim.tbl_map(function(server)
    if type(server) == "table" then
      return assert(server.package, "Missing Mason package for " .. server.name)
    end
    return mappings[server] or server
  end, nvim.lsp.servers)
  vim.list.unique(vim.list_extend(names, nvim.lsp.packages))

  local complete = ok and #names > 0
  for _, name in ipairs(names) do
    local found, pkg = pcall(registry.get_package, name)
    if found then
      packages[name] = pkg
    else
      complete = false
      log:warn("Unknown Mason package: %s", name)
    end
  end
  registry_changed = false
  return names, packages, complete
end

local function configure()
  published = nil
  local names, packages, complete = inventory()
  if not has_installer then
    log:error("Mason tool installer unavailable: %s", installer)
    return packages
  end

  local entries = {}
  for _, name in ipairs(names) do
    table.insert(entries, {
      name,
      condition = function()
        if registry_changed then
          local current, _, valid = inventory()
          if not valid or not vim.deep_equal(current, published) then
            published = nil
          end
        end
        if not published or refreshing or not registry.has_package(name) or busy(registry.get_package(name)) then
          log:warn("Skipping unavailable or busy Mason package: %s", name)
          return false
        end
        return true
      end,
    })
  end

  installer.setup({
    ensure_installed = entries,
    run_on_start = false,
    auto_update = false,
    integrations = {
      ["mason-lspconfig"] = false,
      ["mason-null-ls"] = false,
      ["mason-nvim-dap"] = false,
    },
  })
  if complete then
    published = names
  else
    log:warn("Incomplete Mason inventory. Run the Neovim language server update to refresh it.")
  end
  return packages
end

local function run(pkg, action, opts, failures)
  pending = pending + 1
  local function done(success, result)
    pending = pending - 1
    if success then
      log:info("Mason %s succeeded: %s", action, pkg.name)
    else
      if failures then
        table.insert(failures, pkg.name)
      end
      log:error("Mason %s failed: %s: %s", action, pkg.name, result)
    end
  end

  local ok, err = pcall(pkg[action], pkg, opts, done)
  if not ok then
    done(false, err)
  end
end

local function clean()
  if not published or refreshing or pending > 0 then
    log:warn("Skipping Mason cleanup: inventory unavailable or operations in progress.")
    return
  end

  local names, packages, complete = inventory()
  if not complete or not vim.deep_equal(names, published) then
    published = nil
    log:warn("Skipping Mason cleanup: incomplete or changed package list.")
    return
  end

  for _, pkg in pairs(packages) do
    if busy(pkg) then
      log:warn("Skipping Mason cleanup: busy package %s", pkg.name)
      return
    end
  end

  local stale = {}
  for _, name in ipairs(registry.get_installed_package_names()) do
    local ok, pkg = pcall(registry.get_package, name)
    if not ok or busy(pkg) then
      log:warn("Skipping Mason cleanup: unknown or busy package %s", name)
      return
    end
    if not packages[name] then
      table.insert(stale, pkg)
    end
  end
  for _, pkg in ipairs(stale) do
    log:warn("Removing stale Mason package: %s", pkg.name)
    run(pkg, "uninstall", {})
  end
end

local function install(pkg, update, failures)
  if busy(pkg) then
    if failures then
      table.insert(failures, pkg.name)
    end
    return
  end
  if not pkg:is_installed() then
    run(pkg, "install", {}, failures)
  elseif update or nvim.lsp.automatic_update then
    local latest = pkg:get_latest_version()
    if latest ~= pkg:get_installed_version() then
      run(pkg, "install", { version = latest }, failures)
    end
  end
end

local function refresh(update, sync)
  if refreshing or pending > 0 then
    if sync then
      error("Mason is busy")
    end
    log:warn("Mason is busy. Retry the update when it finishes.")
    return
  end

  refreshing = true
  if sync then
    published = nil
    local response
    local ok, err = pcall(registry.update, function(success, result)
      response = { success, result }
    end)
    local finished = ok and vim.wait(30000, function()
      return response ~= nil
    end)
    refreshing = false
    assert(ok, err)
    assert(finished, "Registry update timed out or interrupted")
    if not response[1] then
      error(vim.inspect(response[2]))
    end

    local packages = configure()
    assert(published, "Incomplete package list")
    local failures = {}
    for name, pkg in pairs(packages) do
      local checked, reason = pcall(install, pkg, true, failures)
      if not checked then
        table.insert(failures, ("%s: %s"):format(name, reason))
      end
    end
    assert(
      vim.wait(300000, function()
        return pending == 0
      end),
      "Package update timed out or interrupted"
    )
    assert(#failures == 0, "Failed or busy packages: " .. table.concat(failures, ", "))
    return
  end

  local function done(success, result)
    refreshing = false
    if not success then
      published = nil
      log:error("Mason registry refresh failed: %s", result)
      return
    end

    local packages = configure()
    if update then
      if not published then
        log:warn("Cannot update Mason tools: incomplete package list.")
        return
      end
      vim.cmd("MasonToolsUpdate")
      return
    end

    if published then
      clean()
    end
    for name, pkg in pairs(packages) do
      local ok, err = pcall(install, pkg)
      if not ok then
        log:error("Failed to check Mason package %s: %s", name, err)
      end
    end
  end

  local ok, err = pcall(update and registry.update or registry.refresh, vim.schedule_wrap(done))
  if not ok then
    done(false, err)
  end
end

function M.setup(startup)
  configure()
  vim.api.nvim_create_user_command("MasonToolsClean", clean, { force = true })
  if startup then
    refresh(false, false)
  end
end

function M.update(sync)
  refresh(true, sync)
end

return M
