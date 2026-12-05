_: {
  michi.nvfModules.comments = { lib, ... }: let
    inherit (lib.generators) mkLuaInline;
    inherit (lib.modules) mkForce;
  in {
    vim = {
      notes.todo-comments = {
        enable = true;
        mappings = {
          quickFix = null;
          telescope = null;
          trouble = null;
        };
        setupOpts = {
          signs = true;
          sign_priority = 8;
          keywords = {
            FIX = {
              icon = mkLuaInline ''vim.env.NVIM_PLAIN_ICONS == "1" and "F " or "\u{F188}"'';
              color = "error";
              alt = [ "FIXME" "BUG" "FIXIT" "ISSUE" ];
            };
            TODO = {
              icon = mkLuaInline ''vim.env.NVIM_PLAIN_ICONS == "1" and "T " or "\u{F00C}"'';
              color = "info";
            };
            HACK = {
              icon = mkLuaInline ''vim.env.NVIM_PLAIN_ICONS == "1" and "H " or "\u{F490}"'';
              color = "warning";
            };
            WARN = {
              icon = mkLuaInline ''vim.env.NVIM_PLAIN_ICONS == "1" and "W " or "\u{F071}"'';
              color = "warning";
              alt = [ "WARNING" "XXX" ];
            };
            PERF = {
              icon = mkLuaInline ''vim.env.NVIM_PLAIN_ICONS == "1" and "P " or "\u{F43A} "'';
              alt = [ "OPTIM" "PERFORMANCE" "OPTIMIZE" ];
            };
            NOTE = {
              icon = mkLuaInline ''vim.env.NVIM_PLAIN_ICONS == "1" and "N " or "\u{F0368}"'';
              color = "hint";
              alt = [ "INFO" ];
            };
            TEST = {
              icon = mkLuaInline ''vim.env.NVIM_PLAIN_ICONS == "1" and "t " or "\u{F0668} "'';
              color = "test";
              alt = [ "TESTING" "PASSED" "FAILED" ];
            };
          };
          merge_keywords = true;
          highlight = {
            multiline = true;
            multiline_pattern = "^.";
            multiline_context = 10;
            before = "";
            keyword = "wide";
            after = "fg";
            pattern = ''.*<(KEYWORDS)\s*:'';
            comments_only = true;
            max_line_len = 400;
            exclude = [ "oil" "dap-view" "dap-repl" ];
          };
          search = {
            pattern = ''\b(KEYWORDS):'';
          };
        };
      };

      lazy.plugins.todo-comments-nvim = {
        event = mkForce [ "BufReadPre" "BufNewFile" ];
        cmd = mkForce [ "TodoTrouble" "TodoQuickFix" "TodoLocList" ];
        keys = [
          {
            key = "]t";
            mode = "n";
            action = "function() require('todo-comments').jump_next() end";
            lua = true;
            desc = "Next TODO";
          }
          {
            key = "[t";
            mode = "n";
            action = "function() require('todo-comments').jump_prev() end";
            lua = true;
            desc = "Previous TODO";
          }
          {
            key = "<leader>ft";
            mode = "n";
            action = "<cmd>TodoTrouble<cr>";
            desc = "Find TODOs (Trouble)";
          }
          {
            key = "<leader>fT";
            mode = "n";
            action = "<cmd>TodoQuickFix keywords=TODO,FIX,FIXME<cr>";
            desc = "Find TODO/FIX/FIXME (quickfix)";
          }
        ];
      };
    };
  };
}
