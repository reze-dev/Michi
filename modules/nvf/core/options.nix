_: {
  michi.nvfModules.options = { lib, ... }: let
    inherit (lib.generators) mkLuaInline;
    inherit (lib.nvim.dag) entryAfter;
  in {
    vim = {
      clipboard.enable = false;

      options = {
        # Line numbers
        number = true;
        relativenumber = true;
        signcolumn = "yes";
        cursorline = true;

        # Tabs & indentation
        tabstop = 2;
        shiftwidth = 2;
        softtabstop = 2;
        expandtab = true;
        smartindent = false;
        autoindent = true;
        breakindent = true;
        shiftround = true;

        # Search
        ignorecase = true;
        smartcase = true;
        hlsearch = true;
        incsearch = true;

        # Appearance
        termguicolors = true;
        background = "dark";
        showmode = false;
        pumheight = 10;
        pumblend = 0;
        winblend = 0;
        winborder = "rounded";
        conceallevel = 0;
        cmdheight = 1;
        laststatus = 3;
        list = true;
        listchars = {
          tab = "» ";
          trail = "·";
          nbsp = "␣";
        };
        fillchars = {
          eob = " ";
          fold = " ";
          foldopen = "v";
          foldsep = " ";
          foldclose = ">";
        };
        shortmess = "ltToOCFsI";

        # Behavior
        mouse = "a";
        mousemoveevent = true;
        wrap = false;
        linebreak = true;
        scrolloff = 8;
        sidescrolloff = 8;
        splitright = true;
        splitbelow = true;
        swapfile = false;
        backup = false;
        writebackup = false;
        undofile = true;
        undodir = mkLuaInline "vim.fn.stdpath('data') .. '/undo'";
        updatetime = 200;
        autoread = true;
        timeoutlen = 300;
        completeopt = [ "menu" "menuone" "noselect" ];
        confirm = true;
        inccommand = "split";
        jumpoptions = "view";
        smoothscroll = true;
        grepprg = "rg --vimgrep";
        grepformat = "%f:%l:%c:%m";
        diffopt = "internal,filler,closeoff,indent-heuristic,inline:char,linematch:60";
        sessionoptions = "blank,buffers,curdir,folds,help,tabpages,winsize,terminal,globals";

        # Folding: starts manual; treesitter/LSP enable expr folding per buffer.
        foldmethod = "manual";
        foldlevelstart = 99;
      };

      augroups = [
        { name = "DeferredClipboard"; }
        { name = "UndoDirSetup"; }
      ];

      autocmds = [
        {
          event = [ "UIEnter" ];
          group = "DeferredClipboard";
          once = true;
          desc = "Defer clipboard provider discovery off startup critical path";
          callback = mkLuaInline ''
            function()
              vim.schedule(function()
                vim.opt.clipboard = "unnamedplus"
              end)
            end
          '';
        }
        {
          event = [ "BufReadPre" "BufWritePre" ];
          group = "UndoDirSetup";
          once = true;
          desc = "Ensure persistent undo directory exists";
          callback = mkLuaInline ''
            function()
              local undo_dir = vim.fn.stdpath("data") .. "/undo"
              if not vim.uv.fs_stat(undo_dir) then
                vim.fn.mkdir(undo_dir, "p")
              end
            end
          '';
        }
      ];

      # Preserve inherited Nix toolchain precedence and append optional user fallbacks once.
      pluginRC.path-fallbacks = entryAfter [ "basic" ] ''
        do
          local home = vim.env.HOME or vim.fn.expand("~")
          local raw_path = vim.env.PATH or ""
          local bounded = ":" .. raw_path .. ":"
          local extra_dirs = {}
          for _, dir in ipairs({
            home .. "/go/bin",
            home .. "/.cargo/bin",
            home .. "/.local/bin",
          }) do
            if not bounded:find(":" .. dir .. ":", 1, true) and vim.uv.fs_stat(dir) then
              extra_dirs[#extra_dirs + 1] = dir
            end
          end

          local rustup_home = vim.env.RUSTUP_HOME or (home .. "/.rustup")
          local need_rust_promote = not vim.env.RUSTUP_TOOLCHAIN
            and not vim.uv.fs_stat(rustup_home .. "/settings.toml")
            and not vim.uv.fs_stat(rustup_home .. "/toolchains")

          if #extra_dirs > 0 or need_rust_promote then
            local path = vim.split(raw_path, ":", { plain = true, trimempty = true })
            local changed = #extra_dirs > 0
            for i = 1, #extra_dirs do
              path[#path + 1] = extra_dirs[i]
            end

            -- If a host rustup shim (for example /run/current-system/sw/bin) has no active toolchain,
            -- promote NVF's bundled Nix Rust toolchain ahead of that shim while preserving user/devShell
            -- overrides that appear earlier in PATH.
            if need_rust_promote then
              local shim_idx
              for i = 1, #path do
                if not path[i]:match("^/nix/store/") then
                  local resolved = vim.uv.fs_realpath(path[i] .. "/rust-analyzer")
                    or vim.uv.fs_realpath(path[i] .. "/cargo")
                  if resolved and resolved:match("%-rustup%-[^/]+/bin/") then
                    shim_idx = i
                    break
                  end
                end
              end
              if shim_idx then
                local function is_bundled_rust_dir(dir)
                  if not dir:match("^/nix/store/[^/]+/bin/?$") then
                    return false
                  end
                  for _, prefix in ipairs({
                    "rust%-analyzer%-",
                    "rustc%-wrapper%-",
                    "rustc%-",
                    "cargo%-",
                    "rustfmt%-",
                    "clippy%-",
                  }) do
                    if dir:match("^/nix/store/[^-]+%-" .. prefix) then
                      return true
                    end
                  end
                  return false
                end

                local promoted, rest = {}, {}
                for i = 1, #path do
                  local dir = path[i]
                  if i > shim_idx and is_bundled_rust_dir(dir) then
                    promoted[#promoted + 1] = dir
                  else
                    rest[#rest + 1] = dir
                  end
                end
                if #promoted > 0 then
                  for i = #promoted, 1, -1 do
                    table.insert(rest, shim_idx, promoted[i])
                  end
                  path = rest
                  changed = true
                end
              end
            end

            if changed then
              vim.env.PATH = table.concat(path, ":")
            end
          end
        end
      '';
    };
  };
}
