local M = {}
local startup_ms
local dashboard_start = vim.uv.hrtime()
local namespace = vim.api.nvim_create_namespace("dashboard_portrait")
local installed = {}
local image
local stats_mod = require("makima_dashboard.stats")

local shortcuts = {
  { "f", "󰈞", "Find files", ":lua Snacks.picker.files()" },
  { "g", "󰱼", "Search text", ":lua Snacks.picker.grep()" },
  { "e", "󰙅", "Explore files", ":Oil" },
  { "r", "", "Recent files", ":lua Snacks.picker.recent()" },
  { "p", "", "Projects", ":lua Snacks.picker.projects()" },
  { "s", "", "Restore session", ":lua require('persistence').load()" },
  { "n", "", "New buffer", ":ene | startinsert" },
  { "q", "󰈆", "Quit", ":qa" },
}

-- Snacks owns the buffer, dimensions, resizing, cursor, and action mappings.
-- Overlay one precolored chunk list per row after Snacks writes the buffer.
local function paint(dashboard, height)
  vim.api.nvim_create_autocmd("User", {
    pattern = "SnacksDashboardUpdatePost",
    once = true,
    group = dashboard.augroup,
    callback = function()
      local buf = dashboard.buf
      local tick = vim.api.nvim_buf_get_changedtick(buf)
      vim.schedule(function()
        if not vim.api.nvim_buf_is_valid(buf) or vim.api.nvim_buf_get_changedtick(buf) ~= tick then return end
        local art = require("makima_dashboard.art.h" .. height)
        if not installed[art] then
          for name, style in pairs(art.styles) do
            vim.api.nvim_set_hl(0, name, style)
          end
          installed[art] = true
        end
        for y, chunks in ipairs(art.rows) do
          vim.api.nvim_buf_set_extmark(buf, namespace, dashboard.row + y - 1, 0, {
            virt_text = chunks,
            virt_text_win_col = math.floor(dashboard.col),
          })
        end
      end)
    end,
  })
end

local function centered(text, width)
  return (" "):rep(math.max(0, math.floor((width - vim.api.nvim_strwidth(text)) / 2))) .. text
end

local function stats()
  local plugins = stats_mod.stats()
  local count = ("%d/%d"):format(plugins.loaded, plugins.count)
  return count, startup_ms and (" plugins  ·  %.2f ms"):format(startup_ms) or " plugins"
end

