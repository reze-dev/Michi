_: {
  michi.nvfModules.globals = {
    vim = {
      enableLuaLoader = true;

      globals = {
        mapleader = " ";
        maplocalleader = " ";
        editorconfig = true;
        trim_whitespace = true;

        # Disable unused builtin plugins early before runtime sourcing.
        loaded_gzip = 1;
        loaded_fzf = 1;
        loaded_matchit = 1;
        loaded_matchparen = 1;
        loaded_netrw = 1;
        loaded_netrwPlugin = 1;
        loaded_remote_plugins = 1;
        loaded_spellfile_plugin = 1;
        loaded_tarPlugin = 1;
        loaded_tutor_mode_plugin = 1;
        loaded_2html_plugin = 1;
        loaded_zip = 1;
        loaded_zipPlugin = 1;
        loaded_nvim_dir_plugin = 1;
        loaded_nvim_net_plugin = 1;
        loaded_nvim_zip_plugin = 1;

        # Disable unused builtin remote providers.
        loaded_python3_provider = 0;
        loaded_ruby_provider = 0;
        loaded_perl_provider = 0;
        loaded_node_provider = 0;

        # vim-tmux-navigator settings before plugin load.
        tmux_navigator_no_mappings = 1;
        tmux_navigator_save_on_switch = 2;
        tmux_navigator_disable_when_zoomed = 1;
      };
    };
  };
}
