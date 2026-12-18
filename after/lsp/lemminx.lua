---@type vim.lsp.ClientConfig
return {
  override = function(config)
    -- TODO: @cenk1cenk2 drop the guard once schema-companion.nvim ships the lemminx adapter, https://github.com/cenk1cenk2/schema-companion.nvim/pull/36
    if not require("schema-companion").adapters.lemminx then
      return config
    end

    return require("schema-companion").setup_client(
      require("schema-companion").adapters.lemminx.setup({
        sources = {
          require("schema-companion").sources.lsp.setup(),
          {
            name = "XSD",
            get_schemas = function(_, _, bufnr)
              local root = vim.fs.root(bufnr, ".git")
              if not root then
                return {}
              end

              local result = vim.system({ "git", "ls-files", "--cached", "--others", "--exclude-standard", "*.xsd" }, { cwd = root, text = true }):wait()

              return vim.tbl_map(function(file)
                return { name = file, uri = vim.uri.from_fname(vim.fs.joinpath(root, file)), source = "XSD" }
              end, vim.split(result.stdout or "", "\n", { trimempty = true }))
            end,
          },
          require("schema-companion").sources.none.setup(),
        },
      }),
      config
    )
  end,
  settings = {
    xml = {
      fileAssociations = {
        { pattern = "pom.xml", systemId = "https://maven.apache.org/xsd/maven-4.0.0.xsd" },
        { pattern = "**/.m2/settings.xml", systemId = "https://maven.apache.org/xsd/settings-1.2.0.xsd" },
      },
    },
  },
}
