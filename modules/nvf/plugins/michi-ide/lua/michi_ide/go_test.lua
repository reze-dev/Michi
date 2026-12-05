local function collect(packages, lookup, entries, events, stream)
  for _, event in ipairs(events) do
    stream.process_event(packages, entries, event, lookup)
  end
  local results = {}
  stream.make_stream_results_with_cache(entries, results)
  return results
end

return function(adapter)
  local nio = require("nio")
  local lib = require("neotest-golang.lib")
  local stream = require("neotest-golang.results_stream")
  local finalize = require("neotest-golang.results_finalize")

  local build_spec, adapter_results = adapter.build_spec, adapter.results
  local running = setmetatable({}, { __mode = "k" })
  local build_lock = nio.control.semaphore(1)

  adapter.build_spec = function(args)
    local spec
    build_lock.with(function() spec = build_spec(args) end)
    if not spec or not spec.stream or spec.context.is_dap_active then return spec end

    local packages = spec.context.golist_data
    local lookup = lib.mapping.build_position_lookup(args.tree, packages)
    local stopped = nio.control.event()
    local entries = {}
    running[spec] = { stopped = stopped, lookup = lookup }
    spec.stream = function(read)
      return function()
        local lines = nio.first({ read, stopped.wait })
        if stopped.is_set() or not lines then return end
        local results = collect(packages, lookup, entries, lib.json.decode_from_table(lines, true), stream)
        if not stopped.is_set() then return results end
      end
    end
    return spec
  end

  adapter.results = function(spec, result, tree)
    local run = running[spec]
    if not run then return adapter_results(spec, result, tree) end
    running[spec] = nil
    run.stopped.set()
    spec.context.stop_filestream()

    local lines = result.output and lib.file.read_lines_async(result.output) or {}
    local events = lib.json.decode_from_table(lines, true)
    local results = collect(spec.context.golist_data, run.lookup, {}, events, stream)
    local root = tree:data().id
    finalize.populate_missing_file_results(tree, results)
    results[root] = finalize.create_root_result(results[root], result, events)
    if result.output then
      lib.file.write_lines_async(result.output, {})
    end
    return results
  end
end