local function text_sections(dashboard)
  local size = dashboard:size()
  local gap = size.width >= 110 and 6 or 2
  local art_width, height
  local available_height = math.max(size.height * 0.91, math.min(21, size.height - 2))
  for _, tile in ipairs(require("makima_dashboard.art")) do
    local h, w = tile.height, tile.width
    if h <= available_height and w + gap * 2 + 1 + 37 <= size.width - 4 then
      height, art_width = h, w
      break
    end
  end
  height = height or math.min(30, math.max(10, size.height - 2))
  local left = art_width and art_width + 2 * gap + 1 or 0
  local width = math.min(math.max(48, math.floor((art_width or 48) * 1.35)), math.max(1, size.width - left - 2))
  dashboard.opts.width = left + width
  vim.api.nvim_buf_clear_namespace(dashboard.buf, namespace, 0, -1)
  if art_width then paint(dashboard, height) end

  local rows = {}
  for y = 1, height do
    local prefix = {}
    if art_width then
      prefix = { { (" "):rep(art_width + gap) }, { "│", hl = "Comment" }, { (" "):rep(gap) } }
    end
    rows[y] = { text = prefix }
  end
  local function put(y, text, hl)
    table.insert(rows[y].text, { text, hl = hl })
  end
  local cyan, blue = "SnacksDashboardIcon", "SnacksDashboardHeader"
  local first = 1
  if height >= 14 then
    local sys, runtime = "SYS.01 // ONLINE", "RUNTIME // " .. (jit and "LUAJIT" or "LUA")
    if width < #sys + #runtime + 1 then runtime = "" end
    if width < #sys then sys = "SYS.01" end
    put(1, sys .. (" "):rep(math.max(1, width - #sys - #runtime)) .. runtime, cyan)
    local start = math.max(2, math.floor(height * 0.08) + 1)
    local lettering
    if height >= 18 then
      for _, variant in ipairs(require("makima_dashboard.art.banner")) do
        if variant.width <= width then
          lettering = variant
          break
        end
      end
    end
    if lettering then
      local ink = vim.api.nvim_get_hl(0, { name = cyan, link = false }).fg
      vim.api.nvim_set_hl(0, "DashboardBannerStroke", { fg = ink, sp = ink, underline = true })
      local margin = math.floor((width - lettering.width) / 2)
      local plain = vim.env.NVIM_PLAIN_ICONS == "1"
      for i, runs in ipairs(lettering.rows) do
        local col = 0
        local y = start + i - 1
        for _, run in ipairs(runs) do
          local x, length = margin + run[1], run[2]
          put(y, (" "):rep(x - col))
          local stroke = "□"
          if length >= 2 then
            local inside = ("🮀🮁"):rep(length)
            inside = vim.fn.strcharpart(inside, 0, length - 2)
            stroke = plain and ("┌" .. ("─"):rep(length - 2) .. "┐") or ("🭽" .. inside .. "🭾")
          end
          put(y, stroke, "DashboardBannerStroke")
          col = x + length
        end
      end
    else
      put(start, centered("NEOVIM", width), cyan)
    end
    local subtitle = math.max(start + (lettering and #lettering.rows or 1), math.floor(height * 0.29))
    local title = width >= 32 and "S Y S T E M S   I D E" or "SYSTEMS IDE"
    local rule = ("─"):rep(math.max(0, math.floor((width - #title - 4) / 2)))
    put(subtitle, rule .. "  ", "Comment")
    put(subtitle, title, cyan)
    put(subtitle, "  " .. rule, "Comment")
    first = math.max(subtitle + 1, math.floor(height * 0.37))
  elseif height >= 11 then
    put(1, centered("NEOVIM", width), cyan)
    first = 2
  end

  local last = math.max(first + #shortcuts - 1, math.floor(height * 0.81))
  local indent = width >= 26 and (" "):rep(math.floor(width * 0.15)) or ""
  local plain = width < 26 or vim.env.NVIM_PLAIN_ICONS == "1"
  for i, shortcut in ipairs(shortcuts) do
    local y = first + math.floor((i - 1) * (last - first) / (#shortcuts - 1) + 0.5)
    local key, icon, label, action = unpack(shortcut)
    rows[y].key, rows[y].action = key, action
    local prefix = indent .. (plain and "" or icon .. "  ")
    put(y, prefix, blue)
    put(y, label, "SnacksDashboardDesc")
    local space = math.max(1, math.floor(width * 0.80) - vim.api.nvim_strwidth(prefix) - #label)
    put(y, (" "):rep(space) .. "[" .. key .. "]", blue)
  end
  local count, details = stats()
  local footer = count .. details
  put(math.max(last + 1, math.floor(height * 0.91)), centered(footer, width), blue)
  if height >= 18 and height - 2 > last + 1 then put(height - 1, ("─"):rep(width), "Comment") end
  local motto = width >= 36 and "E N T R O P Y   A L W A Y S   W I N S" or "ENTROPY ALWAYS WINS"
  put(height, centered(motto, width), cyan)
  return rows
end

local function image_sections(dashboard, layout)
  local api, buf = vim.api, dashboard.buf
  local width, height = layout.cols, layout.rows
  local function x(pixel) return math.floor((pixel - 196) * width / 1280) end
  local function y(pixel) return math.floor((pixel - 82) * height / 768) + 1 end
  dashboard.opts.width = width
  api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
  local rows = {}
  for i = 1, height do
    rows[i] = { text = (" "):rep(width) }
  end
  local menu_y = { 371, 416, 462, 507, 553, 598, 644, 690 }
  for i, shortcut in ipairs(shortcuts) do
    local key, _, label, action = unpack(shortcut)
    local text = label .. " [" .. key .. "]"
    local lead = x(938)
    rows[y(menu_y[i])] = {
      text = (" "):rep(lead) .. text .. (" "):rep(width - lead - #text),
      key = key,
      action = action,
    }
  end

  local stats_row = y(762)
  local count, details = stats()
  local stats_col = x(1169) - math.floor(vim.api.nvim_strwidth(count .. details) / 2)
  rows[stats_row].text = {
    { (" "):rep(stats_col) }, { count, "DashboardStatsCount" }, { details, "DashboardStatsDetails" },
  }

  api.nvim_create_autocmd("User", {
    pattern = "SnacksDashboardUpdatePost",
    group = dashboard.augroup,
    once = true,
    callback = function()
      local col = math.floor(dashboard.col)
      image.draw(buf, dashboard.row, col, layout, stats_row, stats_col)
      local focused_row = vim.api.nvim_win_get_cursor(dashboard.win)[1]
      vim.api.nvim_create_autocmd("CursorMoved", {
        group = dashboard.augroup,
        buffer = buf,
        callback = function()
          local row = vim.api.nvim_win_get_cursor(dashboard.win)[1]
          if row == focused_row then return end
          focused_row = row
          api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
          api.nvim_buf_set_extmark(buf, namespace, row - 1, 0, {
            virt_text = { { "›", "DashboardStatsCount" } },
            virt_text_win_col = col + x(935),
            priority = 200,
          })
        end,
      })
      vim.keymap.set("n", "<LeftMouse>", function()
        local mouse = vim.fn.getmousepos()
        if mouse.winid ~= dashboard.win or mouse.wincol <= col + x(951) or mouse.wincol > col + x(1390) then
          return
        end
        local item = rows[mouse.line - dashboard.row]
        if item and item.action then dashboard:action(item.action) end
      end, { buffer = buf, nowait = true, desc = "Dashboard action" })
    end,
  })
  return rows
end

function M.sections(dashboard)
  image = image or require("makima_dashboard.image")
  vim.wo[dashboard.win][0].scrolloff = 0
  vim.api.nvim_clear_autocmds({ group = dashboard.augroup, buffer = dashboard.buf, event = "CursorMoved" })
  vim.api.nvim_create_autocmd("User", {
    group = dashboard.augroup,
    pattern = "SnacksDashboardUpdatePost",
    once = true,
    callback = function()
      vim.api.nvim_win_call(dashboard.win, function()
        local view = vim.fn.winsaveview()
        view.topline, view.leftcol = 1, 0
        vim.fn.winrestview(view)
      end)
    end,
  })
  local layout = image.layout(dashboard.win)
  if layout then
    return image_sections(dashboard, layout)
  end
  if image.reset(dashboard.buf) then
    pcall(vim.keymap.del, "n", "<LeftMouse>", { buffer = dashboard.buf })
  end
  return text_sections(dashboard)
end

M.opts = { enabled = vim.fn.argc(-1) == 0, sections = M.sections }

function M.init()
  local aug = vim.api.nvim_create_augroup("MakimaDashboard", { clear = true })
  vim.api.nvim_create_autocmd("User", {
    group = aug,
    pattern = "SnacksDashboardOpened",
    callback = function()
      local win, buf = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
      if not image or vim.api.nvim_win_get_config(win).relative ~= "" or not image.layout(win) then return end
      local cmdheight, ruler = vim.o.cmdheight, vim.o.ruler
      local function hide_chrome()
        vim.o.cmdheight, vim.o.ruler = 0, false
        vim.schedule(function()
          if vim.api.nvim_get_current_buf() == buf then Snacks.dashboard.update() end
        end)
      end
      local function restore_chrome()
        if vim.o.cmdheight == 0 then vim.o.cmdheight = cmdheight end
        if not vim.o.ruler then vim.o.ruler = ruler end
      end
      hide_chrome()
      vim.api.nvim_create_autocmd("BufEnter", { buffer = buf, callback = hide_chrome })
      vim.api.nvim_create_autocmd("BufLeave", {
        buffer = buf,
        callback = function()
          vim.schedule(function()
            local current = vim.api.nvim_get_current_win()
            if vim.api.nvim_win_get_buf(current) ~= buf and vim.api.nvim_win_get_config(current).relative == "" then
              restore_chrome()
            end
          end)
        end,
      })
    end,
  })
  local function highlights()
    vim.api.nvim_set_hl(0, "SnacksDashboardNormal", { fg = "#a9c2e7", bg = "#0f1218" })
    vim.api.nvim_set_hl(0, "DashboardStatsCount", { fg = "#a4eff5" })
    vim.api.nvim_set_hl(0, "DashboardStatsDetails", { fg = "#a9c2e7" })
  end
  highlights()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = aug,
    callback = function()
      highlights()
      installed = {}
      local dashboard = package.loaded["snacks.dashboard"]
      if dashboard then vim.schedule(dashboard.update) end
    end,
  })
  vim.api.nvim_create_autocmd("VimEnter", {
    group = aug,
    once = true,
    callback = function()
      if vim.v.starttime then
        local seconds, microseconds = vim.uv.gettimeofday()
        startup_ms = (seconds * 1e6 + microseconds - vim.v.starttime / 1e3) / 1e3
      else
        startup_ms = (vim.uv.hrtime() - dashboard_start) / 1e6
      end

      local dashboard = package.loaded["snacks.dashboard"]
      if dashboard then
        vim.schedule(dashboard.update)
      end
    end,
  })
end

return M
