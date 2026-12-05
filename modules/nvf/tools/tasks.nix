_: {
  michi.nvfModules.tasks = { pkgs, lib, ... }: let
    inherit (lib.nvim.dag) entryAfter;
    michiIde = pkgs.vimUtils.buildVimPlugin {
      pname = "michi-ide";
      version = "1.0.0";
      src = ../plugins/michi-ide;
    };
  in {
    vim = {
      lazy.plugins.michi-ide = {
        package = michiIde;
        lazy = true;
      };

      pluginRC.ide-commands = entryAfter [ "basic" ] ''
        vim.api.nvim_create_user_command("Build", function(ev)
          require("michi_ide.build").run(ev.fargs)
        end, {
          desc = "Build current project or run a language-specific build task",
          nargs = "*",
          complete = function(...) return require("michi_ide.build").complete(...) end,
        })
        vim.api.nvim_create_user_command("BuildStop", function()
          require("michi_ide.build").stop()
        end, { desc = "Stop the current project's build" })
        vim.api.nvim_create_user_command("Task", function(ev)
          require("michi_ide.build").task(ev.args)
        end, {
          nargs = 1,
          desc = "Run a named project task",
          complete = function(arg_lead) return require("michi_ide.build").complete_tasks(arg_lead) end,
        })
        vim.api.nvim_create_user_command("Tasks", function()
          require("michi_ide.build").pick_task()
        end, { desc = "Select and run a project task from .nvim-tasks.json" })
        vim.api.nvim_create_user_command("Run", function(ev)
          require("michi_ide.run").run(ev.fargs)
        end, {
          desc = "Run the current program (or -m module for Python)",
          nargs = "*",
          complete = function(...) return require("michi_ide.run").complete(...) end,
        })
        vim.api.nvim_create_user_command("PythonRepl", function()
          require("michi_ide.python").repl()
        end, { desc = "Toggle the project Python REPL" })
      '';
    };
  };
}
