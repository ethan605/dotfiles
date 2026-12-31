vim.lsp.config("*", require("lsp.common"))

vim.lsp.config.basedpyright = require("lsp.basedpyright")
vim.lsp.config.bashls = require("lsp.bashls")
vim.lsp.config.clangd = require("lsp.clangd")
vim.lsp.config.cypher_ls = require("lsp.cypher_ls")
vim.lsp.config.docker_compose = require("lsp.docker_compose")
vim.lsp.config.dockerls = require("lsp.dockerls")
vim.lsp.config.dts_lsp = require("lsp.dts_lsp")
vim.lsp.config.eslint = require("lsp.eslint")
vim.lsp.config.gopls = require("lsp.gopls")
vim.lsp.config.html = require("lsp.html")
vim.lsp.config.jsonls = require("lsp.jsonls")
vim.lsp.config.jsonnet_ls = require("lsp.jsonnet_ls")
vim.lsp.config.ltex_plus = require("lsp.ltex_plus")
vim.lsp.config.luals = require("lsp.luals")
vim.lsp.config.nginx = require("lsp.nginx")
vim.lsp.config.nil_ls = require("lsp.nil_ls")
vim.lsp.config.pyright = require("lsp.pyright")
vim.lsp.config.pytest_lsp = require("lsp.pytest_lsp")
vim.lsp.config.ruff = require("lsp.ruff")
vim.lsp.config.rust_analyzer = require("lsp.rust_analyzer")
vim.lsp.config.sqls = require("lsp.sqls")
vim.lsp.config.tailwindcss = require("lsp.tailwindcss")
vim.lsp.config.terraformls = require("lsp.terraformls")
vim.lsp.config.vtsls = require("lsp.vtsls")
vim.lsp.config.vimls = require("lsp.vimls")
vim.lsp.config.yamlls = require("lsp.yamlls")

-- vim.lsp.config.harper = require("lsp.harper")
-- vim.lsp.config.postgres_lsp = require("lsp.postgres_lsp") -- @TODO: revisit later when it's more mature
-- vim.lsp.config.pyrefly = require("lsp.pyrefly") -- @TODO: revisit later when it's more stable
-- vim.lsp.config.solargraph = require("lsp.solargraph") -- @TODO deprecate
-- vim.lsp.config.sqruff = require("lsp.sqruff") -- @TODO revisit later
-- vim.lsp.config.tsls = require("lsp.tsls") -- TODO deprecate

vim.lsp.enable({
  "basedpyright",
  "bashls",
  "clangd",
  "cypher_ls",
  "docker_compose",
  "dockerls",
  "dts_lsp",
  "eslint",
  "gopls",
  "html",
  "jsonls",
  "jsonnet_ls",
  "ltex_plus",
  "luals",
  "nginx",
  "nil_ls",
  "pytest_lsp",
  "ruff",
  "rust_analyzer",
  "tailwindcss",
  "terraformls",
  "vtsls",
  "vimls",
  "yamlls",

  -- "harper", -- on demand
  -- "postgres_lsp", -- not mature enough
  -- "pyrefly", -- not stable enough
  -- "pyright",
  -- "solargraph",
  -- "sqls", -- temp
  -- "sqruff", -- need fine tunes
  -- "tsls",
})

vim.diagnostic.config({
  virtual_lines = { current_line = true },
})
