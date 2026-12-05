local M = {}

local skip_internal = {
  ["lzn-auto-require"] = true,
  ["nvim-treesitter-grammars"] = true,
  ["rtp-nvim"] = true,
}

local function scan_dir(path)
  local items = {}
  local handle = vim.uv.fs_scandir(path)
  if not handle then
    return items
  end
  while true do
    local name, kind = vim.uv.fs_scandir_next(handle)
    if not name then
      break
    end
    if (kind == "directory" or kind == "link") and not skip_internal[name] then
      items[#items + 1] = name
    end
  end
  table.sort(items)
  return items
end

function M.stats()
  local config_dir = type(_G.mnw) == "table" and _G.mnw.configDir or nil
  if not config_dir then
    return { loaded = 0, count = 0, eager = {}, opt_loaded = {}, opt_pending = {} }
  end

  local start_dir = config_dir .. "/pack/mnw/start"
  local opt_dir = config_dir .. "/pack/mnw/opt"
  local eager = scan_dir(start_dir)
  local opt = scan_dir(opt_dir)

  local loaded_rtp = {}
  local opt_prefix = opt_dir .. "/"
  for _, path in ipairs(vim.api.nvim_list_runtime_paths()) do
    if vim.startswith(path, opt_prefix) then
      local name = path:sub(#opt_prefix + 1):match("^([^/]+)")
      if name then
        loaded_rtp[name] = true
      end
    end
  end

  local opt_loaded, opt_pending = {}, {}
  for _, name in ipairs(opt) do
    if loaded_rtp[name] then
      opt_loaded[#opt_loaded + 1] = name
    else
      opt_pending[#opt_pending + 1] = name
    end
  end

  return {
    loaded = #eager + #opt_loaded,
    count = #eager + #opt,
    eager = eager,
    opt_loaded = opt_loaded,
    opt_pending = opt_pending,
  }
end

_G.__michi_plugin_stats = M.stats

return M
