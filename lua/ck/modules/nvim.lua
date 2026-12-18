local M = {}

function M.rebuild_latest_neovim()
  require("ck.modules.terminal").open({
    name = "rebuild",
    cmd = { "./utils/install-latest-neovim.sh" },
    cwd = get_config_dir(),
    close_on_exit = false,
  })
end

function M.update()
  vim.cmd([[Lazy update]])
  -- vim.cmd([[Lazy sync]])
  M.update_language_servers()
end

function M.update_sync()
  local failures = {}
  local function step(name, fn)
    local ok, err = pcall(fn)
    if not ok then
      table.insert(failures, ("%s: %s"):format(name, err))
    end
  end

  step("Configuration", function()
    require("ck"):update()
  end)

  step("Lazy", function()
    local runner = require("lazy.manage").update({ show = false })
    assert(
      vim.wait(300000, function()
        return not runner:is_running()
      end),
      "Plugin update timed out or interrupted"
    )

    local failed = {}
    for _, plugin in ipairs(require("lazy").plugins()) do
      if require("lazy.core.plugin").has_errors(plugin) then
        table.insert(failed, plugin.name)
      end
    end
    assert(#failed == 0, "Plugin updates failed: " .. table.concat(failed, ", "))
  end)

  step("Mason", function()
    require("ck.lsp").setup(true)
    require("ck.lsp.mason").update(true)
  end)

  step("Treesitter", function()
    local treesitter = require("nvim-treesitter")
    local install = require("ck.plugins.treesitter").install_task
    if install then
      assert(install:wait(300000), "Parser installation failed")
    end
    assert(treesitter.update():wait(300000), "Parser update failed")
  end)

  if #failures > 0 then
    vim.api.nvim_echo({ { table.concat(failures, "\n") } }, true, { err = true })
    vim.cmd("cquit!")
    return
  end
  vim.cmd("qa!")
end

function M.rebuild_and_update()
  require("ck"):update()
  M.rebuild_latest_neovim()
  M.update()
end

function M.update_language_servers()
  require("ck.lsp").setup(true)
  require("ck.lsp.mason").update(false)
  vim.cmd([[TSUpdate]])
end

function M.setup()
  require("ck.setup").init({
    commands = {
      {
        "LvimHeadlessUpdate",
        function()
          M.update_sync()
        end,
      },
      {
        "NvimHeadlessUpdate",
        function()
          M.update_sync()
        end,
      },
    },
    wk = function(_, categories, fn)
      ---@type WKMappings
      return {
        {
          fn.wk_keystroke({ categories.NEOVIM, "n" }),
          function()
            require("snacks").win({
              file = vim.api.nvim_get_runtime_file("doc/news.txt", false)[1],
              width = 0.6,
              height = 0.6,
              wo = {
                spell = false,
                wrap = false,
                signcolumn = "yes",
                statuscolumn = " ",
                conceallevel = 3,
              },
            })
          end,
          desc = "news",
        },
        {
          fn.wk_keystroke({ categories.NEOVIM, "r" }),
          function()
            M.rebuild_latest_neovim()
          end,
          desc = "install latest neovim",
        },
        {
          fn.wk_keystroke({ categories.NEOVIM, "l" }),
          function()
            M.update_language_servers()
          end,
          desc = "update language servers",
        },
        {
          fn.wk_keystroke({ categories.NEOVIM, "u" }),
          function()
            M.update()
          end,
          desc = "update",
        },
        {
          fn.wk_keystroke({ categories.NEOVIM, "R" }),
          function()
            M.rebuild_and_update()
          end,
          desc = "rebuild and update everything",
        },
        {
          fn.wk_keystroke({ categories.NEOVIM, "g" }),
          function()
            require("ck"):update()
          end,
          desc = "git update config repository",
        },
        {
          fn.wk_keystroke({ categories.NEOVIM, "Q" }),
          function()
            -- require("ck.config"):reload()
            vim.cmd([[restart]])
          end,
          desc = "reload configuration",
        },

        {
          fn.wk_keystroke({ categories.NEOVIM, categories.LOGS }),
          group = "logs",
          mode = { "n", "v" },
        },
        {
          fn.wk_keystroke({ categories.NEOVIM, categories.LOGS, "o" }),
          function()
            nvim.fn.toggle_log_view(require("ck.log"):get_log_filepath())
          end,
          desc = "view log",
        },
        {
          fn.wk_keystroke({ categories.NEOVIM, categories.LOGS, "e" }),
          function()
            vim.cmd(("edit %s"):format(require("ck.log"):get_log_filepath()))
          end,
          desc = "open the logfile",
        },
        {
          fn.wk_keystroke({ categories.NEOVIM, categories.LOGS, "X" }),
          function()
            require("ck.log"):truncate_logfile(require("ck.log"):get_log_filepath())
            require("ck.log"):truncate_logfile(require("ck.log"):get_nvim_logfile_path())
          end,
          desc = "delete the logfiles",
        },
        {
          fn.wk_keystroke({ categories.NEOVIM, categories.LOGS, "n" }),
          function()
            nvim.fn.toggle_log_view(require("ck.log"):get_nvim_logfile_path())
          end,
          desc = "view neovim log",
        },
        {
          fn.wk_keystroke({ categories.NEOVIM, categories.LOGS, "N" }),
          function()
            vim.cmd(("edit %s"):format(require("ck.log"):get_nvim_logfile_path()))
          end,
          desc = "open the neovim logfile",
        },
        {
          fn.wk_keystroke({ categories.NEOVIM, categories.LOGS, "l" }),
          function()
            vim.ui.select(vim.tbl_keys(require("ck.log").levels), {
              prompt = "Log Level",
            }, function(level)
              if not level then
                return
              end

              require("ck.log"):set_log_level(level)
            end)
          end,
          desc = "set log level",
        },
      }
    end,
  })
end

return M
