local M = {}

local function current_completion_location(context)
  if context.bufnr ~= vim.api.nvim_get_current_buf() then return false end
  local cursor = vim.api.nvim_win_get_cursor(0)
  return cursor[1] == context.cursor[1] and cursor[2] == context.cursor[2]
    and vim.api.nvim_get_current_line() == context.line
end

function M.retain_input_during_setup()
  local completion = require("blink.cmp.completion")
  local setup = completion.setup
  local pending_mode
  local observer = vim.api.nvim_create_autocmd({
    "InsertCharPre", "CmdlineChanged", "InsertLeave", "CmdlineLeave", "BufLeave",
  }, {
    callback = function(event)
      if event.event == "InsertCharPre" then
        pending_mode = "i"
      elseif event.event == "CmdlineChanged" and event.match == ":" then
        pending_mode = "c"
      else
        pending_mode = nil
      end
    end,
  })

  completion.setup = function()
    completion.setup = setup
    vim.api.nvim_del_autocmd(observer)
    setup()
    if pending_mode ~= vim.api.nvim_get_mode().mode then return end

    local char = require("blink.cmp.lib.utils").get_char_at_cursor()
    if char == "" then return end
    local trigger = require("blink.cmp.completion.trigger")
    if trigger.is_trigger_character(char) then
      trigger.show({ trigger_kind = "trigger_character", trigger_character = char })
    elseif require("blink.cmp.fuzzy").is_keyword_character(char) then
      trigger.show({ trigger_kind = "keyword" })
    end
  end
end

function M.resume_completion_when_ready(cmp)
  local trigger = require("blink.cmp.completion.trigger")
  local group = vim.api.nvim_create_augroup("BlinkLspReady", { clear = true })
  local function retry(client, buf)
    local context = trigger.context
    if not client or not context or context.bufnr ~= buf or context.mode ~= "default" then return end
    local kind = context.trigger.kind
    if kind ~= "trigger_character" and kind ~= "keyword" then return end
    if not client:supports_method("textDocument/completion", buf) then return end
    for _, other in ipairs(vim.lsp.get_clients({ bufnr = buf, method = "textDocument/completion" })) do
      if other.id ~= client.id and not other:is_stopped() then return end
    end

    vim.schedule(function()
      if client:is_stopped() or not client.attached_buffers[buf] or trigger.context ~= context
        or vim.api.nvim_get_mode().mode ~= "i" or cmp.is_visible() or not current_completion_location(context) then
        return
      end
      trigger.hide()
      trigger.show({ trigger_kind = kind, trigger_character = context.trigger.character })
    end)
  end

  vim.api.nvim_create_autocmd("LspAttach", {
    group = group,
    callback = function(event)
      retry(vim.lsp.get_client_by_id(event.data.client_id), event.buf)
    end,
  })

  vim.api.nvim_create_autocmd("LspProgress", {
    group = group,
    callback = function(event)
      local value = event.data.params.value
      if type(value) ~= "table" or value.kind ~= "end"
        or not vim.startswith(value.title or "", "Initializing JS/TS language features") then
        return
      end
      local client = vim.lsp.get_client_by_id(event.data.client_id)
      if client and (client.name == "ts_ls" or client.name == "vtsls") then
        retry(client, vim.api.nvim_get_current_buf())
      end
    end,
  })
end

function M.guard_completion_location()
  local sources = require("blink.cmp.sources.lib")
  local task = require("blink.cmp.lib.async").task
  local execute = sources.execute
  sources.execute = function(context, ...)
    if context.mode == "default" and not current_completion_location(context) then
      local abandoned = task.new(function() end)
      vim.schedule(function() abandoned:cancel() end)
      return abandoned
    end
    return execute(context, ...)
  end
end

function M.configure_lsp_completion_offsets()
  local cache = require("blink.cmp.sources.lsp.cache")
  local cache_response = cache.set
  cache.set = function(context, client, response)
    local encoding = client.offset_encoding
    if encoding and encoding ~= "utf-8" then
      local column = vim.str_utfindex(context.line, encoding, context.cursor[2], false)
      for _, item in ipairs(response.items) do
        item.cursor_column = column
      end
    end
    return cache_response(context, client, response)
  end

  local text_edits = require("blink.cmp.lib.text_edits")
  local get_edit = text_edits.get_from_item
  text_edits.get_from_item = function(item)
    local encoding = text_edits.offset_encoding_from_item(item)
    if encoding == "utf-8" or not item.textEdit then return get_edit(item) end

    local cursor = vim.api.nvim_win_get_cursor(0)[2]
    local column = vim.str_utfindex(vim.api.nvim_get_current_line(), encoding, cursor, false)
    local delta = column - item.cursor_column
    return get_edit(vim.tbl_extend("force", item, { cursor_column = cursor - delta }))
  end
