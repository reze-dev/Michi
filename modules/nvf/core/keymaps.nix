_: {
  michi.nvfModules.keymaps = { lib, ... }: let
    inherit (lib.nvim.dag) entryAfter;
  in {
    vim = {
      keymaps = [
        # Better escape (preserve literal jk in prompt buffers)
        {
          key = "jk";
          mode = [ "i" ];
          lua = true;
          expr = true;
          silent = true;
          desc = "Exit insert mode in editor buffers";
          action = ''
            function()
              return vim.bo.buftype == "prompt" and "jk" or "<Esc>"
            end
          '';
        }

        # File & Quit
        {
          key = "<leader>w";
          mode = [ "n" ];
          silent = true;
          desc = "Save file";
          action = "<cmd>w<cr>";
        }
        {
          key = "<leader>qq";
          mode = [ "n" ];
          silent = true;
          desc = "Quit window";
          action = "<cmd>q<cr>";
        }
        {
          key = "<leader>Q";
          mode = [ "n" ];
          silent = true;
          desc = "Quit all (confirm)";
          action = "<cmd>confirm qa<cr>";
        }

        # Build / Task / Run shortcuts (trigger lazy michi-ide commands)
        {
          key = "<leader>cb";
          mode = [ "n" ];
          silent = true;
          desc = "Build project";
          action = "<cmd>Build<cr>";
        }
        {
          key = "<leader>cB";
          mode = [ "n" ];
          silent = true;
          desc = "Stop build";
          action = "<cmd>BuildStop<cr>";
        }
        {
          key = "<leader>cR";
          mode = [ "n" ];
          silent = true;
          desc = "Run program";
          action = "<cmd>Run<cr>";
        }
        {
          key = "<leader>ck";
          mode = [ "n" ];
          silent = true;
          desc = "Pick project task";
          action = "<cmd>Tasks<cr>";
        }

        # Clear search highlights
        {
          key = "<leader>nh";
          mode = [ "n" ];
          silent = true;
          desc = "Clear search highlights";
          action = "<cmd>nohlsearch<cr>";
        }
        {
          key = "<Esc>";
          mode = [ "n" ];
          silent = true;
          desc = "Clear search highlights";
          action = "<cmd>nohlsearch<cr>";
        }

        # Window resizing (Ctrl-h/j/k/l owned by vim-tmux-navigator)
        {
          key = "<C-Up>";
          mode = [ "n" ];
          silent = true;
          desc = "Increase window height";
          action = "<cmd>resize +2<cr>";
        }
        {
          key = "<C-Down>";
          mode = [ "n" ];
          silent = true;
          desc = "Decrease window height";
          action = "<cmd>resize -2<cr>";
        }
        {
          key = "<C-Left>";
          mode = [ "n" ];
          silent = true;
          desc = "Decrease window width";
          action = "<cmd>vertical resize -2<cr>";
        }
        {
          key = "<C-Right>";
          mode = [ "n" ];
          silent = true;
          desc = "Increase window width";
          action = "<cmd>vertical resize +2<cr>";
        }

        # Window splits
        {
          key = "<leader>|";
          mode = [ "n" ];
          silent = true;
          desc = "Vertical split";
          action = "<cmd>vsplit<cr>";
        }
        {
          key = "<leader>-";
          mode = [ "n" ];
          silent = true;
          desc = "Horizontal split";
          action = "<cmd>split<cr>";
        }
        {
          key = "<leader>qw";
          mode = [ "n" ];
          silent = true;
          desc = "Close window";
          action = "<cmd>close<cr>";
        }

        # Buffer navigation (<S-h>/<S-l> shadow H/L intentionally)
        {
          key = "<S-h>";
          mode = [ "n" ];
          silent = true;
          desc = "Previous buffer";
          action = "<cmd>bprevious<cr>";
        }
        {
          key = "<S-l>";
          mode = [ "n" ];
          silent = true;
          desc = "Next buffer";
          action = "<cmd>bnext<cr>";
        }
        {
          key = "<leader>bd";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Close buffer, keep split";
          action = "function() Snacks.bufdelete() end";
        }
        {
          key = "<leader>bD";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Force close buffer, keep split";
          action = "function() Snacks.bufdelete({ force = true }) end";
        }

        # Visual line movement & indenting
        {
          key = "J";
          mode = [ "x" ];
          silent = true;
          desc = "Move selection down";
          action = ":<C-u>m '>+1<cr>gv=gv";
        }
        {
          key = "K";
          mode = [ "x" ];
          silent = true;
          desc = "Move selection up";
          action = ":<C-u>m '<-2<cr>gv=gv";
        }
        {
          key = "<";
          mode = [ "x" ];
          silent = true;
          desc = "Indent left";
          action = "<gv";
        }
        {
          key = ">";
          mode = [ "x" ];
          silent = true;
          desc = "Indent right";
          action = ">gv";
        }

        # Centered scrolling and search
        {
          key = "<C-d>";
          mode = [ "n" ];
          silent = true;
          desc = "Scroll down (centered)";
          action = "<C-d>zz";
        }
        {
          key = "<C-u>";
          mode = [ "n" ];
          silent = true;
          desc = "Scroll up (centered)";
          action = "<C-u>zz";
        }
        {
          key = "n";
          mode = [ "n" ];
          silent = true;
          desc = "Next search result (centered)";
          action = "nzzzv";
        }
        {
          key = "N";
          mode = [ "n" ];
          silent = true;
          desc = "Previous search result (centered)";
          action = "Nzzzv";
        }

        # Join lines without moving cursor
        {
          key = "J";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Join lines";
          action = ''
            function()
              local cursor = vim.api.nvim_win_get_cursor(0)
              vim.cmd.normal({ args = { vim.v.count1 .. "J" }, bang = true })
              vim.api.nvim_win_set_cursor(0, cursor)
            end
          '';
        }

        # Visual-only register-preserving paste/delete
        {
          key = "<leader>p";
          mode = [ "x" ];
          silent = true;
          desc = "Paste without overwriting register";
          action = "P";
        }
        {
          key = "<leader>d";
          mode = [ "x" ];
          silent = true;
          desc = "Delete without yanking";
          action = ''"_d'';
        }

        # UI toggles & Terminal
        {
          key = "<leader>uw";
          mode = [ "n" ];
          silent = true;
          desc = "Toggle trim whitespace on save";
          action = "<cmd>TrimToggle<cr>";
        }
        {
          key = "<Esc><Esc>";
          mode = [ "t" ];
          silent = true;
          desc = "Exit terminal mode";
          action = "<C-\\><C-n>";
        }

        # Quickfix navigation
        {
          key = "]q";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Next quickfix item";
          action = ''
            function()
              if pcall(vim.cmd, { cmd = "cnext", count = vim.v.count1 }) then
                vim.cmd("normal! zz")
              end
            end
          '';
        }
        {
          key = "[q";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Previous quickfix item";
          action = ''
            function()
              if pcall(vim.cmd, { cmd = "cprev", count = vim.v.count1 }) then
                vim.cmd("normal! zz")
              end
            end
          '';
        }

        # Select all & Built-in Undotree & Plugin status
        {
          key = "<leader><C-a>";
          mode = [ "n" ];
          silent = true;
          desc = "Select all";
          action = "ggVG";
        }
        {
          key = "<leader>uu";
          mode = [ "n" ];
          silent = true;
          desc = "Toggle built-in Undotree";
          action = "<cmd>Undotree<cr>";
        }
        {
          key = "<leader>L";
          mode = [ "n" ];
          silent = true;
          desc = "Show plugin load status";
          action = "<cmd>PackStatus<cr>";
        }
      ];

      # Lazy builtin Neovim 0.12 optional packages + Nix/lz.n PackStatus parity command
      pluginRC.builtin-lazy-packs = entryAfter [ "basic" ] ''
        local function lazy_packadd_cmd(cmd_name, pack_name, nargs)
          local opts = {
            nargs = nargs or "*",
            bang = true,
            desc = "Lazy-load built-in " .. pack_name,
          }
          if opts.nargs ~= 0 then
            opts.complete = "file"
          end
          vim.api.nvim_create_user_command(cmd_name, function(ev)
            pcall(vim.api.nvim_del_user_command, cmd_name)
            vim.cmd.packadd(pack_name)
            vim.cmd({
              cmd = cmd_name,
              args = #ev.fargs > 0 and ev.fargs or nil,
              bang = ev.bang,
              mods = ev.smods,
              range = ev.range > 0 and { ev.line1, ev.line2 } or nil,
              count = ev.count ~= -1 and ev.count or nil,
            })
          end, opts)
        end

        lazy_packadd_cmd("Undotree", "nvim.undotree", 0)
        lazy_packadd_cmd("DiffTool", "nvim.difftool", "*")
        lazy_packadd_cmd("Cfilter", "cfilter", "+")
        lazy_packadd_cmd("Lfilter", "cfilter", "+")

        vim.api.nvim_create_user_command("PackStatus", function()
          local s = _G.__michi_plugin_stats and _G.__michi_plugin_stats() or { loaded = 0, count = 0, eager = {}, opt_loaded = {}, opt_pending = {} }
          local lines = {
            string.format("NVF / mnw + lz.n Plugin Status (%d loaded / %d total)", s.loaded, s.count),
            "",
            "Eager (pack/mnw/start):",
          }
          for _, name in ipairs(s.eager or {}) do
            lines[#lines + 1] = "  [loaded] " .. name
          end
          lines[#lines + 1] = ""
          lines[#lines + 1] = "Lazy Loaded (pack/mnw/opt):"
          for _, name in ipairs(s.opt_loaded or {}) do
            lines[#lines + 1] = "  [loaded] " .. name
          end
          lines[#lines + 1] = ""
          lines[#lines + 1] = "Lazy Pending (pack/mnw/opt):"
          for _, name in ipairs(s.opt_pending or {}) do
            lines[#lines + 1] = "  [lazy]   " .. name
          end
          if package.loaded.snacks and Snacks.win then
            Snacks.win({
              text = table.concat(lines, "\n"),
              title = " Plugin Status ",
              title_pos = "center",
              border = "rounded",
              width = 0.6,
              height = 0.75,
              bo = { filetype = "markdown", modifiable = false, readonly = true },
            })
          else
            vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO)
          end
        end, { desc = "Show Nix/lz.n plugin status" })
      '';
    };
  };
}
