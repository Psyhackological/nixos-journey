{
  config,
  lib,
  pkgs,
  ...
}:

let
  debugScript = name: python: {
    inherit name;
    request = "launch";
    completion = [
      {
        name = "script";
        completion = "filename";
      }
    ];
    args = {
      inherit python;
      program = "{0}";
      console = "internalConsole";
    };
  };
in
{
  programs = {
    uv = {
      enable = true;
      # Use the interpreter installed by Nix or supplied by a project shell.
      settings.python-preference = "only-system";
    };

    ty.enable = true;

    # Share defaults between Helix and the CLI. Project Ruff settings take precedence.
    ruff = {
      enable = true;
      settings = {
        line-length = 100;
        lint = {
          select = [
            "E"
            "W"
            "F"
            "B"
            "I"
            "RUF"
            "D"
            "UP"
            "ANN"
            "ASYNC"
            "S"
            "YTT"
            "A"
            "RET"
            "TC"
            "ARG"
            "PTH"
            "ERA"
            "LOG"
            "N"
            "C4"
            "T10"
            "SIM"
            "TRY"
            "C90"
            "PGH"
          ];
          ignore = [
            "E501"
            "E731"
            "D100"
            "D104"
            "D203" # Conflicts with D211.
            "D205"
            "D213" # Conflicts with D212.
          ];
          # Match even when Helix starts Ruff inside the test directory.
          per-file-ignores."/**/src/tests/**" = [
            "S101"
            "D103"
          ];
        };
        format = {
          quote-style = "double";
          indent-style = "space";
          docstring-code-format = true;
        };
      };
    };

    helix.languages = {
      language-server = {
        ty.command = lib.getExe config.programs.ty.package;
        ruff.command = lib.getExe config.programs.ruff.package;
      };
      language = [
        {
          name = "python";
          language-servers = [
            "ty"
            "ruff"
          ];
          roots = [
            "pyproject.toml"
            "uv.lock"
            "setup.py"
            "poetry.lock"
            "pyrightconfig.json"
            ".venv"
            ".git"
          ];
          auto-format = true;
          formatter = {
            command = lib.getExe (
              pkgs.writeShellApplication {
                name = "helix-python-format";
                runtimeInputs = [ config.programs.ruff.package ];
                text = ''
                  # Helix runs formatters in the file's directory.
                  file="$PWD/''${1##*/}"
                  ruff check --fix-only --no-unsafe-fixes --stdin-filename "$file" - |
                    ruff format --stdin-filename "$file" -
                '';
              }
            );
            args = [ "%{buffer_name}" ];
          };
          debugger = {
            name = "debugpy";
            transport = "stdio";
            # Keep debugpy from taking control of Helix's terminal.
            command = lib.getExe' pkgs.util-linux "setsid";
            args = [ "${pkgs.python3Packages.debugpy}/bin/debugpy-adapter" ];
            templates = [
              (debugScript "script" "${pkgs.python3}/bin/python3")
              (debugScript "venv" ".venv/bin/python")
            ];
          };
        }
      ];
    };
  };
}
