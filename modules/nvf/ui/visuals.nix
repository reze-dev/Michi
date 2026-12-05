_: {
  michi.nvfModules.visuals = { pkgs, lib, ... }: let
    inherit (lib.generators) mkLuaInline;
    inherit (lib.nvim.dag) entryBefore;
    makimaDashboard = pkgs.vimUtils.buildVimPlugin {
      pname = "makima-dashboard";
      version = "1.0.0";
      src = ../plugins/makima-dashboard;
    };
  in {
    vim = {
      ui = {
        noice.enable = false;
        illuminate.enable = false;
        fastaction.enable = false;
        borders.enable = false;
      };
      notify.nvim-notify.enable = false;

      visuals = {
        nvim-web-devicons.enable = true;
        indent-blankline.enable = false;
      };

      startPlugins = [ makimaDashboard ];

      pluginRC.makima-dashboard = entryBefore [ "snacks-nvim" ] ''
        require("makima_dashboard").init()
      '';

      utility.snacks-nvim = {
        enable = true;
        setupOpts = {
          dashboard = {
            enabled = mkLuaInline "vim.fn.argc(-1) == 0";
            sections = mkLuaInline "require('makima_dashboard').sections";
          };
          input.enabled = true;
          scope.enabled = true;
          lazygit.enabled = true;
          notifier = {
            enabled = true;
            style = "compact";
          };
          quickfile.enabled = true;
          statuscolumn.enabled = true;
          terminal = {
            win = {
              keys.term_normal = false;
              on_win = mkLuaInline ''
                function(win)
                  -- Let Neovim terminate jobs naturally on exit instead of stalling ExitPre.
                  win.events = vim.tbl_filter(function(event)
                    return event.event ~= "ExitPre"
                  end, win.events)
                end
              '';
            };
          };
        };
      };

      lazy.plugins = {
        indent-blankline-nvim = {
          package = "indent-blankline-nvim";
          event = [ "BufReadPre" "BufNewFile" ];
          after = ''
            local hooks = require("ibl.hooks")
            hooks.register(hooks.type.ACTIVE, function(bufnr)
              return not vim.b[bufnr].bigfile and not vim.b[bufnr].ibl_disable
            end)
            require("ibl").setup({
              indent = {
                char = "│",
                tab_char = "│",
              },
              scope = {
                show_start = false,
                show_end = false,
                include = {
                  node_type = {
                    ["*"] = {
                      "argument_list", "arguments", "assignment_statement", "block", "chunk",
                      "class", "do_block", "element", "except", "for", "function",
                      "if_statement", "method", "object", "return_statement", "table", "try", "while",
                    },
                  },
                },
              },
              exclude = {
                filetypes = {
                  "help", "dashboard", "snacks_dashboard", "lazy", "mason",
                  "notify", "oil", "harpoon", "toggleterm", "dap-view", "dap-view-term", "dap-repl",
                },
              },
            })
          '';
        };

        nvim-colorizer-lua = {
          package = "nvim-colorizer-lua";
          setupModule = "colorizer";
          ft = [ "css" "scss" "html" "javascript" "typescript" "javascriptreact" "typescriptreact" "lua" ];
          setupOpts = {
            filetypes = [ "css" "scss" "html" "javascript" "typescript" "javascriptreact" "typescriptreact" "lua" ];
            user_default_options = {
              RGB = true;
              RRGGBB = true;
              names = false;
              RRGGBBAA = true;
              AARRGGBB = true;
              rgb_fn = true;
              hsl_fn = true;
              css = true;
              css_fn = true;
              mode = "background";
              tailwind = false;
              virtualtext = "■";
              always_update = false;
            };
          };
        };
      };
    };
  };
}
