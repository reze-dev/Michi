_: {
  michi.nvfModules.picker = { lib, ... }: let
    inherit (lib.generators) mkLuaInline;
  in {
    vim = {
      utility.snacks-nvim.setupOpts.picker = {
        enabled = true;
        ui_select = true;
        icons.files.enabled = mkLuaInline ''vim.env.NVIM_PLAIN_ICONS ~= "1"'';
        sources.projects = {
          finder = mkLuaInline ''
            function(opts, ctx)
              local project = require("michi_ide.project")
              local roots = vim.deepcopy(opts.projects or {})
              if opts.recent then
                vim.list_extend(roots, project.recent_roots())
              end
              local patterns = vim.list_extend(vim.deepcopy(opts.patterns or {}), project.marker_names())
              return require("snacks.picker.source.recent").projects(vim.tbl_extend("force", opts, {
                recent = false,
                projects = roots,
                patterns = vim.list.unique(patterns),
              }), ctx)
            end
          '';
          confirm = mkLuaInline ''
            function(picker, item)
              picker:close()
              if not item then return end
              local directory = Snacks.picker.util.path(item)
              vim.schedule(function()
                local ok, previous_directory = pcall(vim.fn.chdir, directory, "tabpage")
                if not ok or previous_directory == "" then
                  vim.notify("Could not enter project directory: " .. (directory or "unknown"), vim.log.levels.WARN)
                  return
                end
                local restored = false
                local observer = vim.api.nvim_create_autocmd("SessionLoadPost", {
                  once = true,
                  callback = function() restored = true end,
                })
                local previous = vim.api.nvim_get_current_buf()
                local scratch
                local success, err = pcall(function()
                  local persistence = require("persistence")
                  local has_local_dir = vim.fn.haslocaldir() == 1
                    or (vim.fn.exists(":bcd") == 2 and vim.fn.haslocaldir(-1, -1, previous) == 1)
                  if has_local_dir
                      or vim.bo[previous].modified and (vim.fn.filereadable(persistence.current()) == 1
                        or vim.fn.filereadable(persistence.current({ branch = false })) == 1) then
                    vim.cmd.enew({ mods = { hide = true, keepalt = true } })
                    scratch = vim.api.nvim_get_current_buf()
                  end
                  persistence.load()
                end)
                if not success then
                  vim.notify("Could not restore the project session: " .. tostring(err), vim.log.levels.WARN)
                end
                if not restored then
                  pcall(vim.api.nvim_del_autocmd, observer)
                  if scratch and vim.api.nvim_get_current_buf() == scratch then
                    vim.api.nvim_set_current_buf(previous)
                  end
                  Snacks.picker.files({ cwd = directory })
                end
              end)
            end
          '';
        };
      };

      keymaps = [
        # Project Terminals
        {
          key = "<C-/>";
          mode = [ "n" "t" ];
          lua = true;
          silent = true;
          desc = "Toggle project terminal";
          action = ''
            function()
              local terminal = vim.bo.buftype == "terminal" and vim.b.snacks_terminal
              local cwd = terminal and terminal.cwd or require("michi_ide.project").root()
              Snacks.terminal.toggle(nil, { cwd = cwd, count = 1, win = { position = "float" } })
            end
          '';
        }
        {
          key = "<C-_>";
          mode = [ "n" "t" ];
          lua = true;
          silent = true;
          desc = "Toggle project terminal";
          action = ''
            function()
              local terminal = vim.bo.buftype == "terminal" and vim.b.snacks_terminal
              local cwd = terminal and terminal.cwd or require("michi_ide.project").root()
              Snacks.terminal.toggle(nil, { cwd = cwd, count = 1, win = { position = "float" } })
            end
          '';
        }
        {
          key = "<leader>th";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Toggle horizontal project terminal";
          action = ''
            function()
              local terminal = vim.bo.buftype == "terminal" and vim.b.snacks_terminal
              local cwd = terminal and terminal.cwd or require("michi_ide.project").root()
              Snacks.terminal.toggle(nil, { cwd = cwd, count = 2, win = { position = "bottom" } })
            end
          '';
        }
        {
          key = "<leader>tv";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Toggle vertical project terminal";
          action = ''
            function()
              local terminal = vim.bo.buftype == "terminal" and vim.b.snacks_terminal
              local cwd = terminal and terminal.cwd or require("michi_ide.project").root()
              Snacks.terminal.toggle(nil, { cwd = cwd, count = 3, win = { position = "right" } })
            end
          '';
        }

        # Pickers
        {
          key = "<leader>f/";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Find line in buffer";
          action = "function() Snacks.picker.lines() end";
        }
        {
          key = "<leader>ff";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Find files";
          action = "function() Snacks.picker.files({ cwd = require('michi_ide.project').root(), hidden = true }) end";
        }
        {
          key = "<leader>pf";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Find project files";
          action = "function() Snacks.picker.files({ cwd = require('michi_ide.project').root(), hidden = true }) end";
        }
        {
          key = "<leader>fg";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Live grep";
          action = "function() Snacks.picker.grep({ cwd = require('michi_ide.project').root() }) end";
        }
        {
          key = "<leader>pg";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Grep in project";
          action = "function() Snacks.picker.grep({ cwd = require('michi_ide.project').root() }) end";
        }
        {
          key = "<leader>fb";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Find buffers";
          action = "function() Snacks.picker.buffers() end";
        }
        {
          key = "<leader>fh";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Help tags";
          action = "function() Snacks.picker.help() end";
        }
        {
          key = "<leader>fr";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Recent files";
          action = "function() Snacks.picker.recent() end";
        }
        {
          key = "<leader>fd";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Diagnostics";
          action = "function() Snacks.picker.diagnostics() end";
        }
        {
          key = "<leader>fw";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Find word under cursor";
          action = "function() Snacks.picker.grep_word() end";
        }
        {
          key = "<leader>fk";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Keymaps";
          action = "function() Snacks.picker.keymaps() end";
        }
        {
          key = "<leader>fc";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Commands";
          action = "function() Snacks.picker.commands() end";
        }
        {
          key = "<leader>fm";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Marks";
          action = "function() Snacks.picker.marks() end";
        }
        {
          key = "<leader>fs";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Document symbols";
          action = "function() Snacks.picker.lsp_symbols() end";
        }
        {
          key = "<leader>fS";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Workspace symbols";
          action = "function() Snacks.picker.lsp_workspace_symbols() end";
        }
        {
          key = "<leader>fG";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Find tracked files";
          action = ''
            function()
              local project = require("michi_ide.project")
              local file = vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) or ""
              local root = project.git_root(file ~= "" and file or project.root())
              if not root then
                vim.notify("No Git repository for the current buffer", vim.log.levels.INFO)
                return
              end
              Snacks.picker.git_files({ cwd = root })
            end
          '';
        }
        {
          key = "<leader>fp";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Switch project";
          action = "function() Snacks.picker.projects() end";
        }
        {
          key = "<leader>pp";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Switch project";
          action = "function() Snacks.picker.projects() end";
        }
        {
          key = "<leader>fj";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Jump history";
          action = "function() Snacks.picker.jumps() end";
        }
        {
          key = "<leader>gH";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Git file history";
          action = ''
            function()
              local project = require("michi_ide.project")
              local file = vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) or ""
              local root = project.git_root(file ~= "" and file or project.root())
              if not root then
                vim.notify("No Git repository for the current buffer", vim.log.levels.INFO)
                return
              end
              Snacks.picker.git_log_file({ cwd = root, confirm = "focus_preview" })
            end
          '';
        }
        {
          key = "<leader>gc";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Git commits";
          action = ''
            function()
              local project = require("michi_ide.project")
              local file = vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) or ""
              local root = project.git_root(file ~= "" and file or project.root())
              if not root then
                vim.notify("No Git repository for the current buffer", vim.log.levels.INFO)
                return
              end
              Snacks.picker.git_log({ cwd = root, confirm = "focus_preview" })
            end
          '';
        }
        {
          key = "<leader>gt";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Git status";
          action = ''
            function()
              local project = require("michi_ide.project")
              local file = vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) or ""
              local root = project.git_root(file ~= "" and file or project.root())
              if not root then
                vim.notify("No Git repository for the current buffer", vim.log.levels.INFO)
                return
              end
              Snacks.picker.git_status({ cwd = root, confirm = "focus_preview" })
            end
          '';
        }
        {
          key = "<leader><leader>";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Resume last search";
          action = "function() Snacks.picker.resume() end";
        }

        # Notifications & Messages
        {
          key = "<leader>un";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Dismiss notifications";
          action = "function() Snacks.notifier.hide() end";
        }
        {
          key = "<leader>snl";
          mode = [ "n" ];
          silent = true;
          desc = "Last editor message";
          action = "<cmd>messages 1<cr>";
        }
        {
          key = "<leader>snh";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Notification history";
          action = "function() Snacks.notifier.show_history() end";
        }
        {
          key = "<leader>sna";
          mode = [ "n" ];
          silent = true;
          desc = "Editor messages";
          action = "<cmd>messages<cr>";
        }
        {
          key = "<leader>snd";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Dismiss notifications";
          action = "function() Snacks.notifier.hide() end";
        }

        # Lazygit
        {
          key = "<leader>gg";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Lazygit";
          action = ''
            function()
              local project = require("michi_ide.project")
              local file = vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) or ""
              local root = project.git_root(file ~= "" and file or project.root())
              if not root then
                vim.notify("No Git repository for the current buffer", vim.log.levels.INFO)
                return
              end
              Snacks.lazygit({ cwd = root })
            end
          '';
        }
        {
          key = "<leader>gl";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Lazygit log";
          action = ''
            function()
              local project = require("michi_ide.project")
              local file = vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) or ""
              local root = project.git_root(file ~= "" and file or project.root())
              if not root then
                vim.notify("No Git repository for the current buffer", vim.log.levels.INFO)
                return
              end
              Snacks.lazygit.log({ cwd = root })
            end
          '';
        }
      ];
    };
  };
}
