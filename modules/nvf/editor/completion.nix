_: {
  michi.nvfModules.completion = { lib, ... }: let
    inherit (lib.generators) mkLuaInline;
    inherit (lib.modules) mkForce;
    inherit (lib.nvim.lua) toLuaObject;

    blinkOpts = {
      enabled = mkLuaInline ''
        function()
          return not vim.b.bigfile and vim.bo.buftype == "" and vim.bo.filetype ~= "oil"
        end
      '';
      keymap = {
        preset = "default";
        "<C-space>" = [
          "show"
          "show_documentation"
          "hide_documentation"
          (mkLuaInline ''
            function(cmp)
              if cmp.is_visible() and not cmp.get_selected_item() then
                return cmp.select_next({ auto_insert = false })
              end
            end
          '')
        ];
        "<C-e>" = [ "hide" "fallback" ];
        "<CR>" = [ (mkLuaInline ''require("michi_ide.blink").accept_with_undo("accept")'') "fallback" ];
        "<C-y>" = [ (mkLuaInline ''require("michi_ide.blink").accept_with_undo("select_and_accept")'') "fallback" ];
        "<Tab>" = [ "snippet_forward" "select_next" "fallback" ];
        "<S-Tab>" = [ "snippet_backward" "select_prev" "fallback" ];
        "<C-j>" = [ "select_next" "fallback" ];
        "<C-k>" = [ "select_prev" "fallback" ];
        "<C-b>" = [ "scroll_documentation_up" "fallback" ];
        "<C-f>" = [ "scroll_documentation_down" "fallback" ];
      };
      appearance = {
        use_nvim_cmp_as_default = false;
        nerd_font_variant = "mono";
        kind_icons = {
          Text = "󰉿";
          Method = "󰊕";
          Function = "󰊕";
          Constructor = "󰒓";
          Field = "󰜢";
          Variable = "󰆦";
          Property = "󰖷";
          Class = "󱡠";
          Interface = "󱡠";
          Struct = "󱡠";
          Module = "󰅩";
          Unit = "󰪚";
          Value = "󰦨";
          Enum = "󰦨";
          EnumMember = "󰦨";
          Keyword = "󰻾";
          Constant = "󰏿";
          Snippet = "󱄽";
          Color = "󰏘";
          File = "󰈔";
          Reference = "󰬲";
          Folder = "󰉋";
          Event = "󱐋";
          Operator = "󰪚";
          TypeParameter = "󰬛";
        };
      };
      sources = {
        default = [ "lsp" "path" "snippets" "buffer" ];
        providers = {
          lsp = {
            fallbacks = [ ];
            async = true;
            transform_items = mkLuaInline ''require("michi_ide.blink").preserve_call_arguments'';
          };
          path = {
            fallbacks = [ ];
            async = true;
          };
          snippets.opts.use_label_description = true;
          buffer = {
            min_keyword_length = 3;
            score_offset = -6;
          };
        };
      };
      completion = {
        trigger.show_on_backspace_in_keyword = true;
        accept.auto_brackets.enabled = true;
        menu = {
          border = "rounded";
          winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder,CursorLine:PmenuSel,Search:None";
          draw = {
            treesitter = [ "lsp" ];
            columns = mkLuaInline ''
              {
                { vim.env.NVIM_PLAIN_ICONS == "1" and "kind" or "kind_icon" },
                { "label", "label_description", gap = 1 },
              }
            '';
            components = {
              label.width = {
                fill = true;
                max = mkLuaInline ''
                  function()
                    return vim.o.columns <= 72 and math.floor(vim.o.columns / 2) or 60
                  end
                '';
              };
              label_description = {
                width.max = mkLuaInline ''
                  function()
                    return vim.o.columns <= 72 and math.floor(vim.o.columns / 5) or 30
                  end
                '';
                text = mkLuaInline ''
                  function(ctx)
                    if ctx.label_description ~= "" then return ctx.label_description end
                    if ctx.source_id == "buffer" then return "Buffer" end
                    return ctx.source_id == "snippets" and "Snippet" or ""
                  end
                '';
              };
            };
          };
        };
        documentation = {
          auto_show = true;
          auto_show_delay_ms = 200;
          draw = mkLuaInline ''
            function(opts)
              local window = opts.config.window
              local width = vim.o.columns <= 80 and math.max(window.min_width, math.floor(vim.o.columns / 2))
                or window.max_width
              opts.window.config.max_width = width
              opts.default_implementation({ max_width = width })
            end
          '';
          window = {
            border = "rounded";
            winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder";
            desired_min_width = 36;
            desired_min_height = 4;
          };
        };
        list.selection = {
          preselect = false;
          auto_insert = false;
        };
        ghost_text = {
          enabled = true;
          show_without_selection = true;
          show_without_menu = false;
        };
      };
      cmdline = {
        enabled = true;
        sources = mkLuaInline ''
          function()
            if vim.fn.getcmdtype() == ":" or vim.fn.getcmdwintype() == ":" then
              return { "cmdline" }
            end
            return {}
          end
        '';
        keymap = {
          preset = "cmdline";
          "<Left>" = false;
          "<Right>" = false;
        };
        completion = {
          list.selection = {
            preselect = false;
            auto_insert = false;
          };
          menu.auto_show = mkLuaInline ''
            function()
              return vim.fn.getcmdtype() == ":"
            end
          '';
        };
      };
      signature = {
        enabled = true;
        trigger.show_on_accept = true;
        window.border = "rounded";
      };
      fuzzy = {
        implementation = "prefer_rust";
        prebuilt_binaries.download = false;
      };
    };
  in {
    vim = {
      autocomplete.blink-cmp = {
        enable = true;
        friendly-snippets.enable = true;
      };

      augroups = [
        { name = "BlinkIdlePreload"; }
      ];
      autocmds = [
        {
          event = [ "LspAttach" "BufEnter" "UIEnter" ];
          group = "BlinkIdlePreload";
          desc = "Preload blink.cmp during SafeState once LSP completion attaches";
          callback = mkLuaInline ''
            (function()
              local pending = false
              local function can_preload()
                return package.loaded["vim.lsp"] and #vim.api.nvim_list_uis() > 0
                  and vim.bo.buftype == "" and not vim.b.bigfile
                  and #vim.lsp.get_clients({ bufnr = 0, method = "textDocument/completion" }) > 0
              end
              return function()
                if pending or package.loaded["blink.cmp"] or not can_preload() then return end
                pending = true
                vim.api.nvim_create_autocmd("SafeState", {
                  group = "BlinkIdlePreload",
                  once = true,
                  callback = function()
                    pending = false
                    if not package.loaded["blink.cmp"] and can_preload() then
                      require("lz.n").trigger_load("blink-cmp")
                    end
                  end,
                })
              end
            end)()
          '';
        }
      ];

      lazy.plugins.blink-cmp = {
        setupModule = mkForce null;
        event = mkForce [
          "InsertEnter"
          {
            event = "CmdlineEnter";
            pattern = ":";
          }
        ];
        after = mkForce ''
          pcall(vim.api.nvim_clear_autocmds, { group = "BlinkIdlePreload" })
          local helpers = require("michi_ide.blink")
          local opts = ${toLuaObject blinkOpts}
          opts.sources.providers.buffer.opts = opts.sources.providers.buffer.opts or {}
          opts.sources.providers.buffer.opts.get_bufnrs = helpers.buffer_sources()
          helpers.retain_input_during_setup()
          local cmp = require("blink.cmp")
          cmp.setup(opts)
          helpers.resume_completion_when_ready(cmp)
          helpers.guard_completion_location()
          helpers.configure_lsp_completion_offsets()
          helpers.configure_semantic_brackets()
        '';
      };
    };
  };
}
