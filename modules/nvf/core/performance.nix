_: {
  michi.nvfModules.performance = { config, pkgs, lib, ... }: let
    inherit (lib.modules) mkIf mkForce;

    luaBin = "${config.vim.package.lua}/bin/luajit";

    compileLuac = name: luaText:
      pkgs.runCommand "${name}.luac" {
        src = pkgs.writeText "${name}.lua" luaText;
        nativeBuildInputs = [ config.vim.package.lua ];
      } ''
        ${luaBin} -bg "$src" "$out"
      '';

    lazySections = [
      "lsp-capabilities"
      "lsp-setup"
      "lspconfig"
      "lsp_config"
      "diagnostics"
      "lsp-util"
      "lsp-servers"
      "lsp-node-and-bigfile-guards"
      "treesitter-filetype-mappings"
    ];

    rawParts = lib.splitString "\n-- SECTION: " ("\n" + config.vim.builtLuaConfigRC);
    prelude = builtins.head rawParts;
    sections = map (part: let
      lines = lib.splitString "\n" part;
    in {
      name = builtins.head lines;
      body = builtins.concatStringsSep "\n" (builtins.tail lines);
    }) (builtins.tail rawParts);

    partitioned = lib.partition (s: builtins.elem s.name lazySections) sections;
    renderSections = list: builtins.concatStringsSep "\n" (map (s: "-- SECTION: ${s.name}\n${s.body}") list);

    startupLua = prelude + "\n" + (renderSections partitioned.wrong);
    lazyLua = renderSections partitioned.right;

    startupLuac = compileLuac "nvf-startup" startupLua;
    lazyLuac = compileLuac "nvf-lazy-ide" lazyLua;

    lazyLoaderLuac = compileLuac "nvf-lazy-loader" ''
      do
        local loaded = false
        local grp = vim.api.nvim_create_augroup("MichiLazyIde", { clear = true })
        local function ensure_ide(ev)
          if loaded then
            return
          end
          if ev then
            if ev.event == "BufReadPre" and vim.fn.isdirectory(ev.match or "") == 1 then
              return
            end
            if ev.event == "FileType" then
              local ft = vim.bo[ev.buf].filetype
              local bt = vim.bo[ev.buf].buftype
              if ft == "" or ft:match("^snacks_") or ft == "oil" or (bt ~= "" and bt ~= "acwrite" and bt ~= "help" and ft ~= "checkhealth") then
                return
              end
            end
          end
          loaded = true
          pcall(vim.api.nvim_del_augroup_by_id, grp)
          ${lib.optionalString config.vim.lsp.lspconfig.enable ''vim.cmd.packadd("nvim-lspconfig")''}
          ${lib.optionalString config.vim.treesitter.enable ''vim.cmd.packadd("nvim-treesitter")''}
          dofile("${lazyLuac}")
          if ev and ev.event == "FileType" and vim.api.nvim_buf_is_valid(ev.buf) then
            vim.api.nvim_exec_autocmds("FileType", {
              group = "nvim.lsp.enable",
              buffer = ev.buf,
              modeline = false,
            })
          end
        end
        vim.api.nvim_create_autocmd({ "BufReadPre", "BufNewFile", "FileType" }, {
          group = grp,
          callback = ensure_ide,
        })
        vim.api.nvim_create_autocmd("User", {
          group = grp,
          pattern = { "LazyFile" },
          callback = function()
            ensure_ide()
          end,
        })
        vim.api.nvim_create_autocmd("CmdUndefined", {
          group = grp,
          pattern = { "Lsp*", "TS*" },
          callback = function()
            ensure_ide()
          end,
        })
      end
    '';
  in {
    config = mkIf config.vim.lazy.enable {
      # Move heavy eager LSP/TS plugins to /opt and drive their setup lazily on first code buffer.
      vim.optPlugins =
        (lib.optional config.vim.lsp.lspconfig.enable "nvim-lspconfig")
        ++ (lib.optional config.vim.treesitter.enable "nvim-treesitter");

      mnw = {
        plugins.startAttrs = {
          nvim-lspconfig = mkIf config.vim.lsp.lspconfig.enable (mkForce null);
          nvim-treesitter = mkIf config.vim.treesitter.enable (mkForce null);
        };
        initLua = mkForce "";
        luaFiles = mkForce ([ lazyLoaderLuac startupLuac ] ++ config.vim.extraLuaFiles);
      };
    };
  };
}
