_: {
  michi.nvfModules.editing = { pkgs, ... }: {
    vim = {
      autopairs.nvim-autopairs = {
        enable = true;
        setupOpts = {
          check_ts = true;
          ts_config = {
            lua = [ "string" "source" ];
            javascript = [ "string" "template_string" ];
            java = false;
          };
          disable_filetype = [ "snacks_picker_input" "TelescopePrompt" "spectre_panel" ];
          fast_wrap = {
            map = "<M-e>";
            chars = [ "{" "[" "(" ''"'' "'" ];
            pattern = ''[%'%"%>%]%)%}%,]'';
            end_key = "$";
            before_key = "h";
            after_key = "l";
            cursor_pos_before = true;
            keys = "qwertyuiopzxcvbnmasdfghjkl";
            manual_position = true;
            highlight = "Search";
            highlight_grey = "Comment";
          };
        };
      };

      mini = {
        surround.enable = false;
        ai.enable = false;
      };

      lazy.plugins = {
        mini-surround = {
          package = "mini-surround";
          setupModule = "mini.surround";
          event = [ "DeferredUIEnter" ];
          setupOpts = {
            mappings = {
              add = "ys";
              delete = "ds";
              replace = "cs";
              find = "sf";
              find_left = "sF";
              highlight = "sh";
              suffix_last = "l";
              suffix_next = "n";
            };
          };
        };

        mini-ai = {
          package = "mini-ai";
          event = [ "DeferredUIEnter" ];
          after = ''
            local ai = require("mini.ai")
            ai.setup({
              n_lines = 500,
              custom_textobjects = {
                o = ai.gen_spec.treesitter({
                  a = { "@block.outer", "@conditional.outer", "@loop.outer" },
                  i = { "@block.inner", "@conditional.inner", "@loop.inner" },
                }, {}),
                f = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }, {}),
                c = ai.gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }, {}),
                a = ai.gen_spec.treesitter({ a = "@parameter.outer", i = "@parameter.inner" }, {}),
                l = ai.gen_spec.treesitter({ a = "@loop.outer", i = "@loop.inner" }, {}),
                b = ai.gen_spec.treesitter({ a = "@block.outer", i = "@block.inner" }, {}),
              },
            })
          '';
        };

        "persistence.nvim" = {
          package = pkgs.vimPlugins.persistence-nvim;
          setupModule = "persistence";
          event = [ "BufReadPre" ];
          setupOpts = {
            options = [ "buffers" "curdir" "tabpages" "winsize" "help" "globals" "skiprtp" ];
          };
          keys = [
            {
              key = "<leader>qs";
              mode = "n";
              action = "function() require('persistence').load() end";
              lua = true;
              desc = "Restore session";
            }
            {
              key = "<leader>ql";
              mode = "n";
              action = "function() require('persistence').load({ last = true }) end";
              lua = true;
              desc = "Restore last session";
            }
            {
              key = "<leader>qd";
              mode = "n";
              action = "function() require('persistence').stop() end";
              lua = true;
              desc = "Don't save current session";
            }
            {
              key = "<leader>ss";
              mode = "n";
              action = "function() require('persistence').load() end";
              lua = true;
              desc = "Restore session";
            }
            {
              key = "<leader>sl";
              mode = "n";
              action = "function() require('persistence').load({ last = true }) end";
              lua = true;
              desc = "Restore last session";
            }
            {
              key = "<leader>sd";
              mode = "n";
              action = "function() require('persistence').stop() end";
              lua = true;
              desc = "Don't save current session";
            }
          ];
        };
      };
    };
  };
}
