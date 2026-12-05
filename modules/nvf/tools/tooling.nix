_: {
  michi.nvfModules.tooling = { pkgs, lib, ... }: let
    inherit (lib.generators) mkLuaInline;
  in {
    vim = {
      extraPackages = with pkgs; [
        # Language Servers
        clang-tools
        rust-analyzer
        gopls
        basedpyright
        lua-language-server
        typescript
        typescript-language-server
        vtsls
        vscode-langservers-extracted
        yaml-language-server
        bash-language-server
        ansible-language-server
        cmake-language-server
        neocmakelsp
        groovy-language-server
        helm-ls
        lemminx
        marksman
        dockerfile-language-server
        docker-compose-language-service
        terraform-ls
        taplo
        tombi
        zls
        nil
        nixd
        systemd-lsp

        # Formatters
        rustfmt
        gotools
        gofumpt
        goimports-reviser
        stylua
        ruff
        prettier
        nixfmt
        alejandra
        shfmt
        fish
        sqlfluff
        sqruff
        zig

        # Linters & Diagnostics
        golangci-lint
        shellcheck
        yamllint
        ansible-lint
        tflint
        statix
        deadnix
        markdownlint-cli2
        mypy
        # Note: hadolint is omitted because nixpkgs hadolint fails on GHC 9.12 (spdx / Cabal-syntax).

        # Build / Debug / Tooling
        gdb
        cmake
        ninja
        gnumake
        uv
        vscode-extensions.vadimcn.vscode-lldb.adapter
        delve
        go_latest
        gomodifytags
        impl
        iferr
        gotests
        cargo
        rustc
        clippy
        nodejs
        ripgrep
        fd
        lazygit
        graphviz
        tree-sitter
      ];

      # Native NVF :checkhealth ide parity adapted for declarative NixOS provisioning.
      healthchecks.ide = {
        "Neovim IDE" = mkLuaInline ''
          local health = vim.health
          if vim.fn.has("nvim-0.12") == 1 then
            health.ok("Neovim " .. tostring(vim.version()) .. " (Nix NVF + mnw/lz.n)")
          else
            health.error("Neovim 0.12+ is required")
          end

          if _G.__michi_plugin_stats then
            local s = _G.__michi_plugin_stats()
            health.info(string.format("mnw / lz.n plugins: %d/%d currently loaded", s.loaded, s.count))
          end

          health.info("Dependencies managed declaratively via Nix (Mason/runtime installers disabled)")

          local config_dir = type(_G.mnw) == "table" and _G.mnw.configDir or nil
          if config_dir then
            local has_fuzzy = false
            for _, sub in ipairs({ "/pack/mnw/opt/blink-cmp", "/pack/mnw/start/blink-cmp" }) do
              local p = config_dir .. sub .. "/target/release/libblink_cmp_fuzzy.so"
              if vim.uv.fs_stat(p) then
                has_fuzzy = true
                health.ok("blink.cmp Rust fuzzy library present → " .. p)
                break
              end
            end
            if not has_fuzzy then
              health.info("blink.cmp Rust fuzzy library check skipped or provided via luajit cpath")
            end
          end

          local theme = package.loaded.michi_theme or require("michi_theme")
          local active = theme.read_base46_theme() or theme.DEFAULT_THEME
          local cache_file = theme.cache_dir .. "/" .. active .. ".luac"
          if vim.uv.fs_stat(cache_file) then
            health.ok("Base46 compiled theme cache active (" .. active .. ") → " .. cache_file)
          else
            health.info("Base46 theme cache not compiled yet (" .. active .. "); run :Base46Compile")
          end
        '';

        "Toolchains" = mkLuaInline ''
          local health = vim.health
          local tools = {
            ["Navigation"] = { "git", "rg", "fd" },
            ["Go"] = { "go", "gopls", "gofmt", "gofumpt", "goimports", "goimports-reviser", "dlv", "golangci-lint", "gomodifytags", "iferr", "impl" },
            ["Python"] = { "python3", "uv", "basedpyright-langserver", "ruff" },
            ["Rust"] = { "rustc", "cargo", "rust-analyzer", "rustfmt" },
            ["C/C++"] = { "clangd", "clang-format", "clang-tidy", "cmake", "ninja", "make", "gdb", "codelldb" },
            ["Infrastructure"] = {
              "yaml-language-server", "helm_ls", "ansible-language-server",
              "terraform-ls", "nil", "shellcheck", "shfmt", "fish", "taplo", "sqlfluff",
            },
          }
          local preferred = {
            git = true, go = true, gopls = true, gofmt = true, dlv = true,
            python3 = true, ["basedpyright-langserver"] = true,
            rustc = true, cargo = true, ["rust-analyzer"] = true, rustfmt = true,
            clangd = true, ["clang-format"] = true,
          }
          for name, executables in vim.spairs(tools) do
            health.info("--- " .. name .. " ---")
            for _, exe in ipairs(executables) do
              local path = vim.fn.exepath(exe)
              if path ~= "" then
                health.ok(exe .. " → " .. path)
              elseif preferred[exe] then
                health.warn(exe .. " is missing from PATH")
              else
                health.info(exe .. " unavailable (optional or alternative tool)")
              end
            end
          end
        '';

        "Project Python & SQL" = mkLuaInline ''
          local health = vim.health
          local python = require("michi_ide.python")
          local function source_file(buf)
            if buf <= 0 or vim.bo[buf].buftype ~= "" then return end
            local name = vim.api.nvim_buf_get_name(buf)
            if name ~= "" and not name:match("^%w[%w+.-]*://") then return name end
          end
          local previous_tab = vim.fn.tabpagenr("#")
          local previous_window = vim.fn.winnr("#")
          local file = source_file(vim.api.nvim_get_current_buf())
            or (previous_window > 0 and source_file(vim.fn.winbufnr(previous_window)))
            or (previous_tab > 0 and source_file(vim.fn.tabpagebuflist(previous_tab)[vim.fn.tabpagewinnr(previous_tab)] or -1))
          local root = python.root(file)
          local interpreter = python.interpreter(root)
          if interpreter then
            health.info("Interpreter for " .. root .. " → " .. interpreter)
          else
            health.warn("No Python interpreter found for " .. root)
          end
          local ruff = python.tool(root, "ruff")
          if vim.fn.executable(ruff) == 1 then
            health.ok("Ruff for " .. root .. " → " .. ruff)
          else
            health.info("Ruff unavailable for " .. root)
          end

          if file and vim.filetype.match({ filename = file }) == "sql" then
            local sql = require("michi_ide.sql")
            local command = sql.command(file)
            if vim.fn.executable(command) == 1 then
              health.ok("SQLFluff for " .. sql.root(file) .. " → " .. command)
            else
              health.info("SQLFluff unavailable for " .. sql.root(file))
            end
          end
        '';
      };
    };
  };
}
