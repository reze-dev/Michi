_: {
  michi.nvfModules.tabline = { lib, ... }: let
    inherit (lib.generators) mkLuaInline;
  in {
    vim = {
      tabline.nvimBufferline.enable = false;

      lazy.plugins.bufferline-nvim = {
        package = "bufferline-nvim";
        event = [ "DeferredUIEnter" ];
        setupModule = "bufferline";
        before = ''
          pcall(require("lz.n").trigger_load, "nvim-web-devicons")
        '';
        keys = [
          {
            key = "<leader>bp";
            mode = "n";
            action = "<cmd>BufferLineTogglePin<cr>";
            desc = "Pin buffer";
          }
          {
            key = "<leader>bx";
            mode = "n";
            action = "<cmd>BufferLineCloseOthers<cr>";
            desc = "Close other buffers";
          }
          {
            key = "<leader>br";
            mode = "n";
            action = "<cmd>BufferLineCloseRight<cr>";
            desc = "Close buffers to the right";
          }
          {
            key = "<leader>bl";
            mode = "n";
            action = "<cmd>BufferLineCloseLeft<cr>";
            desc = "Close buffers to the left";
          }
          {
            key = "[b";
            mode = "n";
            action = "<cmd>BufferLineCyclePrev<cr>";
            desc = "Previous buffer";
          }
          {
            key = "]b";
            mode = "n";
            action = "<cmd>BufferLineCycleNext<cr>";
            desc = "Next buffer";
          }
        ];
        setupOpts = {
          options = {
            mode = "buffers";
            themable = true;
            numbers = "none";
            close_command = "bdelete %d";
            right_mouse_command = "bdelete %d";
            left_mouse_command = "buffer %d";
            middle_mouse_command = null;
            indicator = {
              icon = "▎";
              style = "icon";
            };
            buffer_close_icon = mkLuaInline ''vim.env.NVIM_PLAIN_ICONS == "1" and "x" or "󰅖"'';
            modified_icon = "●";
            close_icon = "";
            left_trunc_marker = "";
            right_trunc_marker = "";
            max_name_length = 30;
            max_prefix_length = 30;
            truncate_names = true;
            tab_size = 21;
            diagnostics = "nvim_lsp";
            diagnostics_update_in_insert = false;
            diagnostics_indicator = mkLuaInline ''
              function(count, level)
                local plain = vim.env.NVIM_PLAIN_ICONS == "1"
                local icons = plain
                  and { error = "E", warning = "W", info = "I", hint = "H" }
                  or { error = "\u{F057}", warning = "\u{F071}", info = "\u{F06A}", hint = "\u{F0335}" }
                return (icons[level] or icons.info) .. count
              end
            '';
            offsets = [
              {
                filetype = "oil";
                text = "  File Explorer";
                highlight = "Directory";
                text_align = "left";
                separator = true;
              }
            ];
            color_icons = true;
            show_buffer_icons = mkLuaInline ''vim.env.NVIM_PLAIN_ICONS ~= "1"'';
            show_buffer_close_icons = true;
            show_close_icon = false;
            show_tab_indicators = true;
            show_duplicate_prefix = true;
            persist_buffer_sort = true;
            separator_style = "thin";
            enforce_regular_tabs = false;
            always_show_bufferline = false;
            hover = {
              enabled = true;
              delay = 200;
              reveal = [ "close" ];
            };
          };
        };
      };
    };
  };
}
