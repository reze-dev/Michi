_: {
  michi.nvfModules.treesitter = { pkgs, lib, ... }: let
    inherit (lib.generators) mkLuaInline;
    gp = pkgs.vimPlugins.nvim-treesitter.grammarPlugins;
  in {
    vim = {
      syntaxHighlighting = false;

      treesitter = {
        enable = true;
        addDefaultGrammars = false;
        highlight.enable = false;
        indent.enable = false;
        fold = false;
        textobjects.enable = false;

        filetypeMappings = {
          json5 = [ "jsonc" ];
          yaml = [ "yaml.ansible" "yaml.helm-values" "yaml.docker-compose" ];
          bash = [ "sh" ];
        };

        grammars = with gp; [
          # Systems
          c
          cpp
          rust
          go
          gomod
          gowork
          gosum
          gotmpl
          llvm
          make
          cmake
          zig
          python
          lua
          luadoc
          luap
          # Web
          javascript
          typescript
          tsx
          html
          css
          scss
          # Data
          json
          json5
          yaml
          toml
          xml
          # Config & Infrastructure
          nix
          fish
          bash
          dockerfile
          hcl
          terraform
          groovy
          helm
          typst
          # Docs
          markdown
          markdown_inline
          vimdoc
          vim
          regex
          # Other
          query
          diff
          gitcommit
          gitignore
          git_rebase
          sql
          printf
        ];
      };

      augroups = [
        { name = "TreesitterStart"; }
      ];
      autocmds = [
        {
          event = [ "FileType" ];
          group = "TreesitterStart";
          desc = "Start Tree-sitter highlighting and expression folding per buffer";
          callback = mkLuaInline ''
            function(args)
              local buf = args.buf
              if vim.b[buf].bigfile then
                return
              end
              if vim.bo[buf].buftype == "" and pcall(vim.treesitter.start, buf) and vim.treesitter.highlighter.active[buf] then
                for _, win in ipairs(vim.fn.win_findbuf(buf)) do
                  vim.wo[win][0].foldmethod = "expr"
                  vim.wo[win][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
                end
                return
              end
              local ft = vim.bo[buf].filetype
              if ft ~= "" and not ft:match("^snacks_") then
                if vim.g.syntax_on == nil then
                  vim.cmd("syntax manual")
                end
                if vim.bo[buf].syntax == "" then
                  vim.bo[buf].syntax = ft
                end
              end
            end
          '';
        }
      ];

      lazy.plugins.nvim-treesitter-textobjects = {
        package = "nvim-treesitter-textobjects";
        event = [ "BufReadPre" "BufNewFile" ];
        after = ''
          local move = require("nvim-treesitter-textobjects.move")
          local function motion(key, jump, query, desc)
            vim.keymap.set({ "n", "x", "o" }, key, function()
              if vim.wo.diff and (key == "]c" or key == "[c") then
                vim.cmd.normal({ args = { vim.v.count1 .. key }, bang = true })
                return
              end
              jump(query, "textobjects")
            end, { desc = desc })
          end

          for key, object in pairs({ f = "function", c = "class", a = "parameter" }) do
            local query = "@" .. object .. ".outer"
            motion("]" .. key, move.goto_next_start, query, "Next " .. object)
            motion("[" .. key, move.goto_previous_start, query, "Previous " .. object)
          end
          for key, object in pairs({ F = "function", C = "class" }) do
            local query = "@" .. object .. ".outer"
            motion("]" .. key, move.goto_next_end, query, "End of next " .. object)
            motion("[" .. key, move.goto_previous_end, query, "End of previous " .. object)
          end

          local swap = require("nvim-treesitter-textobjects.swap")
          vim.keymap.set("n", "<leader>cx", function()
            swap.swap_next("@parameter.inner")
          end, { desc = "Swap with next parameter" })
          vim.keymap.set("n", "<leader>cX", function()
            swap.swap_previous("@parameter.inner")
          end, { desc = "Swap with previous parameter" })
        '';
      };

      keymaps = [
        {
          key = "<C-space>";
          mode = [ "n" "x" ];
          lua = true;
          silent = true;
          desc = "Expand syntax selection";
          action = ''
            function()
              vim.treesitter.select("parent", vim.v.count1)
            end
          '';
        }
        {
          key = "<BS>";
          mode = [ "x" ];
          lua = true;
          silent = true;
          desc = "Shrink syntax selection";
          action = ''
            function()
              vim.treesitter.select("child", vim.v.count1)
            end
          '';
        }
      ];
    };
  };
}
