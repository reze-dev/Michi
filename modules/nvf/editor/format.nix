_: {
  michi.nvfModules.format = { pkgs, lib, ... }: let
    inherit (lib.generators) mkLuaInline;
    inherit (lib.modules) mkForce;
    inherit (lib.nvim.dag) entryAfter;
  in {
    vim = {
      formatter.conform-nvim = {
        enable = true;
        setupOpts = {
          notify_no_formatters = false;
          format_on_save = null;
          format_after_save = null;
          formatters_by_ft = {
            c = [ "clang-format" ];
            cpp = [ "clang-format" ];
            rust = [ "rustfmt" ];
            go = mkLuaInline ''
              function()
                local imports = vim.fn.executable("goimports-reviser") == 1 and "goimports-reviser" or "goimports"
                local fmt = vim.fn.executable("gofumpt") == 1 and "gofumpt" or "gofmt"
                return { imports, fmt }
              end
            '';
            zig = [ "zigfmt" ];
            lua = [ "stylua" ];
            python = [ "ruff_organize_imports" "ruff_format" ];
            toml = [ "taplo" ];
            javascript = [ "prettier" ];
            typescript = [ "prettier" ];
            javascriptreact = [ "prettier" ];
            typescriptreact = [ "prettier" ];
            html = [ "prettier" ];
            css = [ "prettier" ];
            scss = [ "prettier" ];
            json = [ "prettier" ];
            jsonc = [ "prettier" ];
            yaml = [ "prettier" ];
            "yaml.docker-compose" = [ "prettier" ];
            "yaml.helm-values" = [ "prettier" ];
            terraform = [ "terraform_fmt" ];
            "terraform-vars" = [ "terraform_fmt" ];
            markdown = [ "prettier" ];
            "markdown.mdx" = [ "prettier" ];
            graphql = [ "prettier" ];
            nix = mkLuaInline ''{ "nixfmt", "alejandra", stop_after_first = true }'';
            fish = [ "fish_indent" ];
            sh = [ "shfmt" ];
            bash = [ "shfmt" ];
            sql = [ "sqlfluff" ];
          };
          formatters = {
            prettier = {
              prepend_args = mkLuaInline ''
                function(_, ctx)
                  local args = {}
                  local git = require("michi_ide.project").git_root(ctx.dirname)
                  local stop = git and vim.fs.dirname(git)
                  for _, name in ipairs({ ".gitignore", ".prettierignore" }) do
                    local file = vim.fs.find(name, { path = ctx.dirname, upward = true, stop = stop, type = "file" })[1]
                    if file then
                      vim.list_extend(args, { "--ignore-path", file })
                    end
                  end
                  return args
                end
              '';
            };
            ruff_format.command = mkLuaInline ''
              function(_, ctx)
                local py = require("michi_ide.python")
                return py.tool(py.root(ctx.filename), "ruff")
              end
            '';
            ruff_organize_imports.command = mkLuaInline ''
              function(_, ctx)
                local py = require("michi_ide.python")
                return py.tool(py.root(ctx.filename), "ruff")
              end
            '';
            sqlfluff = {
              command = mkLuaInline ''
                function(_, ctx)
                  return require("michi_ide.sql").command(ctx.filename)
                end
              '';
              cwd = mkLuaInline ''
                function(_, ctx)
                  return require("michi_ide.sql").root(ctx.filename)
                end
              '';
              args = mkLuaInline ''
                function(_, ctx)
                  return vim.list_extend({ "fix" }, require("michi_ide.sql").stdin_args(ctx.filename))
                end
              '';
            };
          };
        };
      };

      lazy.plugins.conform-nvim = {
        lazy = true;
        event = mkForce null;
        cmd = mkForce [ "ConformInfo" "Format" ];
        keys = [
          {
            key = "<leader>uf";
            mode = "n";
            action = "<cmd>FormatToggleBuf<cr>";
            desc = "Toggle format on save for buffer";
          }
          {
            key = "<leader>cf";
            mode = [ "n" "x" ];
            lua = true;
            action = ''
              function()
                local started = require("conform").format({ async = true, lsp_format = "fallback" })
                if not started then
                  vim.notify("No formatter available for this buffer. See :ConformInfo for details", vim.log.levels.WARN)
                end
              end
            '';
            desc = "Format buffer/selection";
          }
        ];
        after = ''
          vim.api.nvim_create_user_command("Format", function()
            local started = require("conform").format({ async = true, lsp_format = "fallback" })
            if not started then
              vim.notify("No formatter available for this buffer. See :ConformInfo for details", vim.log.levels.WARN)
            end
          end, { desc = "Format the current buffer" })
        '';
      };

      augroups = [
        { name = "Autoformat"; }
      ];
      autocmds = [
        {
          event = [ "BufWritePre" ];
          group = "Autoformat";
          desc = "Format on save";
          callback = mkLuaInline ''
            function(event)
              local buf = event.buf
              local ft = vim.bo[buf].filetype
              if ft == "gitcommit" or ft == "gitrebase" or ft == "markdown" or ft == "markdown.mdx" then
                return
              end
              if vim.bo[buf].buftype ~= "" or vim.b[buf].bigfile or vim.b[buf].disable_autoformat or vim.g.disable_autoformat then
                return
              end
              local file = vim.api.nvim_buf_get_name(buf)
              if file ~= "" and vim.fs.root(file, ".nvim-format-off") then
                return
              end
              require("conform").format({ bufnr = buf, async = false, timeout_ms = 750, lsp_format = "fallback" })
            end
          '';
        }
      ];

      pluginRC.conform-toggles = entryAfter [ "basic" ] ''
        vim.api.nvim_create_user_command("FormatToggle", function()
          vim.g.disable_autoformat = not vim.g.disable_autoformat
          vim.notify("Autoformat " .. (vim.g.disable_autoformat and "disabled" or "enabled"), vim.log.levels.INFO)
        end, { desc = "Toggle autoformat on save" })

        vim.api.nvim_create_user_command("FormatToggleBuf", function()
          vim.b.disable_autoformat = not vim.b.disable_autoformat
          vim.notify("Autoformat (buffer) " .. (vim.b.disable_autoformat and "disabled" or "enabled"), vim.log.levels.INFO)
        end, { desc = "Toggle autoformat on save (buffer)" })
      '';
    };
  };
}