end

function M.configure_semantic_brackets()
  local utils = require("blink.cmp.completion.brackets.utils")
  local task = require("blink.cmp.lib.async").task
  local timeout = require("blink.cmp.config").completion.accept.auto_brackets.semantic_token_resolution.timeout_ms

  package.loaded["blink.cmp.completion.brackets.semantic"] = function(context, filetype, item)
    local buffer = context.bufnr
    local client = item.client_id and vim.lsp.get_client_by_id(item.client_id)
    if not client or not utils.should_run_resolution(context, filetype, "semantic_token")
      or not vim.lsp.semantic_tokens.is_enabled({ bufnr = buffer, client_id = client.id })
      or not (client:supports_method("textDocument/semanticTokens/full", buffer)
        or client:supports_method("textDocument/semanticTokens/range", buffer))
      or vim.snippet.active() then
      return task.identity(false)
    end

    local window = vim.api.nvim_get_current_win()
    local cursor = vim.api.nvim_win_get_cursor(window)
    local row, column = cursor[1] - 1, cursor[2]
    local tick = vim.api.nvim_buf_get_changedtick(buffer)
    return task.new(function(resolve)
      local listener
      local function finish(added)
        if not listener then return end
        vim.api.nvim_del_autocmd(listener)
        listener = nil
        resolve(added)
      end
      listener = vim.api.nvim_create_autocmd({ "LspTokenUpdate", "BufLeave", "BufWipeout", "InsertLeave" }, {
        buf = buffer,
        callback = function(event)
          if event.event ~= "LspTokenUpdate" then
            finish(false)
            return
          end
          local token = event.data.token
          if event.data.client_id ~= client.id or (token.type ~= "function" and token.type ~= "method")
            or token.line ~= row or token.end_line ~= row or token.start_col >= column or token.end_col ~= column then
            return
          end
          vim.schedule(function()
            if not listener then return end
            if vim.api.nvim_get_current_win() ~= window or vim.api.nvim_get_current_buf() ~= buffer
              or vim.api.nvim_buf_get_changedtick(buffer) ~= tick
              or not vim.deep_equal(vim.api.nvim_win_get_cursor(window), cursor) then
              finish(false)
              return
            end
            local pair = utils.get_for_filetype(filetype, item)
            vim.cmd.undojoin()
            vim.api.nvim_buf_set_text(buffer, row, column, row, column, { pair[1] .. pair[2] })
            vim.api.nvim_win_set_cursor(window, { cursor[1], column + #pair[1] })
            finish(true)
          end)
        end,
      })
      vim.defer_fn(function() finish(false) end, timeout)
    end)
  end
end

function M.preserve_call_arguments(context, items)
  local kinds = vim.lsp.protocol.CompletionItemKind
  for _, item in ipairs(items) do
    local edit = item.textEdit
    if (item.kind == kinds.Function or item.kind == kinds.Method or item.kind == kinds.Constructor)
      and type(edit) == "table" and type(edit.newText) == "string" then
      local range = edit.replace or edit.range
      local text = edit.newText:gsub("%$0$", "")
      local name = text:match("^([%a_][%w_]*)%b()$") or text:match("^[%a_][%w_]*$")
      if name and range and (edit.replace or name ~= edit.newText) and range["end"].line == context.cursor[1] - 1 then
        local client = vim.lsp.get_client_by_id(item.client_id)
        local last = vim.str_byteindex(context.line, client and client.offset_encoding or "utf-8",
          range["end"].character, false)
        if context.line:sub(last + 1, last + 1) == "(" then
          item.textEdit = { range = range, newText = name }
          item.insertTextFormat = vim.lsp.protocol.InsertTextFormat.PlainText
        end
      end
    end
  end
  return items
end

function M.accept_with_undo(action)
  return function(cmp)
    local item = cmp.get_selected_item()
    if not item and action == "select_and_accept" then
      item = cmp.get_items()[1]
    end
    local accepted = cmp[action]()
    if accepted and item and item.insertTextFormat == vim.lsp.protocol.InsertTextFormat.Snippet then
      vim.o.undolevels = vim.o.undolevels
    end
    return accepted
  end
end

function M.buffer_sources()
  local scopes = {}
  local go_workspaces = {}
  local workspace_watchers = {}
  local gowork = vim.env.GOWORK
  local project = require("michi_ide.project")
  local function canonical(path)
    return vim.uv.fs_realpath(path) or vim.fs.normalize(path)
  end
  local function invalidate_workspace(path)
    go_workspaces[path] = nil
    scopes = {}
  end
  local function watch_workspace(path)
    if workspace_watchers[path] then return end
    local watcher = vim.uv.new_fs_event()
    if not watcher then return end
    local filename = vim.fs.basename(path)
    local started = watcher:start(vim.fs.dirname(path), {}, vim.schedule_wrap(function(err, changed)
      if not err and (not changed or changed == filename) then invalidate_workspace(path) end
    end))
    if not started then
      watcher:close()
      return
    end
    workspace_watchers[path] = watcher
  end
  local function go_scope(file)
    local module = vim.fs.root(file, "go.mod")
    local work = vim.env.GOWORK
    if not module or work == "off" then return module end
    if not work or work == "" or work == "auto" then
      local root = vim.fs.root(file, "go.work")
      work = root and vim.fs.joinpath(root, "go.work")
    end
    if not work or vim.fn.isabsolutepath(work) == 0 then return module end
    work = canonical(work)
    local state = go_workspaces[work]
    if not state and vim.fn.executable("go") == 1 then
      watch_workspace(work)
      state = { members = {} }
      go_workspaces[work] = state
      local directory = vim.fs.dirname(work)
      vim.system({ "go", "work", "edit", "-json", work }, {
        cwd = directory, env = { GOTOOLCHAIN = "local" }, text = true,
      }, vim.schedule_wrap(function(result)
        if go_workspaces[work] ~= state or result.code ~= 0 then return end
        local ok, data = pcall(vim.json.decode, result.stdout or "")
        if not ok or type(data) ~= "table" or not vim.islist(data.Use) then return end
        for _, use in ipairs(data.Use) do
          local path = use.DiskPath
          if vim.fn.isabsolutepath(path) == 0 then path = vim.fs.joinpath(directory, path) end
          state.members[canonical(path)] = true
        end
        scopes = {}
      end))
    end
    return state and state.members[canonical(module)] and work or module
  end
  local group = vim.api.nvim_create_augroup("CompletionBufferScope", { clear = true })
  vim.api.nvim_create_autocmd({ "BufFilePost", "FileType", "BufWipeout", "LspAttach", "LspDetach" }, {
    group = group,
    callback = function(event) scopes[event.buf] = nil end,
  })
  local function reset_scopes() scopes = {} end
  vim.api.nvim_create_autocmd("DirChanged", {
    group = group,
    callback = reset_scopes,
  })
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = group,
    pattern = project.marker_names(),
    callback = function(event)
      if vim.fs.basename(event.file) == "go.work" then
        invalidate_workspace(canonical(vim.api.nvim_buf_get_name(event.buf)))
      end
      reset_scopes()
    end,
  })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = function()
      for _, watcher in pairs(workspace_watchers) do watcher:close() end
      workspace_watchers = {}
    end,
  })
  local function scope(buf)
    if not scopes[buf] then
      local file = vim.api.nvim_buf_get_name(buf)
      scopes[buf] = (vim.bo[buf].filetype == "go" and go_scope(file)) or vim.api.nvim_buf_call(buf, project.root)
    end
    return scopes[buf]
  end
  return function()
    local current = vim.api.nvim_get_current_buf()
    if vim.api.nvim_buf_get_name(current) == "" then return { current } end
    local filetype = vim.bo.filetype
    if filetype == "go" and gowork ~= vim.env.GOWORK then
      gowork = vim.env.GOWORK
      reset_scopes()
    end
    local buffers = { current }
    local root
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if buf ~= current and vim.api.nvim_buf_is_loaded(buf) then
        local options = vim.bo[buf]
        if options.buflisted and options.buftype == "" and options.filetype == filetype
          and not vim.b[buf].bigfile and vim.api.nvim_buf_get_name(buf) ~= "" then
          root = root or scope(current)
          if scope(buf) == root then buffers[#buffers + 1] = buf end
        end
      end
    end
    return buffers
  end
end

return M
