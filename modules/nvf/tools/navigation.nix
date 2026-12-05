_: {
  michi.nvfModules.navigation = { pkgs, lib, ... }: let
    inherit (lib.generators) mkLuaInline;
    inherit (lib.nvim.dag) entryAfter;
    harpoonSlotKeys =
      (lib.genList (i: let idx = toString (i + 1); in {
        key = "<leader>h${idx}";
        mode = "n";
        lua = true;
        action = "function() require('michi_ide.harpoon').list():select(${idx}) end";
        desc = "Harpoon: file ${idx}";
      }) 9)
      ++ (lib.genList (i: let idx = toString (i + 1); in {
        key = "<leader>${idx}";
        mode = "n";
        lua = true;
        action = "function() require('michi_ide.harpoon').list():select(${idx}) end";
        desc = "Harpoon: file ${idx}";
      }) 5);
  in {
    vim = {
      navigation.harpoon.enable = false;
      utility = {
        oil-nvim.enable = false;
        motion = {
          flash-nvim.enable = false;
          precognition.enable = false;
        };
      };
      binds.hardtime-nvim.enable = false;

      augroups = [
        { name = "OilDirectoryBootstrap"; }
      ];
      autocmds = [
        {
          event = [ "BufAdd" ];
          group = "OilDirectoryBootstrap";
          nested = true;
          desc = "Lazy-load oil.nvim when opening a directory buffer";
          callback = mkLuaInline ''
            function(ev)
              if ev.file ~= "" and vim.fn.isdirectory(ev.file) == 1 then
                pcall(vim.api.nvim_del_augroup_by_name, "OilDirectoryBootstrap")
                require("lz.n").trigger_load("oil-nvim")
                vim.api.nvim_exec_autocmds(ev.event, { group = "Oil", buffer = ev.buf, modeline = false })
              end
            end
          '';
        }
        {
          event = [ "BufReadCmd" ];
          group = "OilDirectoryBootstrap";
          pattern = [ "oil://*" "oil-ssh://*" ];
          nested = true;
          desc = "Lazy-load oil.nvim on oil:// and oil-ssh:// URIs";
          callback = mkLuaInline ''
            function(ev)
              pcall(vim.api.nvim_del_augroup_by_name, "OilDirectoryBootstrap")
              require("lz.n").trigger_load("oil-nvim")
              vim.api.nvim_exec_autocmds(ev.event, { group = "Oil", buffer = ev.buf, modeline = false })
            end
          '';
        }
      ];

      # Eagerly initialize Oil before Neovim processes CLI directory args (matches Fedora lazy = not directory_start)
      pluginRC.oil-directory-start = entryAfter [ "lazyConfigs" ] ''
        for _, arg in ipairs(vim.fn.argv()) do
          if vim.startswith(arg, "oil://") or vim.startswith(arg, "oil-ssh://") or vim.fn.isdirectory(arg) == 1 then
            pcall(vim.api.nvim_del_augroup_by_name, "OilDirectoryBootstrap")
            require("lz.n").trigger_load("oil-nvim")
            break
          end
        end
      '';

      lazy.plugins = {
        harpoon = {
          package = "harpoon";
          keys = [
            {
              key = "<leader>a";
              mode = "n";
              lua = true;
              action = ''
                function()
                  if vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) ~= "" then
                    require("michi_ide.harpoon").list():add()
                  end
                end
              '';
              desc = "Harpoon: add file";
            }
            {
              key = "<leader>ha";
              mode = "n";
              lua = true;
              action = ''
                function()
                  if vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) ~= "" then
                    require("michi_ide.harpoon").list():add()
                  end
                end
              '';
              desc = "Harpoon: add file";
            }
            {
              key = "<C-e>";
              mode = "n";
              lua = true;
              action = "function() require('harpoon').ui:toggle_quick_menu(require('michi_ide.harpoon').list()) end";
              desc = "Harpoon: toggle menu";
            }
            {
              key = "<leader>hh";
              mode = "n";
              lua = true;
              action = "function() require('harpoon').ui:toggle_quick_menu(require('michi_ide.harpoon').list()) end";
              desc = "Harpoon: toggle menu";
            }
            {
              key = "<leader>hr";
              mode = "n";
              lua = true;
              action = "function() require('michi_ide.harpoon').list():remove() end";
              desc = "Harpoon: remove file";
            }
            {
              key = "<leader>hf";
              mode = "n";
              lua = true;
              action = "function() require('michi_ide.harpoon').pick() end";
              desc = "Harpoon: find marked file";
            }
            {
              key = "[h";
              mode = "n";
              lua = true;
              action = "function() require('michi_ide.harpoon').step(-1) end";
              desc = "Harpoon: previous file";
            }
            {
              key = "]h";
              mode = "n";
              lua = true;
              action = "function() require('michi_ide.harpoon').step(1) end";
              desc = "Harpoon: next file";
            }
          ] ++ harpoonSlotKeys;
          after = ''
            require("michi_ide.harpoon").setup()
          '';
        };

        oil-nvim = {
          package = "oil-nvim";
          cmd = [ "Oil" ];
          before = ''
            pcall(vim.api.nvim_del_augroup_by_name, "OilDirectoryBootstrap")
            pcall(require("lz.n").trigger_load, "nvim-web-devicons")
          '';
          setupModule = "oil";
          keys = [
            {
              key = "<leader>E";
              mode = "n";
              action = "<cmd>Oil --float<cr>";
              desc = "Open floating file explorer";
            }
            {
              key = "<leader>fe";
              mode = "n";
              lua = true;
              action = "function() require('oil').open(require('michi_ide.project').root()) end";
              desc = "Explore project root";
            }
            {
              key = "<leader>pe";
              mode = "n";
              lua = true;
              action = "function() require('oil').open(require('michi_ide.project').root()) end";
              desc = "Explore project root";
            }
            {
              key = "<leader>e";
              mode = "n";
              action = "<cmd>Oil<cr>";
              desc = "Open file explorer (Oil)";
            }
            {
              key = "<leader>fR";
              mode = "n";
              lua = true;
              action = ''
                function()
                  vim.ui.input({ prompt = "SSH destination (user@host or alias): " }, function(host)
                    if not host or host == "" then return end
                    if not host:match("^[%w_][%w_.@:-]*$") then
                      vim.notify("Enter an SSH host or alias", vim.log.levels.WARN)
                      return
                    end
                    require("oil").open("oil-ssh://" .. host .. "/")
                  end)
                end
              '';
              desc = "Browse remote files (SSH)";
            }
            {
              key = "-";
              mode = "n";
              action = "<cmd>Oil<cr>";
              desc = "Open parent directory";
            }
          ];
          setupOpts = {
            default_file_explorer = true;
            columns = mkLuaInline ''
              (function()
                local cols = {}
                if vim.env.NVIM_PLAIN_ICONS ~= "1" then
                  cols[#cols + 1] = "icon"
                end
                if vim.fn.has("win32") == 0 then
                  cols[#cols + 1] = "permissions"
                end
                cols[#cols + 1] = "size"
                return cols
              end)()
            '';
            buf_options = {
              buflisted = false;
              bufhidden = "hide";
            };
            win_options = {
              wrap = false;
              signcolumn = "no";
              cursorcolumn = false;
              foldcolumn = "0";
              spell = false;
              list = false;
              conceallevel = 3;
              concealcursor = "nvic";
            };
            delete_to_trash = true;
            skip_confirm_for_simple_edits = true;
            prompt_save_on_select_new_entry = true;
            cleanup_delay_ms = 2000;
            lsp_file_methods = {
              timeout_ms = 1000;
              autosave_changes = false;
            };
            constrain_cursor = "editable";
            watch_for_changes = true;
            use_default_keymaps = false;
            keymaps = {
              "g?" = "actions.show_help";
              "<CR>" = "actions.select";
              "<C-v>" = mkLuaInline ''{ "actions.select", opts = { vertical = true }, desc = "Open in vsplit" }'';
              "<C-s>" = mkLuaInline ''{ "actions.select", opts = { horizontal = true }, desc = "Open in hsplit" }'';
              "<C-t>" = mkLuaInline ''{ "actions.select", opts = { tab = true }, desc = "Open in new tab" }'';
              "<C-p>" = "actions.preview";
              "<C-c>" = "actions.close";
              "q" = "actions.close";
              "<C-r>" = "actions.refresh";
              "-" = "actions.parent";
              "_" = "actions.open_cwd";
              "`" = "actions.cd";
              "~" = mkLuaInline ''{ "actions.cd", opts = { scope = "tab" }, desc = ":tcd to the directory" }'';
              "gs" = "actions.change_sort";
              "gx" = "actions.open_external";
              "g." = "actions.toggle_hidden";
              "g\\" = "actions.toggle_trash";
            };
            view_options = {
              show_hidden = true;
              is_hidden_file = mkLuaInline ''
                function(name, _)
                  return vim.startswith(name, ".")
                end
              '';
              is_always_hidden = mkLuaInline ''
                function(name, _)
                  return name == ".." or name == ".git"
                end
              '';
              natural_order = true;
              case_insensitive = false;
              sort = [
                [ "type" "asc" ]
                [ "name" "asc" ]
              ];
            };
            float = {
              padding = 2;
              max_width = 90;
              max_height = 0;
              border = "rounded";
              win_options.winblend = 0;
            };
          };
        };

        flash-nvim = {
          package = "flash-nvim";
          setupModule = "flash";
          setupOpts = { };
          keys = [
            {
              key = "s";
              mode = [ "x" "o" ];
              lua = true;
              action = "function() require('flash').jump() end";
              desc = "Flash jump";
            }
            {
              key = "S";
              mode = [ "x" "o" ];
              lua = true;
              action = "function() require('flash').treesitter() end";
              desc = "Flash treesitter";
            }
            {
              key = "r";
              mode = "o";
              lua = true;
              action = "function() require('flash').remote() end";
              desc = "Remote Flash";
            }
            {
              key = "R";
              mode = [ "o" "x" ];
              lua = true;
              action = "function() require('flash').treesitter_search() end";
              desc = "Treesitter search";
            }
            {
              key = "<c-s>";
              mode = "c";
              lua = true;
              action = "function() require('flash').toggle() end";
              desc = "Toggle Flash search";
            }
          ];
        };

        vim-tmux-navigator = {
          package = pkgs.vimPlugins.vim-tmux-navigator;
          cmd = [ "TmuxNavigateLeft" "TmuxNavigateDown" "TmuxNavigateUp" "TmuxNavigateRight" ];
          keys = [
            {
              key = "<C-h>";
              mode = "n";
              action = "<cmd>TmuxNavigateLeft<cr>";
              desc = "Navigate left (tmux-aware)";
            }
            {
              key = "<C-j>";
              mode = "n";
              action = "<cmd>TmuxNavigateDown<cr>";
              desc = "Navigate down (tmux-aware)";
            }
            {
              key = "<C-k>";
              mode = "n";
              action = "<cmd>TmuxNavigateUp<cr>";
              desc = "Navigate up (tmux-aware)";
            }
            {
              key = "<C-l>";
              mode = "n";
              action = "<cmd>TmuxNavigateRight<cr>";
              desc = "Navigate right (tmux-aware)";
            }
          ];
        };

        hardtime-nvim = {
          package = "hardtime-nvim";
          cmd = [ "Hardtime" ];
          setupModule = "hardtime";
          keys = [
            {
              key = "<leader>uh";
              mode = "n";
              lua = true;
              action = "function() require('hardtime').toggle() end";
              desc = "Toggle Hardtime (motion trainer)";
            }
          ];
          setupOpts = {
            enabled = false;
            max_count = 3;
            disabled_filetypes = [
              "qf" "netrw" "NvimTree" "lazy" "mason" "oil"
              "snacks_dashboard" "snacks_picker_input" "snacks_picker_list"
              "dashboard" "trouble" "harpoon" "help" "undotree"
              "dap-view" "dap-view-term" "dap-repl"
            ];
            disabled_buftypes = [ "nofile" "prompt" "quickfix" "terminal" ];
          };
        };

        precognition-nvim = {
          package = "precognition-nvim";
          cmd = [ "Precognition" ];
          setupModule = "precognition";
          keys = [
            {
              key = "<leader>up";
              mode = "n";
              lua = true;
              action = "function() require('precognition').toggle() end";
              desc = "Toggle Precognition (motion guide)";
            }
          ];
          setupOpts = {
            startVisible = false;
            showBlankVirtLine = true;
          };
        };
      };
    };
  };
}
