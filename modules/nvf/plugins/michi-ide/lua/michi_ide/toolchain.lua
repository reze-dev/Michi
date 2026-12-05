local M = {}

M.NODE_LANGUAGE_SERVERS = {
  ansiblels = { "ansible-language-server", "--stdio" },
  bashls = { "bash-language-server", "start" },
  cssls = { "vscode-css-language-server", "--stdio" },
  docker_compose_language_service = { "docker-compose-langserver", "--stdio" },
  html = { "vscode-html-language-server", "--stdio" },
  jsonls = { "vscode-json-language-server", "--stdio" },
  ts_ls = { "typescript-language-server", "--stdio" },
  tsc = { "tsc", "--lsp", "--stdio" },
  vtsls = { "vtsls", "--stdio" },
  yamlls = { "yaml-language-server", "--stdio" },
}

M.NODE_WORKSPACE_MARKERS = {
  "package-lock.json",
  "yarn.lock",
  "pnpm-lock.yaml",
  "pnpm-workspace.yaml",
  "bun.lock",
  "bun.lockb",
}

function M.has_exe(bin)
  return vim.fn.executable(bin) == 1
end

function M.node_executable(root, name)
  if root then
    local path = vim.fs.joinpath(root, "node_modules", ".bin", name)
    if vim.fn.executable(path) == 1 then
      return path
    end

    local boundary = require("michi_ide.project").git_root(root) or vim.fs.root(root, M.NODE_WORKSPACE_MARKERS)
    if boundary and boundary ~= root then
      for directory in vim.fs.parents(root) do
        path = vim.fs.joinpath(directory, "node_modules", ".bin", name)
        if vim.fn.executable(path) == 1 then
          return path
        end
        if directory == boundary then
          break
        end
      end
    end
  end
  local path = vim.fn.exepath(name)
  return path ~= "" and path or nil
end

function M.is_immutable_env()
  return vim.uv.fs_stat("/etc/NIXOS") ~= nil
end

return M
