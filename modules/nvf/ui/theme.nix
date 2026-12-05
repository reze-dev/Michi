_: {
  michi.nvfModules.theme = { pkgs, lib, ... }: let
    inherit (lib.nvim.dag) entryAfter;
    michiTheme = pkgs.vimUtils.buildVimPlugin {
      pname = "michi-theme";
      version = "1.0.0";
      src = ../plugins/michi-theme;
      postInstall = ''
        mkdir -p "$out/colors"
        for theme in ${pkgs.vimPlugins.base46}/lua/base46/themes/*.lua; do
          name="$(basename "$theme" .lua)"
          printf 'require("michi_theme").apply("%s")\n' "$name" > "$out/colors/base46-$name.lua"
        done
      '';
    };
  in {
    vim = {
      theme.enable = false;

      startPlugins = [ michiTheme ];

      lazy.plugins.base46 = {
        package = pkgs.vimPlugins.base46 // { dependencies = [ ]; };
        lazy = true;
      };

      pluginRC.theme-setup = entryAfter [ "snacks-nvim" ] ''
        require("michi_theme").setup({
          default_theme = "rosepine",
          transparency = true,
        })
      '';

      keymaps = [
        {
          key = "<leader>ut";
          mode = [ "n" ];
          silent = true;
          desc = "Choose Base46 theme";
          action = "<cmd>NvChadTheme<cr>";
        }
      ];
    };
  };
}
