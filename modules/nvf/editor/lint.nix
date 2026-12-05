_: {
  michi.nvfModules.lint = { lib, ... }: let
    inherit (lib.generators) mkLuaInline;
    inherit (lib.nvim.lua) toLuaObject;

    lintersByFt = {
      # c/cpp intentionally omitted: clangd --clang-tidy owns C/C++ analysis.
      sh = [ "shellcheck" ];
      bash = [ "shellcheck" ];
      fish = [ "fish" ];
      python = [ "ruff" ];
      go = [ "golangcilint" ];
      yaml = [ "yamllint" ];
      "yaml.docker-compose" = [ "yamllint" ];
      dockerfile = [ "hadolint" ];
      terraform = [ "tflint" ];
      "terraform-vars" = [ "tflint" ];
      sql = [ "sqlfluff" ];
    };
  in {
    vim = {
      diagnostics.nvim-lint.enable = false;

      lazy.plugins.nvim-lint = {
        package = "nvim-lint";
        event = [ "BufReadPre" "BufNewFile" "BufWritePost" "InsertLeave" ];
        cmd = [ "Lint" ];
        keys = [
          {
            key = "<leader>cl";
            mode = "n";
            action = "<cmd>Lint<cr>";
            desc = "Lint current buffer";
          }
        ];
        after = ''
          local lint = require("lint")
          lint.linters_by_ft = ${toLuaObject lintersByFt}
          local executables = { fish = "fish", golangcilint = "golangci-lint", hadolint = "hadolint" }

          if lint.linters.ruff then
            lint.linters.ruff.cmd = function()
              local file = vim.api.nvim_buf_get_name(0)
              local python = require("michi_ide.python")
              return python.tool(python.root(file ~= "" and file or vim.fn.getcwd()), "ruff")
            end
          end

          local shellcheck = lint.linters.shellcheck
          if shellcheck then
            shellcheck.args = {
              "--format", "json1",
              function()
                local file = vim.api.nvim_buf_get_name(0)
                if not vim.bo.modified and vim.fn.filereadable(file) == 1 then
                  return file
                end
                return "-"
              end,
            }
          end

          local fish = lint.linters.fish
          if fish then
            fish.cmd = "sh"
            fish.args = {
              "-c", 'cat | "$1" --no-config --no-execute /dev/stdin', "fish-lint",
              function() return vim.fn.exepath("fish") end,
            }
            fish.stdin = true
            fish.parser = require("lint.parser").from_errorformat(
              "%E/dev/stdin (line %l): %m,%Z%p^%.%#,%-C%.%#",
              { source = "fish" }
            )
          end

          local sqlfluff = lint.linters.sqlfluff
          if sqlfluff then
            local parse_sqlfluff = sqlfluff.parser
            sqlfluff.cmd = function()
              return require("michi_ide.sql").command(vim.api.nvim_buf_get_name(0))
            end
            sqlfluff.stream = "both"
            sqlfluff.parser = function(output, buf)
              local json = output:match("^%s*(%[[^\r\n]*%])")
              if json then
                return parse_sqlfluff(json, buf)
              end
              local message = output:match("User Error:%s*([^\r\n]+)")
              if not message and output:find("KeyError: 'Unknown dialect'", 1, true) then
                message = "Unknown SQLFluff dialect. Check the project settings in .sqlfluff or pyproject.toml."
              end
              if not message then
                return parse_sqlfluff(output, buf)
              end
              return { {
                lnum = 0,
                col = 0,
                severity = vim.diagnostic.severity.ERROR,
                source = "sqlfluff",
                code = "config",
                message = message,
              } }
            end
          end

          local lint_augroup = vim.api.nvim_create_augroup("NvimLint", { clear = true })
          local save_only = { tflint = true }
          local manual_only = { golangcilint = true }

          local function configure_linter(linter)
            local file = vim.fs.normalize(vim.api.nvim_buf_get_name(0))
            if linter.name == "yamllint" then
              local config = file ~= "" and vim.fs.find({ ".yamllint", ".yamllint.yaml", ".yamllint.yml" }, {
                path = vim.fs.dirname(file),
                upward = true,
                type = "file",
              })[1]
              if config then
                table.insert(linter.args, 1, "--config-file=" .. config)
              end
            elseif linter.name == "golangcilint" and file ~= "" then
              linter.cwd = vim.fs.dirname(file)
              if linter.args and type(linter.args[#linter.args]) == "function" then
                linter.args[#linter.args] = vim.fs.root(file, "go.mod") and "." or file
              end
              local flag = require("michi_ide.go").build_flag(linter.cwd)
              if flag and linter.args then
                table.insert(linter.args, 2, "--build-tags=" .. flag:sub(#"-tags=" + 1))
              end
            elseif linter.name == "sqlfluff" then
              local sql = require("michi_ide.sql")
              linter.cwd = sql.root(file)
              linter.args = vim.list_extend({ "lint", "--format=json" }, sql.stdin_args(file))
            elseif linter.name == "tflint" and file ~= "" then
              local cwd = vim.fn.getcwd()
              local directory = vim.fs.dirname(file)
              linter.args = { "--format=json", "--chdir=" .. directory }
              local config_root = vim.fs.root(directory, ".tflint.hcl")
              if config_root then
                table.insert(linter.args, "--config=" .. vim.fs.joinpath(config_root, ".tflint.hcl"))
              end
              linter.parser = function(output)
                local ok, report = pcall(vim.json.decode, output)
                local diagnostics = {}
                if not ok or type(report) ~= "table" or not vim.islist(report.issues) then
                  return diagnostics
                end
                local severity = vim.diagnostic.severity
                local severities = { error = severity.ERROR, warning = severity.WARN, notice = severity.INFO }
                for _, issue in ipairs(report.issues) do
                  local range = issue.range
                  local path = range.filename
                  if vim.fn.isabsolutepath(path) == 0 then
                    path = vim.fs.joinpath(cwd, path)
                  end
                  if vim.fs.normalize(path) == file then
                    diagnostics[#diagnostics + 1] = {
                      lnum = range.start.line - 1,
                      col = range.start.column - 1,
                      end_lnum = range["end"].line - 1,
                      end_col = range["end"].column - 1,
                      severity = severities[issue.rule.severity],
                      source = "tflint",
                      code = issue.rule.name,
                      message = issue.message,
                    }
                  end
                end
                return diagnostics
              end
            end
            return linter
          end

          local function run_lint(event)
            local bufnr = vim.api.nvim_get_current_buf()
            if vim.bo[bufnr].buftype ~= "" or (event and vim.b[bufnr].bigfile) then
              return
            end
            local ft = vim.bo[bufnr].filetype
            if not ft or ft == "" then
              return
            end
            local linters = lint.linters_by_ft[ft] or {}
            if type(linters) ~= "table" or #linters == 0 then
              return
            end

            local valid_linters = {}
            for _, name in ipairs(linters) do
              local executable = executables[name]
              local enabled = not event
                or (not manual_only[name] and (event == "BufWritePost" or not save_only[name]))
              if name == "tflint" and vim.fn.filereadable(vim.api.nvim_buf_get_name(bufnr)) == 0 then
                enabled = false
              end
              local linter = enabled and (not executable or vim.fn.executable(executable) == 1) and lint.linters[name]
              if linter then
                local cmd = type(linter) == "table" and linter.cmd or name
                if type(cmd) == "function" then
                  cmd = cmd()
                end
                if type(cmd) == "table" then
                  cmd = cmd[1]
                end
                if type(cmd) == "string" and vim.fn.executable(cmd) == 1 then
                  table.insert(valid_linters, name)
                end
              end
            end

            if #valid_linters > 0 then
              lint.try_lint(valid_linters, { wrap_linter = configure_linter })
            elseif not event then
              vim.notify("No available linter for " .. ft, vim.log.levels.WARN)
            end
          end

          vim.api.nvim_create_autocmd({ "BufWritePost", "BufReadPost", "InsertLeave" }, {
            group = lint_augroup,
            callback = function(ev)
              vim.api.nvim_buf_call(ev.buf, function() run_lint(ev.event) end)
            end,
          })

          vim.api.nvim_create_user_command("Lint", function()
            run_lint()
          end, { desc = "Trigger linting for current buffer" })
        '';
      };
    };
  };
}
