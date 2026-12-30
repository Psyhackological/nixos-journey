{ lib, pkgs, ... }:

{
  programs.helix = {
    enable = true;
    defaultEditor = true;
    extraPackages = with pkgs; [
      ansible-language-server
      bash-language-server
      lldb
      nixd
      vscode-langservers-extracted
      yaml-language-server
    ];

    settings = {
      theme = "curzon";
      editor = {
        line-number = "relative";
        mouse = false;
        file-picker.hidden = false;
        indent-guides.render = true;
        lsp.display-inlay-hints = true;
        inline-diagnostics.cursor-line = "warning";
        cursor-shape = {
          insert = "bar";
          normal = "block";
          select = "underline";
        };
      };
      keys.normal = {
        C-o = ":open ~/.config/helix/config.toml";
        "0" = "goto_line_start";
      };
    };

    languages = {
      language-server = {
        tinymist.config.formatterMode = "typstyle";
        yaml-language-server.config.yaml = {
          format.enable = true;
          schemaStore.enable = true;
          validate = true;
        };
        ansible-language-server.required-root-patterns = [
          "ansible.cfg"
          "playbooks"
          "roles"
          "inventory"
          "inventories"
        ];
      };
      language = [
        {
          name = "go";
          auto-format = true;
          formatter = {
            command = lib.getExe (
              pkgs.writeShellApplication {
                name = "helix-go-format";
                runtimeInputs = [
                  pkgs.gotools
                  pkgs.gofumpt
                ];
                text = ''goimports -srcdir "$1" | gofumpt'';
              }
            );
            args = [ "%{buffer_name}" ];
          };
        }
        {
          name = "nix";
          language-servers = [ "nixd" ];
          auto-format = true;
          formatter.command = "nixfmt";
        }
        {
          name = "toml";
          language-servers = [ "taplo" ];
          # Taplo skips standalone files when Helix sends no workspace root.
          roots = [ "." ];
          auto-format = true;
        }
        {
          name = "yaml";
          auto-format = true;
        }
        {
          name = "bash";
          auto-format = true;
          formatter = {
            command = "shfmt";
            args = [
              "-i"
              "2"
              "-ci"
            ];
          };
        }
        {
          name = "typst";
          language-servers = [ "tinymist" ];
          auto-format = true;
        }
        {
          name = "kdl";
          # Keep Niri's comments and keybinding alignment intact on save.
          auto-format = false;
        }
      ];
    };
  };
}
