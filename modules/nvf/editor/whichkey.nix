_: {
  michi.nvfModules.whichkey = { lib, ... }: let
    inherit (lib.generators) mkLuaInline;
    inherit (lib.modules) mkForce;
  in {
    vim = {
      binds.whichKey = {
        enable = true;
        # Prevent NVF language defaults from emitting empty `{}` entries into which-key.add().
        register = mkForce { };

        setupOpts = {
          preset = "modern";
          delay = 300;
          icons = {
            breadcrumb = "»";
            separator = "➜";
            group = "+";
            mappings = mkLuaInline ''vim.env.NVIM_PLAIN_ICONS ~= "1"'';
            rules = [ ];
          };
          win = {
            border = "rounded";
            padding = [ 1 2 ];
            title = true;
            title_pos = "center";
            zindex = 1000;
          };
          layout = {
            width.min = 20;
            spacing = 3;
          };
          keys = {
            scroll_down = "<c-d>";
            scroll_up = "<c-u>";
          };
          show_help = true;
          show_keys = true;
          triggers = mkLuaInline ''{ { "<auto>", mode = "nxsot" } }'';
          spec = mkLuaInline ''
            (function()
              local plain = vim.env.NVIM_PLAIN_ICONS == "1"
              return {
                { "<leader>f", group = "Find", icon = plain and "" or " " },
                { "<leader>b", group = "Buffer", icon = plain and "" or "󰓩 " },
                { "<leader>l", group = "LSP", icon = plain and "" or " " },
                { "<leader>c", group = "Code/Build", icon = plain and "" or "󰅩 " },
                { "<leader>r", group = "Rust", icon = plain and "" or "󱘗 " },
                { "<leader>G", group = "Go", icon = plain and "" or " " },
                { "<leader>h", group = "Harpoon", icon = plain and "" or "󰛢 " },
                { "<leader>p", group = "Project", icon = plain and "" or " ", mode = "n" },
                { "<leader>t", group = "Test/Terminal", icon = plain and "" or "󰙨 " },
                { "<leader>d", group = "Debug", icon = plain and "" or " " },
                { "<leader>u", group = "UI/Toggles", icon = plain and "" or "󱄄 " },
                { "<leader>g", group = "Git", icon = plain and "" or "󰊢 " },
                { "<leader>x", group = "Trouble/Diagnostics", icon = plain and "" or "󰅙 " },
                { "<leader>s", group = "Session/Messages", icon = plain and "" or "󰎟 " },
                { "<leader>sn", group = "Messages", icon = plain and "" or "󰎟 " },
                { "<leader>q", group = "Quit/Session", icon = plain and "" or "󰩈 " },
                { "<leader>e", icon = plain and "" or "󰙅 " },
                { "<leader>E", icon = plain and "" or "󰙅 " },
                { "<leader>a", icon = plain and "" or "󰛢 " },
                { "<leader>w", icon = plain and "" or "󰆓 " },
                { "<leader>L", icon = plain and "" or "󰒲 " },
                { "<leader>lp", desc = "Python interpreter", icon = plain and "" or " " },
                { "<leader>uu", desc = "Toggle Undotree", icon = plain and "" or "󰕌 " },
                { "[h", desc = "Harpoon prev", icon = "󰛢 " },
                { "]h", desc = "Harpoon next", icon = "󰛢 " },
                { "[b", desc = "Prev buffer", icon = "󰓩 " },
                { "]b", desc = "Next buffer", icon = "󰓩 " },
                { "[t", desc = "Prev TODO", icon = "󰍡 " },
                { "]t", desc = "Next TODO", icon = "󰍡 " },
                { "[T", desc = "Prev failed test", icon = "󰙨 " },
                { "]T", desc = "Next failed test", icon = "󰙨 " },
                { "[d", desc = "Prev diagnostic", icon = "󰅙 " },
                { "]d", desc = "Next diagnostic", icon = "󰅙 " },
                { "[e", desc = "Prev error", icon = " " },
                { "]e", desc = "Next error", icon = " " },
                { "[g", desc = "Prev git hunk", icon = "󰊢 " },
                { "]g", desc = "Next git hunk", icon = "󰊢 " },
                { "[q", desc = "Prev quickfix", icon = "󰁨 " },
                { "]q", desc = "Next quickfix", icon = "󰁨 " },
              }
            end)()
          '';
        };
      };

      keymaps = [
        {
          key = "<leader>?";
          mode = [ "n" ];
          lua = true;
          silent = true;
          desc = "Buffer-local keymaps (which-key)";
          action = "function() require('which-key').show({ global = false }) end";
        }
      ];
    };
  };
}
