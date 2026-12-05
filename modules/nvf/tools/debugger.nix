_: {
  michi.nvfModules.debugger = { pkgs, lib, ... }: let
    inherit (lib.generators) mkLuaInline;
    pyDebugEnv = pkgs.python3.withPackages (ps: [ ps.debugpy ]);
    codelldbBin = "${pkgs.vscode-extensions.vadimcn.vscode-lldb.adapter}/bin/codelldb";
    gdbBin = "${pkgs.gdb}/bin/gdb";
    dlvBin = "${pkgs.delve}/bin/dlv";
  in {
    vim = {
      debugger.nvim-dap.enable = false;

      lazy.plugins = {
        "nvim-dap-view" = {
          package = pkgs.vimPlugins.nvim-dap-view // { dependencies = [ ]; };
          setupModule = "dap-view";
          cmd = [ "DapViewOpen" "DapViewClose" "DapViewToggle" "DapViewWatch" "DapViewJump" ];
          before = ''
            pcall(require("lz.n").trigger_load, "nvim-dap")
          '';
          keys = [
            {
              key = "<leader>du";
              mode = "n";
              action = "<cmd>DapViewToggle<cr>";
              desc = "DAP: toggle UI";
            }
            {
              key = "<leader>de";
              mode = [ "n" "x" ];
              lua = true;
              action = "function() require('dap-view').add_expr() end";
              desc = "DAP: eval/watch";
            }
          ];
          setupOpts = {
            winbar = {
              show = true;
              sections = [ "scopes" "watches" "breakpoints" "threads" "exceptions" "repl" "console" ];
              default_section = "scopes";
              controls = {
                enabled = true;
                position = "right";
              };
            };
            windows = {
              size = 0.28;
              position = "below";
            };
            auto_toggle = true;
            follow_tab = true;
          };
        };

        "nvim-dap-virtual-text" = {
          package = pkgs.vimPlugins.nvim-dap-virtual-text // { dependencies = [ ]; };
          setupModule = "nvim-dap-virtual-text";
          lazy = true;
          setupOpts = {
            enabled = true;
            enabled_commands = true;
            highlight_changed_variables = true;
            highlight_new_as_changed = false;
            show_stop_reason = true;
            commented = false;
            only_first_definition = true;
            all_references = false;
            clear_on_continue = false;
            display_callback = mkLuaInline ''
              function(variable, _, _, _, options)
                if options.virt_text_pos == "inline" then
                  return " = " .. variable.value
                end
                return variable.name .. " = " .. variable.value
              end
            '';
            virt_text_pos = "eol";
            all_frames = false;
            virt_lines = false;
          };
        };

        "nvim-dap-python" = {
          package = pkgs.vimPlugins.nvim-dap-python // { dependencies = [ ]; };
          lazy = true;
          after = ''
            local python = require("michi_ide.python")
            local dap_python = require("dap-python")
            local debug_adapter = require("michi_ide.debug")
            local nix_python = "${pyDebugEnv}/bin/python3"
            dap_python.setup(nix_python)
            local dap = require("dap")
            local default_adapter = dap.adapters.python
            dap.adapters.python = function(callback, config)
              local file = vim.api.nvim_buf_get_name(0)
              local project_file = file
              local cwd = type(config.cwd) == "string" and config.cwd ~= "" and vim.fn.fnamemodify(config.cwd, ":p")
              if type(config.program) == "string" and config.program ~= "" then
                if vim.fn.isabsolutepath(config.program) == 1 then
                  project_file = config.program
                elseif cwd then
                  project_file = vim.fs.joinpath(cwd, config.program)
                end
              elseif type(config.module) == "string" and config.module ~= "" and cwd then
                project_file = vim.fs.normalize(cwd)
              end
              local root = python.root(project_file)
              local py
              if config.request == "launch" then
                py = python.interpreter(root)
                if config.envFile == nil then config.envFile = vim.fs.joinpath(root, ".env") end
                if not config.pythonPath and not config.python then config.pythonPath = py end
              end
              local function launch_with(command, args)
                default_adapter(function(adapter)
                  adapter.command, adapter.args = command, args
                  callback(adapter)
                end, config)
              end
              if config.request == "attach" then
                default_adapter(callback, config)
                return
              end
              if py and python.has_debugpy(py) then
                launch_with(py, { "-m", "debugpy.adapter" })
                return
              end
              if vim.fn.executable(nix_python) == 1 then
                default_adapter(callback, config)
                return
              end
              if vim.fn.executable("uv") == 1 then
                launch_with("uv", { "run", "--no-sync", "--with", "debugpy", "python", "-m", "debugpy.adapter" })
                return
              end
              debug_adapter.check_adapter("debugpy-adapter")
            end
            dap.adapters.debugpy = dap.adapters.python
            dap_python.resolve_python = function()
              local file = vim.api.nvim_buf_get_name(0)
              return python.interpreter(python.root(file ~= "" and file or vim.fn.getcwd()))
            end
          '';
        };

        "nvim-dap" = {
          package = pkgs.vimPlugins.nvim-dap // { dependencies = [ ]; };
          cmd = [ "DapContinue" "DapToggleBreakpoint" "DapClearBreakpoints" "DapToggleRepl" "DapShowLog" "DapLogPoint" ];
          keys = [
            { key = "<F5>"; mode = "n"; lua = true; action = "function() require('dap').continue() end"; desc = "Debug: start or continue"; }
            { key = "<F9>"; mode = "n"; lua = true; action = "function() require('dap').toggle_breakpoint() end"; desc = "Debug: toggle breakpoint"; }
            { key = "<F10>"; mode = "n"; lua = true; action = "function() require('dap').step_over() end"; desc = "Debug: step over"; }
            { key = "<F11>"; mode = "n"; lua = true; action = "function() require('dap').step_into() end"; desc = "Debug: step into"; }
            { key = "<S-F11>"; mode = "n"; lua = true; action = "function() require('dap').step_out() end"; desc = "Debug: step out"; }
            { key = "<leader>db"; mode = "n"; lua = true; action = "function() require('dap').toggle_breakpoint() end"; desc = "DAP: toggle breakpoint"; }
            { key = "<leader>dx"; mode = "n"; lua = true; action = "function() require('dap').clear_breakpoints() end"; desc = "DAP: clear breakpoints"; }
            { key = "<leader>dL"; mode = "n"; action = "<cmd>DapLogPoint<cr>"; desc = "DAP: logpoint"; }
            {
              key = "<leader>dB";
              mode = "n";
              lua = true;
              action = ''
                function()
                  vim.ui.input({ prompt = "Breakpoint condition: " }, function(cond)
                    if cond and cond ~= "" then
                      require("dap").set_breakpoint(cond)
                    end
                  end)
                end
              '';
              desc = "DAP: conditional breakpoint";
            }
            { key = "<leader>dc"; mode = "n"; lua = true; action = "function() require('dap').continue() end"; desc = "DAP: continue"; }
            { key = "<leader>dC"; mode = "n"; lua = true; action = "function() require('dap').run_to_cursor() end"; desc = "DAP: run to cursor"; }
            { key = "<leader>di"; mode = "n"; lua = true; action = "function() require('dap').step_into() end"; desc = "DAP: step into"; }
            { key = "<leader>do"; mode = "n"; lua = true; action = "function() require('dap').step_over() end"; desc = "DAP: step over"; }
            { key = "<leader>dO"; mode = "n"; lua = true; action = "function() require('dap').step_out() end"; desc = "DAP: step out"; }
            { key = "<leader>dp"; mode = "n"; lua = true; action = "function() require('dap').pause() end"; desc = "DAP: pause"; }
            { key = "<leader>dr"; mode = "n"; lua = true; action = "function() require('dap').restart() end"; desc = "DAP: restart"; }
            { key = "<leader>dl"; mode = "n"; lua = true; action = "function() require('dap').run_last() end"; desc = "DAP: run last"; }
            { key = "<leader>dt"; mode = "n"; lua = true; action = "function() require('dap').terminate() end"; desc = "DAP: terminate"; }
            { key = "<leader>dR"; mode = "n"; action = "<cmd>DapToggleRepl<cr>"; desc = "DAP: toggle REPL"; }
            { key = "<leader>dw"; mode = "n"; lua = true; action = "function() require('dap.ui.widgets').hover() end"; desc = "DAP: hover inspect"; }
          ];
          after = ''
            local dap = require("dap")
            local lzn = require("lz.n")
            pcall(lzn.trigger_load, "nvim-dap-virtual-text")
            pcall(lzn.trigger_load, "nvim-dap-python")
            pcall(lzn.trigger_load, "nvim-dap-view")

            local project = require("michi_ide.project")
            local debug_adapter = require("michi_ide.debug")
            local plain_icons = vim.env.NVIM_PLAIN_ICONS == "1"

            vim.api.nvim_create_user_command("DapLogPoint", function()
              vim.ui.input({ prompt = "Logpoint message: " }, function(message)
                if message and message ~= "" then
                  dap.set_breakpoint(nil, nil, message)
                end
              end)
            end, { desc = "Set a logpoint at the cursor" })

            local sessions = {}
            local function update_status(session, active)
              sessions[session] = active or nil
              vim.g.ide_debug_active = next(sessions) ~= nil
              local lualine = package.loaded.lualine
              if lualine then
                lualine.refresh({ place = { "statusline" } })
              end
            end
            dap.listeners.after.event_initialized.ide_status = function(session) update_status(session, true) end
            dap.listeners.after.disconnect.ide_status = function(session) update_status(session, false) end
            dap.listeners.after.event_terminated.ide_status = function(session) update_status(session, false) end
            dap.listeners.after.event_exited.ide_status = function(session) update_status(session, false) end

            local function ui_input_sync(prompt, default, completion)
              local co = coroutine.running()
              if co and #vim.api.nvim_list_uis() > 0 then
                vim.ui.input({ prompt = prompt, default = default or "", completion = completion }, function(input)
                  vim.schedule(function()
                    coroutine.resume(co, input)
                  end)
                end)
                return coroutine.yield()
              end
              return vim.fn.input(prompt, default or "", completion)
            end

            local function arguments()
              local raw = ui_input_sync("Arguments: ")
              if raw == nil then
                return dap.ABORT
              elseif raw == "" then
                return {}
              end
              return require("dap.utils").splitstr(raw)
            end

            vim.fn.sign_define("DapBreakpoint", { text = plain_icons and "B" or "●", texthl = "DiagnosticError", linehl = "", numhl = "" })
            vim.fn.sign_define("DapBreakpointCondition", { text = plain_icons and "?" or "◆", texthl = "DiagnosticWarn", linehl = "", numhl = "" })
            vim.fn.sign_define("DapBreakpointRejected", { text = plain_icons and "x" or "×", texthl = "DiagnosticError", linehl = "", numhl = "" })
            vim.fn.sign_define("DapLogPoint", { text = plain_icons and "L" or "◆ ", texthl = "DiagnosticInfo", linehl = "", numhl = "" })
            vim.fn.sign_define("DapStopped", { text = plain_icons and ">" or "▶ ", texthl = "DiagnosticOk", linehl = "DapStoppedLine", numhl = "" })
            vim.api.nvim_set_hl(0, "DapStoppedLine", { default = true, link = "Visual" })

            local gdb_cmd = vim.fn.executable("gdb") == 1 and vim.fn.exepath("gdb") or "${gdbBin}"
            local codelldb_cmd = vim.fn.executable("codelldb") == 1 and vim.fn.exepath("codelldb")
              or (vim.fn.executable("${codelldbBin}") == 1 and "${codelldbBin}" or nil)
            local dlv_cmd = vim.fn.executable("dlv") == 1 and vim.fn.exepath("dlv") or "${dlvBin}"

            dap.adapters.gdb = debug_adapter.executable(gdb_cmd, { "-q", "--interpreter=dap" })
            if codelldb_cmd then
              dap.adapters.codelldb = debug_adapter.server(codelldb_cmd, { "--port", "''${port}" })
            elseif debug_adapter.has_gdb_dap(gdb_cmd) then
              dap.adapters.codelldb = dap.adapters.gdb
            else
              dap.adapters.codelldb = debug_adapter.server("codelldb", { "--port", "''${port}" })
            end
            dap.adapters.lldb = dap.adapters.codelldb

            local function project_path_input(prompt, root)
              local input = ui_input_sync(prompt, root .. "/", "file")
              if not input or input == "" then return end
              local path = vim.fs.normalize(input)
              return vim.fn.isabsolutepath(path) == 1 and path or vim.fs.joinpath(root, path)
            end

            local function get_binary()
              local cwd = project.root()
              local candidates = project.find_executables(cwd)

              if #candidates == 1 then
                return candidates[1]
              end

              local co = coroutine.running()
              if co and #candidates > 0 then
                local items = vim.list_extend({}, candidates)
                items[#items + 1] = "Manually enter path..."

                vim.ui.select(items, {
                  prompt = "Select executable: ",
                  format_item = function(item)
                    if item == "Manually enter path..." then
                      return item
                    end
                    return vim.fs.relpath(cwd, item) or vim.fn.fnamemodify(item, ":.")
                  end,
                }, function(choice)
                  vim.schedule(function() coroutine.resume(co, choice) end)
                end)
                local choice = coroutine.yield()
                if not choice then return dap.ABORT end
                if choice ~= "Manually enter path..." then return choice end
              end

              local path = project_path_input("Path to executable: ", cwd)
              if not path then return dap.ABORT end
              if vim.fn.executable(path) == 0 or vim.fn.isdirectory(path) == 1 then
                vim.notify("Cannot run executable: " .. path, vim.log.levels.ERROR)
                return dap.ABORT
              end
              return path
            end

            local function native_configs()
              local primary = codelldb_cmd and "codelldb" or (debug_adapter.has_gdb_dap(gdb_cmd) and "gdb" or "codelldb")
              local configs = {
                {
                  name = "Launch Binary (Smart Picker)",
                  type = primary,
                  request = "launch",
                  program = get_binary,
                  cwd = project.root,
                  stopOnEntry = false,
                  args = {},
                },
                {
                  name = "Launch Binary with Arguments",
                  type = primary,
                  request = "launch",
                  program = get_binary,
                  cwd = project.root,
                  stopOnEntry = false,
                  args = arguments,
                },
                {
                  name = "Attach to Process",
                  type = primary,
                  request = "attach",
                  pid = function()
                    return require("dap.utils").pick_process()
                  end,
                  cwd = project.root,
                },
              }
              if codelldb_cmd then
                configs[#configs + 1] = {
                  name = "Load Core Dump",
                  type = "codelldb",
                  request = "attach",
                  targetCreateCommands = function()
                    local path = project_path_input("Path to core dump: ", project.root())
                    if not path then return dap.ABORT end
                    if vim.fn.filereadable(path) == 0 then
                      vim.notify("Cannot read core dump: " .. path, vim.log.levels.ERROR)
                      return dap.ABORT
                    end
                    return { ("target create -c %q"):format(path) }
                  end,
                  processCreateCommands = {},
                  cwd = project.root,
                }
                if debug_adapter.has_gdb_dap(gdb_cmd) then
                  configs[#configs + 1] = {
                    name = "Launch Binary (GDB)",
                    type = "gdb",
                    request = "launch",
                    program = get_binary,
                    cwd = project.root,
                    stopAtBeginningOfMainSubprogram = false,
                    args = {},
                  }
                end
              end
              return configs
            end

            dap.configurations.cpp = native_configs()
            dap.configurations.c = native_configs()
            dap.configurations.zig = native_configs()
            dap.configurations.rust = native_configs()

            dap.adapters.delve = debug_adapter.server(dlv_cmd, { "dap", "-l", "127.0.0.1:''${port}" }, function(config, done)
              if config.request == "launch" and config.mode ~= "exec" and config.buildFlags == nil then
                local path = config.program or config.cwd or vim.fn.getcwd()
                if vim.fn.isabsolutepath(path) == 0 then
                  path = vim.fs.joinpath(config.cwd or vim.fn.getcwd(), path)
                end
                config.buildFlags = require("michi_ide.go").build_flag(path)
              end
              done(config)
            end)
            dap.adapters.go = dap.adapters.delve

            dap.configurations.go = {
              {
                type = "delve",
                cwd = project.root,
                name = "Debug Package",
                request = "launch",
                program = "''${fileDirname}",
              },
              {
                type = "delve",
                cwd = project.root,
                name = "Debug Current File",
                request = "launch",
                program = "''${file}",
              },
              {
                type = "delve",
                cwd = project.root,
                name = "Debug Package with Arguments",
                request = "launch",
                program = "''${fileDirname}",
                args = arguments,
              },
              {
                type = "delve",
                cwd = project.root,
                name = "Debug Test",
                request = "launch",
                mode = "test",
                program = "''${file}",
              },
              {
                type = "delve",
                cwd = project.root,
                name = "Debug Test (Package)",
                request = "launch",
                mode = "test",
                program = "''${fileDirname}",
              },
              {
                type = "delve",
                cwd = project.root,
                name = "Attach to Process",
                request = "attach",
                mode = "local",
                processId = function()
                  return require("dap.utils").pick_process()
                end,
              },
            }

            local vscode = require("dap.ext.vscode")
            vscode.type_to_filetypes = {
              debugpy = { "python" },
              python = { "python" },
              delve = { "go" },
              go = { "go" },
              codelldb = { "c", "cpp", "rust", "zig" },
              lldb = { "c", "cpp", "rust", "zig" },
              gdb = { "c", "cpp", "rust", "zig" },
            }
            local function expand_workspace(config, root, basename)
              for key, value in pairs(config) do
                if type(value) == "table" then
                  expand_workspace(value, root, basename)
                elseif type(value) == "string" then
                  config[key] = value:gsub("%''${workspaceFolder}", function() return root end)
                    :gsub("%''${workspaceFolderBasename}", function() return basename end)
                end
              end
            end
            dap.providers.configs["ide.project_launch_json"] = function(bufnr)
              local root = vim.api.nvim_buf_call(bufnr, project.root)
              local cwd = vim.fs.normalize(vim.fn.getcwd())
              if not root or vim.fs.normalize(root) == cwd then
                return {}
              end
              local path = vim.fs.joinpath(root, ".vscode/launch.json")
              if vim.fn.filereadable(path) == 0 then
                return {}
              end
              local ft = vim.bo[bufnr].filetype
              local matched = {}
              local ok, configs = pcall(vscode.getconfigs, path)
              if not ok then
                vim.notify_once(path .. "\n" .. tostring(configs), vim.log.levels.WARN, { title = "DAP" })
                return matched
              end
              for _, cfg in ipairs(configs) do
                local fts = vscode.type_to_filetypes[cfg.type] or { cfg.type }
                if vim.tbl_contains(fts, ft) then
                  expand_workspace(cfg, root, vim.fs.basename(root))
                  matched[#matched + 1] = cfg
                end
              end
              return matched
            end
          '';
        };
      };
    };
  };
}
