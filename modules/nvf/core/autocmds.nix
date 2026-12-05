_: {
  michi.nvfModules.autocmds = { lib, ... }: let
    inherit (lib.generators) mkLuaInline;
    inherit (lib.nvim.dag) entryAfter;
  in {
    vim = {
      filetype = {
        extension = {
          mdx = lib.mkForce "markdown.mdx";
          service = "systemd";
          socket = "systemd";
          timer = "systemd";
          target = "systemd";
          mount = "systemd";
          automount = "systemd";
          swap = "systemd";
          path = "systemd";
          slice = "systemd";
          scope = "systemd";
          container = "systemd";
          network = "systemd";
          netdev = "systemd";
          link = "systemd";
          tf = "terraform";
          tfvars = "terraform-vars";
        };
        filename = {
          Containerfile = "dockerfile";
          Jenkinsfile = "groovy";
          "compose.yaml" = "yaml.docker-compose";
          "compose.yml" = "yaml.docker-compose";
          "docker-compose.yaml" = "yaml.docker-compose";
          "docker-compose.yml" = "yaml.docker-compose";
          "docker-bake.hcl" = "hcl";
          ".gitconfig" = "gitconfig";
        };
        pattern = lib.mkForce {
          ".*/Containerfile[^/]*" = "dockerfile";
          ".*/Dockerfile[^/]*" = "dockerfile";
          ".*/Jenkinsfile%.[^/]+" = "groovy";
          ".*/git/config" = "gitconfig";
          ".*/systemd/.*%.conf" = "systemd";
          ".*/[^/]+%.d/[^/]+%.conf" = mkLuaInline ''
            function(path)
              local unit = vim.fs.basename(vim.fs.dirname(path)):match("^(.*)%.d$")
              if unit and vim.filetype.match({ filename = "/" .. unit }) == "systemd" then
                return "systemd"
              end
            end
          '';
          ".*/docker%-compose[._%-][^/]*%.ya?ml" = [
            "yaml.docker-compose"
            { priority = 20; }
          ];
          ".*/compose[._%-][^/]*%.ya?ml" = [
            "yaml.docker-compose"
            { priority = 20; }
          ];
          ".*/[^/]+%.ya?ml" = [
            (mkLuaInline ''
              function(path, buf)
                if path:match("/%.github/workflows/") or vim.fs.basename(path) == ".gitlab-ci.yml" then
                  return "yaml"
                end
                local directory = vim.fs.dirname(path)
                local chart = vim.fs.root(directory, "Chart.yaml")
                if chart then
                  if vim.startswith(vim.fs.relpath(chart, path) or "", "templates/") then
                    return "helm"
                  end
                  if vim.fs.basename(path):match("^values.*%.ya?ml$") then
                    return "yaml.helm-values"
                  end
                end
                if path:match("/k8s/") or path:match("/kubernetes/") or path:match("%.k8s%.ya?ml$")
                  or path:match("/openshift/") or path:match("%.openshift%.ya?ml$") then
                  return "yaml"
                end
                local ansible_root = vim.fs.root(directory, {
                  "ansible.cfg",
                  ".ansible-lint",
                  "roles",
                  "group_vars",
                  "host_vars",
                })
                if ansible_root then
                  if buf and vim.api.nvim_buf_is_valid(buf) then
                    local api_version, kind
                    for _, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, 80, false)) do
                      api_version = api_version or line:match("^apiVersion:%s*[^%s#]")
                      kind = kind or line:match("^kind:%s*[^%s#]")
                      if api_version and kind then
                        return "yaml"
                      end
                    end
                  end
                  return "yaml.ansible"
                end
                return "yaml"
              end
            '')
            { priority = 10; }
          ];
          ".*/templates/.*%.tpl" = mkLuaInline ''
            function(path)
              local chart = vim.fs.root(vim.fs.dirname(path), "Chart.yaml")
              local relative = chart and vim.fs.relpath(chart, path)
              if relative and vim.startswith(relative, "templates/") then
                return "helm"
              end
            end
          '';
          ".*/templates/NOTES%.txt" = mkLuaInline ''
            function(path)
              local chart = vim.fs.root(vim.fs.dirname(path), "Chart.yaml")
              local relative = chart and vim.fs.relpath(chart, path)
              if relative and vim.startswith(relative, "templates/") then
                return "helm"
              end
            end
          '';
        };
      };

      augroups = [
        { name = "YankHighlight"; }
        { name = "ResizeSplits"; }
        { name = "LastPosition"; }
        { name = "CloseWithQ"; }
        { name = "AutoCreateDir"; }
        { name = "TrimWhitespace"; }
        { name = "WrapSpell"; }
        { name = "NoAutoComment"; }
        { name = "InteractiveTerminal"; }
        { name = "BigFile"; }
        { name = "BigFileSyntax"; }
        { name = "JsonConceal"; }
      ];

      autocmds = [
        {
          event = [ "TextYankPost" ];
          group = "YankHighlight";
          desc = "Highlight selection on yank";
          callback = mkLuaInline ''
            function()
              (vim.hl.hl_op or vim.hl.on_yank)({ higroup = "IncSearch", timeout = 200 })
            end
          '';
        }
        {
          event = [ "VimResized" ];
          group = "ResizeSplits";
          desc = "Equalize splits when terminal resizes";
          callback = mkLuaInline ''
            function()
              local current_tab = vim.fn.tabpagenr()
              vim.cmd("tabdo wincmd =")
              vim.cmd("tabnext " .. current_tab)
            end
          '';
        }
        {
          event = [ "BufReadPost" ];
          group = "LastPosition";
          desc = "Restore cursor to last known position";
          callback = mkLuaInline ''
            function(event)
              local exclude = { "gitcommit", "gitrebase", "hgcommit" }
              local buf = event.buf
              if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" then
                return
              end
              if vim.tbl_contains(exclude, vim.bo[buf].filetype) or vim.b[buf].last_loc then
                return
              end
              vim.b[buf].last_loc = true
              local mark = vim.api.nvim_buf_get_mark(buf, '"')
              local lcount = vim.api.nvim_buf_line_count(buf)
              if mark[1] > 0 and mark[1] <= lcount then
                pcall(vim.api.nvim_win_set_cursor, 0, mark)
                pcall(vim.cmd, "normal! zv")
              end
            end
          '';
        }
        {
          event = [ "FileType" ];
          group = "CloseWithQ";
          pattern = [
            "PlenaryTestPopup"
            "checkhealth"
            "dap-repl"
            "dap-view"
            "dap-view-term"
            "dbout"
            "gitsigns.blame"
            "grug-far"
            "help"
            "lspinfo"
            "man"
            "nvim-undotree"
            "neotest-attach"
            "neotest-output"
            "neotest-output-panel"
            "neotest-summary"
            "qf"
            "snacks_notif_history"
            "snacks_win"
            "spectre_panel"
            "startuptime"
          ];
          desc = "Close utility buffers with q";
          callback = mkLuaInline ''
            function(event)
              vim.bo[event.buf].buflisted = false
              vim.keymap.set("n", "q", function()
                pcall(vim.cmd, "close")
              end, { buffer = event.buf, silent = true, nowait = true, desc = "Close window" })
            end
          '';
        }
        {
          event = [ "BufWritePre" ];
          group = "AutoCreateDir";
          desc = "Auto-create parent directories on save";
          callback = mkLuaInline ''
            function(event)
              if event.match:match("^%w%w+:[\\/][\\/]") then
                return
              end
              local file = vim.uv.fs_realpath(event.match) or event.match
              local dir = vim.fn.fnamemodify(file, ":p:h")
              if not vim.uv.fs_stat(dir) then
                vim.fn.mkdir(dir, "p")
              end
            end
          '';
        }
        {
          event = [ "BufWritePre" ];
          group = "TrimWhitespace";
          pattern = [ "*" ];
          desc = "Trim trailing whitespace on save when autoformat is active";
          callback = mkLuaInline ''
            function(event)
              local buf = vim.bo[event.buf]
              if not vim.g.trim_whitespace or buf.binary or not buf.modifiable then
                return
              end
              local ft = buf.filetype
              if ft == "markdown" or ft == "markdown.mdx" or ft == "gitcommit" or ft == "diff" or ft == "patch" then
                return
              end
              local editorconfig = vim.b[event.buf].editorconfig
              if type(editorconfig) == "table" and editorconfig.trim_trailing_whitespace ~= nil then
                return
              end
              if buf.buftype ~= "" or vim.b[event.buf].bigfile or vim.b[event.buf].disable_autoformat or vim.g.disable_autoformat then
                return
              end
              local file = vim.api.nvim_buf_get_name(event.buf)
              if file ~= "" and vim.fs.root(file, ".nvim-format-off") then
                return
              end
              vim.api.nvim_buf_call(event.buf, function()
                local view = vim.fn.winsaveview()
                vim.cmd([[silent keepjumps keeppatterns %s/\s\+$//e]])
                vim.fn.winrestview(view)
              end)
            end
          '';
        }
        {
          event = [ "FileType" ];
          group = "WrapSpell";
          pattern = [ "text" "plaintex" "typst" "gitcommit" "markdown" ];
          desc = "Enable wrap and spell in prose filetypes";
          callback = mkLuaInline ''
            function(event)
              if vim.b[event.buf].bigfile then
                return
              end
              vim.opt_local.wrap = true
              vim.opt_local.spell = true
            end
          '';
        }
        {
          event = [ "FileType" ];
          group = "NoAutoComment";
          pattern = [ "*" ];
          desc = "Do not auto-continue comments on o/O/Enter";
          callback = mkLuaInline ''
            function()
              vim.opt_local.formatoptions:remove({ "c", "r", "o" })
            end
          '';
        }
        {
          event = [ "TermOpen" ];
          group = "InteractiveTerminal";
          desc = "Enter insert mode automatically in job terminals";
          callback = mkLuaInline ''
            function(event)
              if vim.fn.win_gettype() == "autocmd" or vim.b[event.buf].snacks_terminal then
                return
              end
              local channel = vim.api.nvim_get_chan_info(vim.bo[event.buf].channel)
              if channel.stream == "job" and channel.mode == "terminal" then
                vim.cmd.startinsert()
              end
            end
          '';
        }
        {
          event = [ "BufReadPre" ];
          group = "BigFile";
          desc = "Disable heavy features for files larger than 1 MiB";
          callback = mkLuaInline ''
            function(event)
              local state, options = vim.b[event.buf], vim.bo[event.buf]
              local stat = vim.uv.fs_stat(event.match)
              if stat and stat.size > 1024 * 1024 then
                state.bigfile_restore = state.bigfile_restore or {
                  undofile = options.undofile,
                  swapfile = options.swapfile,
                  ibl_disable = state.ibl_disable,
                }
                state.bigfile = true
                state.ibl_disable = true
                options.swapfile = false
                options.undofile = false
                vim.opt_local.foldmethod = "manual"
                vim.opt_local.foldexpr = "0"
                vim.opt_local.spell = false
              elseif state.bigfile_restore then
                local restore = state.bigfile_restore
                state.bigfile, state.bigfile_restore = nil, nil
                state.ibl_disable = restore.ibl_disable
                options.swapfile, options.undofile = restore.swapfile, restore.undofile
                if options.syntax == "OFF" then
                  options.syntax = options.filetype
                end
              end
            end
          '';
        }
        {
          event = [ "BufReadPost" "BufWinEnter" ];
          group = "BigFileSyntax";
          desc = "Disable syntax and spell on bigfile buffers";
          callback = mkLuaInline ''
            function(event)
              if vim.b[event.buf].bigfile then
                vim.bo[event.buf].syntax = "OFF"
                if event.event == "BufWinEnter" then
                  vim.opt_local.spell = false
                end
              end
            end
          '';
        }
        {
          event = [ "FileType" ];
          group = "JsonConceal";
          pattern = [ "json" "jsonc" "json5" ];
          desc = "Disable conceal in JSON buffers";
          callback = mkLuaInline ''
            function()
              vim.opt_local.conceallevel = 0
            end
          '';
        }
      ];

      pluginRC.trim-toggle = entryAfter [ "basic" ] ''
        vim.api.nvim_create_user_command("TrimToggle", function()
          vim.g.trim_whitespace = not vim.g.trim_whitespace
          vim.notify("Trim whitespace on save " .. (vim.g.trim_whitespace and "enabled" or "disabled"), vim.log.levels.INFO)
        end, { desc = "Toggle trailing-whitespace trimming on save" })
      '';
    };
  };
}
