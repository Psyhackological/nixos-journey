{
  config,
  lib,
  osConfig,
  pipelight,
  pkgs,
  ...
}:

{
  home.stateVersion = "26.11";

  wayland.windowManager.niri = {
    enable = true;
    # Validate the config with the same Niri that starts at login.
    package = osConfig.programs.niri.package;
    extraConfig = builtins.readFile ./.config/niri/config.kdl;

    # NixOS already installs the session units and desktop portals.
    systemd.enable = false;
    portalPackage = null;

    # COSMIC handles its own notifications and authentication prompts.
    settings._children = [
      { spawn-at-startup = lib.getExe pkgs.mako; }
      { spawn-at-startup = lib.getExe pkgs.lxqt.lxqt-policykit; }
    ];
  };

  programs = {
    fuzzel.enable = true;
    swaylock.enable = true;
    # Niri starts Waybar. Keep it out of the COSMIC session.
    waybar.enable = true;

    helix = {
      enable = true;
      defaultEditor = true;
      extraPackages = with pkgs; [
        ansible-language-server
        bash-language-server
        lldb
        nixd
        rust-analyzer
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
          rust-analyzer.config.check.command = "clippy";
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
  };

  services.swayidle =
    let
      lock = "${lib.getExe config.programs.swaylock.package} -f";
    in
    {
      enable = true;
      systemdTargets = [ "niri.service" ];

      # Wait for swaylock to lock the screen before letting the laptop sleep.
      extraArgs = [ "-w" ];
      events.before-sleep = lock;
      events.lock = lock;
      timeouts = [
        {
          timeout = 600;
          command = lock;
        }
      ];
    };

  services.playerctld.enable = true;
  home.packages = import ./packages.nix { inherit pkgs; } ++ [
    pkgs.pavucontrol
    (import ./extra-packages.nix { inherit pkgs; }).labctl-iximiuz
    pipelight.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  xdg.configFile = {
    "waybar/config.jsonc".source = ./.config/waybar/config.jsonc;
    "waybar/power_menu.xml".source = ./.config/waybar/power_menu.xml;
  };
}
