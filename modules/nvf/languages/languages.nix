_: {
  michi.nvfModules.languages = { pkgs, lib, ... }: let
    inherit (lib.generators) mkLuaInline;
  in {
    vim = {
      languages = {
        enableTreesitter = true;
        enableFormat = false;
        enableDAP = false;
        enableExtraDiagnostics = false;

        bash = { enable = true; lsp.enable = false; };
        clang = { enable = true; lsp.enable = false; };
        cmake = { enable = true; lsp.enable = false; };
        css = { enable = true; lsp.enable = false; };
        docker = { enable = true; lsp.enable = false; };
        fish = { enable = true; lsp.enable = false; };
        go = { enable = true; lsp.enable = false; };
        hcl = { enable = true; lsp.enable = false; };
        helm = { enable = true; lsp.enable = false; };
        html = {
          enable = true;
          lsp.enable = false;
          treesitter.autotagHtml = false;
        };
        json = { enable = true; lsp.enable = false; };
        json5.enable = true;
        lua = { enable = true; lsp.enable = false; };
        markdown = { enable = true; lsp.enable = false; };
        nix = { enable = true; lsp.enable = false; };
        python = { enable = true; lsp.enable = false; };
        rust = {
          enable = true;
          lsp.enable = false;
          extensions = {
            crates-nvim.enable = false;
            rustaceanvim.enable = false;
          };
        };
        scss = { enable = true; lsp.enable = false; };
        sql = { enable = true; lsp.enable = false; };
        terraform = { enable = true; lsp.enable = false; };
        toml = { enable = true; lsp.enable = false; };
        tsx = { enable = true; lsp.enable = false; };
        typescript = { enable = true; lsp.enable = false; };
        typst = { enable = true; lsp.enable = false; };
        xml = { enable = true; lsp.enable = false; };
        yaml = { enable = true; lsp.enable = false; };
        zig = { enable = true; lsp.enable = false; };
      };

      globals.rustaceanvim = mkLuaInline ''
        function()
          return {
            tools = {
              float_win_config = { border = "rounded" },
            },
            server = {
              auto_attach = function(bufnr)
                return vim.bo[bufnr].buftype == "" and not vim.b[bufnr].bigfile
              end,
              capabilities = _G.__michi_lsp_capabilities and _G.__michi_lsp_capabilities() or vim.lsp.protocol.make_client_capabilities(),
              on_attach = function(_, bufnr)
                local map = function(keys, func, desc)
                  vim.keymap.set("n", keys, func, { buffer = bufnr, desc = "Rust: " .. desc })
                end

                map("<leader>re", "<cmd>RustLsp expandMacro<cr>", "Expand macro")
                map("<leader>rc", "<cmd>RustLsp openCargo<cr>", "Open Cargo.toml")
                map("<leader>rp", "<cmd>RustLsp parentModule<cr>", "Parent module")
                map("<leader>rd", "<cmd>RustLsp renderDiagnostic<cr>", "Render diagnostic")
                map("<leader>rr", "<cmd>RustLsp runnables<cr>", "Runnables")
                map("<leader>rt", "<cmd>RustLsp testables<cr>", "Testables")
                map("<leader>rm", "<cmd>RustLsp rebuildProcMacros<cr>", "Rebuild proc macros")
                map("<leader>rk", "<cmd>RustLsp moveItem up<cr>", "Move item up")
                map("<leader>rj", "<cmd>RustLsp moveItem down<cr>", "Move item down")
                map("<leader>ra", "<cmd>RustLsp codeAction<cr>", "Code action (rust)")
                map("<leader>rh", "<cmd>RustLsp hover actions<cr>", "Hover actions")
                map("<leader>rJ", "<cmd>RustLsp joinLines<cr>", "Join lines (Rust)")
                map("<leader>rO", "<cmd>RustLsp openDocs<cr>", "Open docs.rs")
                map("<leader>rC", "<cmd>RustLsp flyCheck<cr>", "Run clippy check")
                map("<leader>rD", "<cmd>RustLsp debuggables<cr>", "Debuggables")
              end,
              default_settings = {
                ["rust-analyzer"] = {
                  cargo = {
                    buildScripts = { enable = true },
                  },
                  checkOnSave = true,
                  check = {
                    command = "clippy",
                    extraArgs = { "--no-deps" },
                  },
                  procMacro = {
                    enable = true,
                    ignored = {
                      ["async-trait"] = { "async_trait" },
                      ["napi-derive"] = { "napi" },
                      ["async-recursion"] = { "async_recursion" },
                    },
                  },
                  inlayHints = {
                    bindingModeHints = { enable = false },
                    chainingHints = { enable = true },
                    closingBraceHints = { enable = true, minLines = 25 },
                    closureReturnTypeHints = { enable = "with_block" },
                    lifetimeElisionHints = { enable = "never" },
                    maxLength = 25,
                    parameterHints = { enable = true },
                    reborrowHints = { enable = "never" },
                    renderColons = true,
                    typeHints = {
                      enable = true,
                      hideClosureInitialization = false,
                      hideNamedConstructor = false,
                    },
                  },
                },
              },
            },
          }
        end
      '';

      augroups = [
        { name = "PythonToolchain"; }
        { name = "GoToolchain"; }
      ];

      autocmds = [
        {
          event = [ "FileType" ];
          group = "PythonToolchain";
          pattern = [ "python" ];
          desc = "Configure Python venv badge, :PythonInterpreter, and <leader>lp";
          callback = mkLuaInline ''
            function(event)
              require("michi_ide.python").configure_buffer(event.buf)
            end
          '';
        }
        {
          event = [ "FileType" ];
          group = "GoToolchain";
          pattern = [ "go" "gomod" "gowork" ];
          desc = "Configure :GoBuildTags for Go workspace buffers";
          callback = mkLuaInline ''
            function(event)
              require("michi_ide.go").configure_buffer(event.buf)
            end
          '';
        }
      ];

      lazy.plugins = {
        "guihua.lua" = {
          package = pkgs.vimPlugins.guihua-lua // { dependencies = [ ]; };
          lazy = true;
        };

        "go.nvim" = {
          package = pkgs.vimPlugins.go-nvim // { dependencies = [ ]; };
          ft = [ "go" "gomod" "gowork" "gotmpl" ];
          after = ''
            local plain_icons = vim.env.NVIM_PLAIN_ICONS == "1"
            require("go").setup({
              lsp_cfg = false,
              lsp_on_attach = false,
              lsp_codelens = false,
              lsp_inlay_hints = { enable = false },
              diagnostic = false,
              textobjects = false,
              gofmt = "gofumpt",
              goimports = "gopls",
              test_runner = "go",
              run_in_floaterm = false,
              dap_debug = false,
              tag_transform = "snakecase",
              tag_options = "json=omitempty",
              verbose = false,
              log_path = vim.fn.stdpath("cache") .. "/gonvim.log",
              icons = plain_icons and { breakpoint = "B ", currentpos = "> " }
                or { breakpoint = "\u{F057} ", currentpos = "▶ " },
            })

            local function require_go_tool(bin, cmd)
              return function()
                if vim.fn.executable(bin) == 0 then
                  vim.notify(("Go tool '%s' is missing from PATH."):format(bin), vim.log.levels.WARN)
                  return
                end
                vim.cmd(cmd)
              end
            end

            local function bind_go(bufnr)
              local map = function(keys, func, desc)
                vim.keymap.set("n", keys, func, { buffer = bufnr, desc = "Go: " .. desc })
              end
              map("<leader>Gt", "<cmd>GoTest<cr>", "Run tests")
              map("<leader>Gf", "<cmd>GoTestFunc<cr>", "Test function")
              map("<leader>Gc", "<cmd>Build coverage<cr>", "Run package coverage")
              map("<leader>Ga", function() require("michi_ide.go").modify_json_tags(true) end, "Add JSON struct tags")
              map("<leader>Gr", function() require("michi_ide.go").modify_json_tags(false) end, "Remove JSON struct tags")
              map("<leader>Gi", function() require("michi_ide.go").implement_interface() end, "Implement interface")
              map("<leader>Ge", require_go_tool("iferr", "GoIfErr"), "Generate if err")
              map("<leader>Gl", "<cmd>Lint<cr>", "Lint")
              map("<leader>Gd", function() require("dap").continue() end, "Start debugger")
              map("<leader>GD", function() require("dap").terminate() end, "Stop debugger")
              map("<leader>Gv", "<cmd>GoVet<cr>", "Vet")
              map("<leader>Gg", "<cmd>GoGenerate<cr>", "Go generate")
              map("<leader>Gm", "<cmd>GoModTidy<cr>", "Go mod tidy")
            end

            local go_keys = vim.api.nvim_create_augroup("GoKeymaps", { clear = true })
            vim.api.nvim_create_autocmd("FileType", {
              group = go_keys,
              pattern = { "go" },
              callback = function(event)
                bind_go(event.buf)
              end,
            })
            for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
              if vim.api.nvim_buf_is_loaded(bufnr) and vim.bo[bufnr].filetype == "go" then
                bind_go(bufnr)
              end
            end
          '';
        };

        rustaceanvim = {
          package = "rustaceanvim";
          ft = [ "rust" "toml" ];
        };

        "clangd_extensions.nvim" = {
          package = pkgs.vimPlugins.clangd_extensions-nvim;
          ft = [ "c" "cpp" "objc" "objcpp" "cuda" ];
          after = ''
            local plain_icons = vim.env.NVIM_PLAIN_ICONS == "1"
            require("clangd_extensions").setup({
              ast = {
                role_icons = plain_icons and {
                  type = "T",
                  declaration = "D",
                  expression = "E",
                  statement = ";",
                  specifier = "S",
                  ["template argument"] = "A",
                } or {
                  type = "\u{EB5B}",
                  declaration = "\u{EA8C}",
                  expression = "\u{EB64}",
                  statement = ";",
                  specifier = "\u{EB62}",
                  ["template argument"] = "\u{EA92}",
                },
                kind_icons = plain_icons and {
                  Compound = "C",
                  Recovery = "R",
                  TranslationUnit = "U",
                  PackExpansion = "P",
                  TemplateTypeParm = "T",
                  TemplateTemplateParm = "T",
                  TemplateParamObject = "T",
                } or {
                  Compound = "\u{EA8B}",
                  Recovery = "\u{EA6C}",
                  TranslationUnit = "\u{EAE9}",
                  PackExpansion = "\u{EA7C}",
                  TemplateTypeParm = "\u{EA92}",
                  TemplateTemplateParm = "\u{EA92}",
                  TemplateParamObject = "\u{EA92}",
                },
                highlights = { detail = "Comment" },
              },
              memory_usage = { border = "rounded" },
              symbol_info = { border = "rounded" },
            })

            local function bind_clangd(bufnr)
              local map = function(keys, func, desc)
                vim.keymap.set("n", keys, func, { buffer = bufnr, desc = "Clangd: " .. desc })
              end
              map("<leader>ch", "<cmd>ClangdSwitchSourceHeader<cr>", "Switch source/header")
              map("<leader>ct", "<cmd>ClangdTypeHierarchy<cr>", "Type hierarchy")
              map("<leader>cm", "<cmd>ClangdMemoryUsage<cr>", "Memory usage")
              map("<leader>cs", "<cmd>ClangdSymbolInfo<cr>", "Symbol info")
              map("<leader>cA", "<cmd>ClangdAST<cr>", "View AST")
            end

            vim.api.nvim_create_autocmd("FileType", {
              group = vim.api.nvim_create_augroup("ClangdKeymaps", { clear = true }),
              pattern = { "c", "cpp", "objc", "objcpp", "cuda" },
              callback = function(event)
                bind_clangd(event.buf)
              end,
            })
            local clangd_fts = { c = true, cpp = true, objc = true, objcpp = true, cuda = true }
            for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
              if vim.api.nvim_buf_is_loaded(bufnr) and clangd_fts[vim.bo[bufnr].filetype] then
                bind_clangd(bufnr)
              end
            end
          '';
        };
      };
    };
  };
}
