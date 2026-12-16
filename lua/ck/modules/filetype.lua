local M = {}

function M.setup()
  vim.filetype.add({
    extension = {
      ["j2"] = function()
        return "jinja"
      end,
      ["tf"] = "terraform",
      ["tfvars"] = "terraform",
      ["http"] = "http",
    },
    filename = {
      -- [".editorconfig"] = "toml",
      [".rgignore"] = "gitignore",
      [".npmignore"] = "gitignore",
      [".prettierignore"] = "gitignore",
      [".eslintignore"] = "gitignore",
      [".dockerignore"] = "gitignore",
      ["tsconfig.json"] = "jsonc",
      [".prettierrc"] = "json",
      [".eslintrc"] = "json",
      [".babelrc"] = "json",
      [".gitlab-ci.yml"] = "yaml.gitlab-ci",
    },
    pattern = {
      [".*%.g?o?tm?pl"] = function(path)
        local chart, file = M.chart_root(path)

        if chart or (not file and path:find("/templates/")) then
          return "helm"
        end

        return "gotmpl"
      end,
      ["Dockerfile.*"] = function(path)
        if path:find("%.dockerignore$") then
          return "gitignore"
        end

        return "dockerfile"
      end,
      [".*%.dockerignore"] = "gitignore",
      ["neomutt-.*"] = "markdown",
      [".*%.ya?ml"] = function(path)
        local name = vim.fs.basename(path)
        local chart, file = M.chart_root(path)

        if (chart and vim.fs.relpath(chart, file):find("^templates/")) or (not file and path:find("/templates/")) then
          return "helm"
        elseif chart and vim.fs.dirname(file) == chart and (name:match("^values%.ya?ml$") or name:match("^values[._-].+%.ya?ml$")) then
          return "yaml.helm-values"
        elseif name:find("%.gitlab%-ci%.") or path:find("/.gitlab/ci/", 1, true) then
          return "yaml.gitlab-ci"
        elseif name:find("compose") then
          return "yaml.compose"
        elseif not chart then
          local root = vim.fs.root(path, { "ansible.cfg", ".ansible-lint", ".vault-password" })

          if root and M.is_ansible(vim.fs.relpath(root, path)) then
            return "yaml.ansible"
          end
        end

        return "yaml"
      end,
    },
  })
end

function M.is_ansible(relative)
  local name = vim.fs.basename(relative):gsub("%.ya?ml$", "")
  local play = vim.tbl_contains({ "deploy", "provision", "site", "playbook" }, name)
  for dir in relative:gmatch("([^/]+)/") do
    if vim.tbl_contains({ "environments", "vars", "group_vars", "host_vars", "files", "templates", "defaults", "inventory", "inventories", "meta" }, dir) then
      return false
    end
    if vim.tbl_contains({ "tasks", "handlers", "playbooks" }, dir) then
      play = true
    end
  end

  if ("/" .. relative):find("/molecule/", 1, true) then
    return vim.tbl_contains({ "converge", "prepare", "verify", "cleanup", "create", "destroy" }, name)
  end

  return play
end

--- Finds the chart a buffer belongs to, returned as `root, path`, where `path` is the file the lookup ran on.
--- Virtual buffers (`diffview://`, `gitsigns://`) keep the repository-relative path at the end of their name, so the
--- longest tail of the name whose directory exists in the cwd's repository stands in for it; `path` is nil when no tail does.
function M.chart_root(path)
  if vim.uv.fs_stat(vim.fs.dirname(path)) then
    return vim.fs.root(path, { "Chart.yaml" }), path
  end

  local repo = vim.fs.root(vim.fn.getcwd(), ".git") or vim.fn.getcwd()
  local segments = vim.split(path, "/", { trimempty = true })

  for i = 1, #segments - 1 do
    local tail = vim.fs.joinpath(repo, table.concat(segments, "/", i))
    local root = vim.uv.fs_stat(vim.fs.dirname(tail)) and vim.fs.root(tail, { "Chart.yaml" })

    if root then
      return root, tail
    end
  end
end

return M
