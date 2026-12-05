_: {
  michi.nvfModules.lsp = { lib, ... }: let
    inherit (lib.generators) mkLuaInline;
    inherit (lib.nvim.dag) entryAfter;
  in {
    vim = {
      diagnostics = {
        enable = true;
        config = {
          underline = true;
          update_in_insert = false;
          virtual_text = {
            spacing = 2;
            source = "if_many";
            prefix = "●";
          };
          severity_sort = true;
          float = {
            style = "minimal";
            border = "rounded";
            source = true;
            header = "";
            prefix = "";
          };
          signs.text = mkLuaInline ''
            (function()
              local severity = vim.diagnostic.severity
              local plain = vim.env.NVIM_PLAIN_ICONS == "1"
              return {
                [severity.ERROR] = plain and "E" or "",
                [severity.WARN] = plain and "W" or "",
                [severity.HINT] = plain and "H" or "󰌵",
                [severity.INFO] = plain and "I" or "",
              }
            end)()
          '';
        };
      };

      lsp = {
        enable = true;
        lspconfig.enable = true;
        formatOnSave = false;
        inlayHints.enable = false;
        mappings = {
          goToDeclaration = null;
          goToDefinition = null;
          goToType = null;
          listImplementations = null;
          listReferences = null;
          hover = null;
          renameSymbol = null;
          codeAction = null;
          signatureHelp = null;
          openDiagnosticFloat = null;
          previousDiagnostic = null;
          nextDiagnostic = null;
          addWorkspaceFolder = null;
          removeWorkspaceFolder = null;
          listWorkspaceFolders = null;
          listDocumentSymbols = null;
          listWorkspaceSymbols = null;
          format = null;
          toggleFormatOnSave = null;
          documentHighlight = null;
        };

        trouble = {
          enable = true;
          mappings = {
            workspaceDiagnostics = null;
            documentDiagnostics = null;
            lspReferences = null;
            quickfix = null;
            locList = null;
            symbols = null;
          };
          setupOpts = { };
        };

        servers = {
          "*" = {
            enable = true;
            capabilities = mkLuaInline "_G.__michi_lsp_capabilities()";
          };

          clangd = {
            enable = true;
            capabilities = mkLuaInline ''
              vim.tbl_deep_extend("force", _G.__michi_lsp_capabilities(), {
                offsetEncoding = { "utf-16", "utf-8" },
              })
            '';
            cmd = [
              "clangd"
              "--background-index"
              "--clang-tidy"
              "--header-insertion=iwyu"
              "--completion-style=detailed"
              "--function-arg-placeholders"
              "--fallback-style=llvm"
              "--pch-storage=memory"
            ];
            init_options = {
              usePlaceholders = true;
              completeUnimported = true;
              clangdFileStatus = true;
            };
          };

          lua_ls = {
            enable = true;
            settings.Lua = {
              runtime.version = "LuaJIT";
              workspace = {
                checkThirdParty = false;
                library = mkLuaInline ''{ vim.env.VIMRUNTIME, "''${3rd}/luv/library" }'';
              };
              completion.callSnippet = "Replace";
              diagnostics.globals = [ "vim" ];
              telemetry.enable = false;
              hint.enable = true;
            };
          };

          basedpyright = {
            enable = true;
            root_dir = mkLuaInline ''
              function(bufnr, on_dir)
                on_dir(require("michi_ide.python").root(vim.api.nvim_buf_get_name(bufnr)))
              end
            '';
            before_init = mkLuaInline ''
              function(_, config)
                local interpreter = require("michi_ide.python").interpreter(config.root_dir or vim.fn.getcwd())
                if interpreter then
                  config.settings = vim.tbl_deep_extend("force", config.settings or {}, { python = { pythonPath = interpreter } })
                end
              end
            '';
            settings.basedpyright.analysis = {
              typeCheckingMode = "standard";
              autoImportCompletions = true;
              diagnosticSeverityOverrides = {
                reportUnusedImport = "none";
                reportUnusedVariable = "none";
              };
            };
          };

          gopls = {
            enable = true;
            before_init = mkLuaInline ''
              function(_, config)
                if config.root_dir then
                  require("michi_ide.go").apply_build_flags(config.settings, config.root_dir)
                end
              end
            '';
            settings.gopls = {
              gofumpt = true;
              codelenses = {
                gc_details = false;
                generate = true;
                regenerate_cgo = true;
                run_govulncheck = true;
                test = true;
                tidy = true;
                upgrade_dependency = true;
                vendor = true;
              };
              hints = {
                assignVariableTypes = true;
                compositeLiteralFields = true;
                compositeLiteralTypes = true;
                constantValues = true;
                functionTypeParameters = true;
                parameterNames = true;
                rangeVariableTypes = true;
              };
              analyses = {
                fieldalignment = true;
                nilness = true;
                unusedparams = true;
                unusedwrite = true;
                useany = true;
              };
              usePlaceholders = true;
              completeUnimported = true;
              staticcheck = true;
              directoryFilters = [ "-.git" "-.vscode" "-.idea" "-node_modules" ];
              semanticTokens = true;
            };
          };

          jsonls = {
            enable = true;
            root_markers = [ "package.json" "tsconfig.json" "jsconfig.json" ".nvim-tasks.json" ".git" ];
            settings.json = {
              validate.enable = true;
              schemas = [
                { fileMatch = [ "package.json" ]; url = "https://json.schemastore.org/package.json"; }
                { fileMatch = [ "tsconfig.json" "tsconfig.*.json" ]; url = "https://json.schemastore.org/tsconfig.json"; }
                { fileMatch = [ "jsconfig.json" ]; url = "https://json.schemastore.org/jsconfig.json"; }
                {
                  fileMatch = [ ".nvim-tasks.json" ];
                  schema = {
                    type = "object";
                    additionalProperties = {
                      type = "array";
                      minItems = 1;
                      items.type = "string";
                    };
                  };
                }
              ];
            };
          };

          yamlls = {
            enable = true;
            filetypes = [ "yaml" ];
            root_markers = [ "package.json" ".git" ];
            settings = {
              redhat.telemetry.enabled = false;
              yaml = {
                schemaStore = {
                  enable = true;
                  url = "https://www.schemastore.org/api/json/catalog.json";
                };
                schemas = {
                  kubernetes = [
                    "**/k8s/**/*.yaml"
                    "**/k8s/**/*.yml"
                    "**/kubernetes/**/*.yaml"
                    "**/kubernetes/**/*.yml"
                    "**/*.k8s.yaml"
                    "**/*.k8s.yml"
                  ];
                  "https://json.schemastore.org/github-workflow.json" = "**/.github/workflows/*";
                  "https://gitlab.com/gitlab-org/gitlab/-/raw/master/app/assets/javascripts/editor/schema/ci.json" = "**/.gitlab-ci.yml";
                };
                validate = true;
                format.enable = true;
              };
            };
          };

          bashls = {
            enable = true;
            root_markers = [ "package.json" ".git" ];
          };

          ansiblels = {
            enable = true;
            root_dir = mkLuaInline ''
              function(buf, on_dir)
                local file = vim.api.nvim_buf_get_name(buf)
                if file ~= "" then
                  local root = vim.fs.root(vim.fs.dirname(file), {
                    "ansible.cfg",
                    ".ansible-lint",
                    "roles",
                    "group_vars",
                    "host_vars",
                  })
                  on_dir(root or vim.fs.dirname(file))
                end
              end
            '';
          };

          docker_compose_language_service.enable = true;
          dockerls.enable = true;
          html.enable = true;
          cssls.enable = true;

          tsc = {
            enable = true;
            root_dir = mkLuaInline ''function(buf, ready) return require("michi_ide.typescript").root_for(true)(buf, ready) end'';
          };
          ts_ls = {
            enable = true;
            root_dir = mkLuaInline ''function(buf, ready) return require("michi_ide.typescript").root_for(false)(buf, ready) end'';
          };

          zls = {
            enable = true;
            filetypes = [ "zig" "zir" ];
            root_markers = [ "build.zig.zon" "build.zig" "zig-out" "compile_commands.json" ];
          };

          cmake.enable = true;
          groovyls.enable = true;
          helm_ls.enable = true;
          lemminx.enable = true;
          marksman.enable = true;
          nil_ls.enable = true;
          taplo.enable = true;
          terraformls = {
            enable = true;
            filetypes = [ "terraform" "terraform-vars" ];
          };
        };
      };

      lazy.plugins.trouble = {
        keys = [
          {
            key = "<leader>xx";
            mode = "n";
            action = "<cmd>Trouble diagnostics toggle<cr>";
            desc = "Diagnostics (Trouble)";
          }
          {
            key = "<leader>xX";
            mode = "n";
            action = "<cmd>Trouble diagnostics toggle filter.buf=0<cr>";
            desc = "Buffer diagnostics (Trouble)";
          }
          {
            key = "<leader>xs";
            mode = "n";
            action = "<cmd>Trouble symbols toggle focus=false<cr>";
            desc = "Symbols (Trouble)";
          }
          {
            key = "<leader>xl";
            mode = "n";
            action = "<cmd>Trouble lsp toggle focus=false win.position=right<cr>";
            desc = "LSP references (Trouble)";
          }
          {
            key = "<leader>xL";
            mode = "n";
            action = "<cmd>Trouble loclist toggle<cr>";
            desc = "Location list (Trouble)";
          }
          {
            key = "<leader>xQ";
            mode = "n";
            action = "<cmd>Trouble qflist toggle<cr>";
            desc = "Quickfix list (Trouble)";
          }
        ];
      };

      keymaps = [
        {
          key = "<leader>ld";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Line diagnostics";
          action = "function() vim.diagnostic.open_float() end";
        }
        {
          key = "<leader>cd";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Line diagnostics";
          action = "function() vim.diagnostic.open_float() end";
        }
        {
          key = "[d";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Previous diagnostic";
          action = ''
            function()
              vim.diagnostic.jump({
                count = -vim.v.count1,
                on_jump = function(diagnostic, bufnr)
                  if diagnostic and vim.api.nvim_get_current_buf() == bufnr and vim.fn.line(".") == diagnostic.lnum + 1 then
                    vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
                  end
                end,
              })
            end
          '';
        }
        {
          key = "]d";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Next diagnostic";
          action = ''
            function()
              vim.diagnostic.jump({
                count = vim.v.count1,
                on_jump = function(diagnostic, bufnr)
                  if diagnostic and vim.api.nvim_get_current_buf() == bufnr and vim.fn.line(".") == diagnostic.lnum + 1 then
                    vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
                  end
                end,
              })
            end
          '';
        }
        {
          key = "[e";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Previous error";
          action = ''
            function()
              vim.diagnostic.jump({
                count = -vim.v.count1,
                severity = vim.diagnostic.severity.ERROR,
                on_jump = function(diagnostic, bufnr)
                  if diagnostic and vim.api.nvim_get_current_buf() == bufnr and vim.fn.line(".") == diagnostic.lnum + 1 then
                    vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
                  end
                end,
              })
            end
          '';
        }
        {
          key = "]e";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Next error";
          action = ''
            function()
              vim.diagnostic.jump({
                count = vim.v.count1,
                severity = vim.diagnostic.severity.ERROR,
                on_jump = function(diagnostic, bufnr)
                  if diagnostic and vim.api.nvim_get_current_buf() == bufnr and vim.fn.line(".") == diagnostic.lnum + 1 then
                    vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
                  end
                end,
              })
            end
          '';
        }
      ];

      pluginRC.lsp-capabilities = entryAfter [ "basic" ] ''
        do
          local cached_capabilities = nil
          function _G.__michi_lsp_capabilities()
            if cached_capabilities then
              return vim.deepcopy(cached_capabilities)
            end
            local capabilities = vim.lsp.protocol.make_client_capabilities()
            local completion = capabilities.textDocument.completion
            local item = completion.completionItem
            item.commitCharactersSupport = false
            item.preselectSupport = false
            item.resolveSupport.properties = { "documentation", "detail", "additionalTextEdits", "command", "data" }
            item.insertTextModeSupport = { valueSet = { 1 } }
            completion.insertTextMode = 1
            capabilities.workspace = capabilities.workspace or {}
            capabilities.workspace.fileOperations = {
              willCreate = true,
              didCreate = true,
              willRename = true,
              didRename = true,
              willDelete = true,
              didDelete = true,
              dynamicRegistration = false,
            }
            cached_capabilities = capabilities
            return vim.deepcopy(cached_capabilities)
          end
        end
      '';

      pluginRC.lsp_config = entryAfter [ "lspconfig" ] ''
        do
          local lsp = vim.lsp
          local severity = vim.diagnostic.severity
          local progress_by_client = {}
          local progress_by_buffer = {}
          local progress_sequence = 0
          local refresh_scheduled = false

          local function refresh_statusline()
            if refresh_scheduled or not package.loaded.lualine then
              return
            end
            refresh_scheduled = true
            vim.defer_fn(function()
              refresh_scheduled = false
              if package.loaded.lualine then
                require("lualine").refresh({ place = { "statusline" } })
              end
            end, 80)
          end

          function _G.__michi_lsp_progress_text(bufnr)
            if not next(progress_by_client) then return end
            bufnr = bufnr and bufnr ~= 0 and bufnr or vim.api.nvim_get_current_buf()
            local cached = progress_by_buffer[bufnr]
            if cached ~= nil then return cached or nil end
            local latest
            for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
              local pending = progress_by_client[client.id]
              if pending then
                for _, progress in pairs(pending) do
                  if not latest or progress.sequence > latest.sequence then
                    latest = progress
                  end
                end
              end
            end
            progress_by_buffer[bufnr] = latest and latest.text or false
            return latest and latest.text
          end

          function _G.__michi_restart_clangd(root)
            if not package.loaded["vim.lsp"] then return end
            for _, client in ipairs(vim.lsp.get_clients({ name = "clangd" })) do
              if not client:is_stopped() and type(client._restart) == "function" then
                for buf in pairs(client.attached_buffers) do
                  local file = vim.api.nvim_buf_is_loaded(buf) and vim.api.nvim_buf_get_name(buf)
                  if file and file ~= "" and vim.fs.relpath(root, file) then
                    client:_restart()
                    break
                  end
                end
              end
            end
          end

          local function toggle_inlay()
            local filter = { bufnr = vim.api.nvim_get_current_buf() }
            lsp.inlay_hint.enable(not lsp.inlay_hint.is_enabled(filter), filter)
          end

          local function has_workspace(client)
            return client.workspace_folders ~= nil
          end

          local actions = {
            { "gd", "textDocument/definition", lsp.buf.definition, "Go to definition" },
            { "gD", "textDocument/declaration", lsp.buf.declaration, "Go to declaration" },
            { "grr", "textDocument/references", lsp.buf.references, "Find references" },
            { "gri", "textDocument/implementation", lsp.buf.implementation, "Go to implementation" },
            { "<leader>D", "textDocument/typeDefinition", lsp.buf.type_definition, "Go to type definition" },
            { "<leader>li", "textDocument/prepareCallHierarchy", lsp.buf.incoming_calls, "Incoming calls" },
            { "<leader>lo", "textDocument/prepareCallHierarchy", lsp.buf.outgoing_calls, "Outgoing calls" },
            { "<leader>lt", "textDocument/prepareTypeHierarchy", function() lsp.buf.typehierarchy("subtypes") end, "Subtypes" },
            { "<leader>lT", "textDocument/prepareTypeHierarchy", function() lsp.buf.typehierarchy("supertypes") end, "Supertypes" },
            { "K", "textDocument/hover", lsp.buf.hover, "Hover documentation" },
            { "<leader>lk", "textDocument/signatureHelp", lsp.buf.signature_help, "Signature help" },
            { "<leader>ca", "textDocument/codeAction", lsp.buf.code_action, "Code action", { "n", "x" } },
            { "<leader>cr", "textDocument/rename", lsp.buf.rename, "Rename symbol" },
            { "<leader>rn", "textDocument/rename", lsp.buf.rename, "Rename symbol" },
            { "<F2>", "textDocument/rename", lsp.buf.rename, "Rename symbol" },
            { "<leader>ll", "textDocument/codeLens", lsp.codelens.run, "Run codelens" },
            { "<leader>lwa", has_workspace, lsp.buf.add_workspace_folder, "Add workspace folder" },
            { "<leader>lwr", has_workspace, lsp.buf.remove_workspace_folder, "Remove workspace folder" },
            { "<leader>lwl", has_workspace, function() vim.print(lsp.buf.list_workspace_folders()) end, "List workspace folders" },
            { "<leader>lh", "textDocument/inlayHint", toggle_inlay, "Toggle inlay hints" },
            { "<leader>ui", "textDocument/inlayHint", toggle_inlay, "Toggle inlay hints" },
          }

          local function supports(client, capability, buf)
            if type(capability) == "function" then
              return capability(client)
            end
            return client:supports_method(capability, buf)
          end

          local function has_provider(clients, capability, buf, excluding)
            for _, client in ipairs(clients) do
              if client.id ~= excluding and supports(client, capability, buf) then
                return true
              end
            end
            return false
          end

          local attach = vim.api.nvim_create_augroup("UserLspConfig", { clear = true })
          local highlight = vim.api.nvim_create_augroup("LspDocumentHighlight", { clear = true })
          local folding = vim.api.nvim_create_augroup("LspFoldingFallback", { clear = true })
          local folding_method = "textDocument/foldingRange"

          local function apply_folding(buf, win)
            if vim.b[buf].bigfile or vim.treesitter.highlighter.active[buf] then return end
            local options = vim.wo[win][0]
            if options.foldmethod == "manual" and options.foldexpr == "0"
                or options.foldmethod == "expr" and options.foldexpr == "v:lua.vim.treesitter.foldexpr()" then
              options.foldmethod = "expr"
              options.foldexpr = "v:lua.vim.lsp.foldexpr()"
            end
          end

          vim.api.nvim_create_autocmd("LspAttach", {
            group = attach,
            callback = function(ev)
              local client = lsp.get_client_by_id(ev.data.client_id)
              if not client then return end
              local buf = ev.buf
              progress_by_buffer[buf] = nil
              local clients = lsp.get_clients({ bufnr = buf })
              for _, action in ipairs(actions) do
                local lhs, capability, fn, desc, modes = unpack(action)
                if supports(client, capability, buf) and not has_provider(clients, capability, buf, client.id) then
                  vim.keymap.set(modes or "n", lhs, function()
                    if has_provider(lsp.get_clients({ bufnr = buf }), capability, buf) then
                      fn()
                    else
                      vim.notify("No attached server supports " .. desc:lower(), vim.log.levels.INFO)
                    end
                  end, { buffer = buf, desc = "LSP: " .. desc })
                end
              end

              if client:supports_method("textDocument/inlayHint", buf)
                  and not has_provider(clients, "textDocument/inlayHint", buf, client.id) then
                lsp.inlay_hint.enable(true, { bufnr = buf })
              end

              if client:supports_method(folding_method, buf) and not has_provider(clients, folding_method, buf, client.id) then
                vim.api.nvim_create_autocmd("BufWinEnter", {
                  group = folding,
                  buffer = buf,
                  callback = function()
                    local win = vim.api.nvim_get_current_win()
                    if vim.api.nvim_win_get_buf(win) == buf then apply_folding(buf, win) end
                  end,
                })
                for _, win in ipairs(vim.fn.win_findbuf(buf)) do
                  apply_folding(buf, win)
                end
              end

              if client:supports_method("textDocument/documentHighlight", buf) then
                vim.api.nvim_clear_autocmds({ group = highlight, buffer = buf })
                vim.api.nvim_create_autocmd("CursorHold", {
                  group = highlight,
                  buffer = buf,
                  callback = lsp.buf.document_highlight,
                })
                vim.api.nvim_create_autocmd({ "CursorMoved", "InsertEnter", "BufLeave" }, {
                  group = highlight,
                  buffer = buf,
                  callback = lsp.buf.clear_references,
                })
              end
            end,
          })

          vim.api.nvim_create_autocmd("LspDetach", {
            group = attach,
            callback = function(ev)
              local buf, id = ev.buf, ev.data.client_id
              if progress_by_client[id] then
                vim.schedule(function()
                  progress_by_buffer[buf] = nil
                  local client = lsp.get_client_by_id(id)
                  if not client or not next(client.attached_buffers) then
                    progress_by_client[id] = nil
                  end
                  refresh_statusline()
                end)
              end
              local clients = lsp.get_clients({ bufnr = buf })
              if not has_provider(clients, folding_method, buf, id) then
                vim.api.nvim_clear_autocmds({ group = folding, buffer = buf })
                for _, win in ipairs(vim.fn.win_findbuf(buf)) do
                  local options = vim.wo[win][0]
                  if options.foldexpr == "v:lua.vim.lsp.foldexpr()" then
                    if options.foldmethod == "expr" then options.foldmethod = "manual" end
                    options.foldexpr = "0"
                  end
                end
              end
              vim.api.nvim_buf_call(buf, function()
                for _, action in ipairs(actions) do
                  local lhs, capability, _, desc, modes = unpack(action)
                  if not has_provider(clients, capability, buf, id) then
                    for _, mode in ipairs(modes or { "n" }) do
                      local map = vim.fn.maparg(lhs, mode, false, true)
                      if map.buffer == 1 and map.desc == "LSP: " .. desc then
                        vim.keymap.del(mode, lhs, { buffer = buf })
                      end
                    end
                  end
                end
                if not has_provider(clients, "textDocument/documentHighlight", buf, id) then
                  vim.api.nvim_clear_autocmds({ group = highlight, buffer = buf })
                  lsp.buf.clear_references()
                end
              end)
            end,
          })

          vim.api.nvim_create_autocmd("BufWipeout", {
            group = attach,
            callback = function(ev) progress_by_buffer[ev.buf] = nil end,
          })

          vim.api.nvim_create_autocmd("LspProgress", {
            group = attach,
            callback = function(ev)
              local params = ev.data and ev.data.params
              local value = params and params.value
              local id = ev.data and ev.data.client_id
              if not id or type(value) ~= "table" or params.token == nil then return end
              local client = lsp.get_client_by_id(id)
              if not client then return end
              for buf in pairs(client.attached_buffers) do
                progress_by_buffer[buf] = nil
              end
              local pending = progress_by_client[id] or {}
              if value.kind == "end" then
                pending[params.token] = nil
                progress_by_client[id] = next(pending) and pending or nil
              else
                local title = value.title or "indexing"
                progress_sequence = progress_sequence + 1
                pending[params.token] = {
                  text = value.percentage and string.format("%s %d%%", title, value.percentage) or title,
                  sequence = progress_sequence,
                }
                progress_by_client[id] = pending
              end
              refresh_statusline()
            end,
          })
        end
      '';

      # Apply Fedora bigfile/buftype guard & workspace node_modules/.bin resolution without forcing lazy plugins open at startup.
      luaConfigRC.lsp-node-and-bigfile-guards = entryAfter [ "lsp-servers" ] ''
        do
          local lsp = vim.lsp
          local node_commands = {
            ansiblels = { "ansible-language-server", "--stdio" },
            bashls = { "bash-language-server", "start" },
            cssls = { "vscode-css-language-server", "--stdio" },
            docker_compose_language_service = { "docker-compose-langserver", "--stdio" },
            html = { "vscode-html-language-server", "--stdio" },
            jsonls = { "vscode-json-language-server", "--stdio" },
            ts_ls = { "typescript-language-server", "--stdio" },
            tsc = { "tsc", "--lsp", "--stdio" },
            yamlls = { "yaml-language-server", "--stdio" },
          }
          local servers = {
            "clangd", "lua_ls", "basedpyright", "gopls", "jsonls", "yamlls", "bashls",
            "ansiblels", "dockerls", "docker_compose_language_service", "html", "cssls",
            "ts_ls", "tsc", "zls", "cmake", "groovyls", "helm_ls", "lemminx",
            "marksman", "nil_ls", "taplo", "terraformls",
          }
          local compose_config = lsp.config.docker_compose_language_service
          local compose_markers = compose_config and compose_config.root_markers

          for _, name in ipairs(servers) do
            local config = lsp.config[name]
            local root = config and config.root_dir
            if name == "docker_compose_language_service" and compose_markers then
              root = function(buf, on_dir)
                local file = vim.api.nvim_buf_get_name(buf)
                if file ~= "" then
                  on_dir(vim.fs.root(file, compose_markers) or vim.fs.dirname(file))
                end
              end
            end
            local markers = config and config.root_markers
            local command = config and config.cmd
            local node_command = node_commands[name]
            if node_command and type(command) == "table" and command[1] ~= node_command[1] then
              node_command = nil
            end
            local binary = type(command) == "table" and command[1]
            local overrides = {
              root_dir = function(buf, ready)
                if vim.b[buf].bigfile or vim.bo[buf].buftype ~= "" then
                  return
                end
                local function ready_if_available(directory)
                  if node_command then
                    if require("michi_ide.toolchain").node_executable(directory, node_command[1]) then
                      ready(directory)
                    end
                  elseif not binary or vim.fn.executable(binary) == 1 then
                    ready(directory)
                  end
                end
                if type(root) == "function" then
                  root(buf, ready_if_available)
                else
                  ready_if_available(root or (markers and vim.fs.root(buf, markers)))
                end
              end,
            }
            if node_command then
              overrides.cmd = function(dispatchers, client_config)
                local executable = require("michi_ide.toolchain").node_executable(client_config.root_dir, node_command[1])
                if not executable then return end
                local args = vim.deepcopy(type(command) == "table" and command or node_command)
                args[1] = executable
                return lsp.rpc.start(args, dispatchers, {
                  cwd = client_config.cmd_cwd or client_config.root_dir,
                  env = client_config.cmd_env,
                  detached = client_config.detached,
                })
              end
            end
            lsp.config(name, overrides)
          end
        end
      '';
    };
  };
}
