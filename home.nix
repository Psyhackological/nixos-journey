{
  config,
  lib,
  osConfig,
  pipelight,
  pkgs,
  ...
}:
let
  nord = {
    background = "#2e3440";
    foreground = "#d8dee9";
    normal = {
      black = "#3b4252";
      red = "#bf616a";
      green = "#a3be8c";
      yellow = "#ebcb8b";
      blue = "#81a1c1";
      magenta = "#b48ead";
      cyan = "#88c0d0";
      white = "#e5e9f0";
    };
  };
in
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

    alacritty = {
      enable = true;
      settings = {
        env.TERM = "xterm-256color";
        window = {
          padding = {
            x = 2;
            y = 2;
          };
          dynamic_padding = true;
          decorations = "Full";
          startup_mode = "Maximized";
        };
        font = {
          normal.family = "JetBrainsMono Nerd Font";
          size = 13;
          offset.y = 2;
        };
        colors = {
          primary = {
            inherit (nord) background foreground;
            dim_foreground = "#a5abb6";
          };
          inherit (nord) normal;
          bright = nord.normal // {
            black = "#4c566a";
            cyan = "#8fbcbb";
            white = "#eceff4";
          };
          dim = {
            black = "#373e4d";
            red = "#94545d";
            green = "#809575";
            yellow = "#b29e75";
            blue = "#68809a";
            magenta = "#8c738c";
            cyan = "#6d96a5";
            white = "#aeb3bb";
          };
          cursor = {
            cursor = nord.foreground;
            text = nord.background;
          };
          vi_mode_cursor = {
            cursor = nord.foreground;
            text = nord.background;
          };
          footer_bar = { inherit (nord) background foreground; };
          selection = {
            background = "#4c566a";
            text = "CellForeground";
          };
          search = {
            matches = {
              background = nord.normal.cyan;
              foreground = "CellBackground";
            };
            focused_match = {
              background = nord.normal.green;
              foreground = nord.background;
            };
          };
          hints = {
            start = {
              background = nord.normal.yellow;
              foreground = nord.background;
            };
            end = {
              background = nord.foreground;
              foreground = nord.background;
            };
          };
        };
        cursor = {
          blink_interval = 500;
          style = {
            shape = "Beam";
            blinking = "On";
          };
        };
        selection.save_to_clipboard = true;
        keyboard.bindings = [
          {
            key = "N";
            mods = "Control|Shift";
            action = "CreateNewWindow";
          }
        ];
        mouse.bindings = [
          {
            mouse = "Right";
            mods = "Control";
            action = "Paste";
          }
        ];
      };
    };

    zellij = {
      enable = true;
      settings = {
        keybinds._props.preset = "default";
        default_layout = "default";
        simplified_ui = true;
        theme = "nord";
        themes.nord = nord.normal // {
          fg = nord.foreground;
          bg = nord.background;
          orange = "#d08770";
        };
      };
    };

    git = {
      enable = true;
      # NixOS installs Git and configures the LFS filters for all users.
      package = null;
      settings = {
        user = {
          name = "Psyhackological";
          email = "konradkon@duck.com";
        };
        core.editor = "hx";
        alias = {
          lg = "log --oneline --graph";
          d = "diff";
          c = "commit";
          p = "push";
          r = "reset";
          s = "status -s";
          cam = "commit -am";
          pushall = "!git push origin && git push github";
        };
      };
    };

    difftastic = {
      enable = true;
      git.enable = true;
    };

    cargo = {
      enable = true;
      # The default profile includes rustc, Cargo, Clippy and rustfmt.
      package = pkgs.rust-bin.stable.latest.default.override {
        extensions = [
          "llvm-tools"
          "rust-analyzer"
          "rust-src"
        ];
      };
      settings.target.x86_64-unknown-linux-gnu.rustflags = [
        "-C"
        "link-arg=-fuse-ld=mold"
      ];
    };

    yt-dlp = {
      enable = true;
      settings = {
        paths = "~/Videos/yt-dlp";
        output = "%(channel)s/%(title)s.%(ext)s";
        format-sort = "res:2160,br,ext";
        merge-output-format = "mkv";
        sponsorblock-remove = "all,-filler";
        embed-metadata = true;
        embed-thumbnail = true;
        sub-langs = "pl,en";
        embed-subs = true;
      };
    };

    mpv = {
      enable = true;
      scripts = [ pkgs.mpvScripts.skipsilence ];
      defaultProfiles = [ "high-quality" ];
      config = {
        cscale = "ewa_lanczossharp";
        alang = "pol,eng";
        af = "lavfi=[dynaudnorm]";
        volume = 75;
        volume-max = 100;

        slang = "pol,eng";
        blend-subtitles = true;
        sub-color = "#FFFFFF";
        sub-outline-color = "#000000";
        sub-font-size = 72;

        save-position-on-quit = true;
        pause = true;
        cache = true;
        cache-secs = 120;
        demuxer-max-bytes = "512M";
        screenshot-directory = "~/Pictures/mpv/";
        screenshot-jpeg-quality = 100;

        # Keep download paths and SponsorBlock edits out of streaming playback.
        ytdl-raw-options = "ignore-config=";
        # Some embedded players omit the video height. The ? allows those streams.
        ytdl-format = "bestvideo[height<=?2160][ext!=webm]+bestaudio[ext!=webm]/best[height<=?2160][ext!=webm]";
      };
      scriptOpts.ytdl_hook.ytdl_path = "yt-dlp";
      profiles = {
        auto-skipsilence-videosync = {
          profile-cond = ''get("user-data/skipsilence/enabled")'';
          profile-restore = "copy-equal";
          video-sync = "audio";
        };
        skipsilence-smooth.script-opts-append = [
          "skipsilence-ramp_constant=1"
          "skipsilence-ramp_factor=0.4"
          "skipsilence-ramp_exponent=1.45"
          "skipsilence-speed_max=3"
          "skipsilence-speed_updateinterval=0.05"
          "skipsilence-startdelay=0"
          "skipsilence-threshold_duration=0.25"
        ];
      };
      bindings = {
        WHEEL_UP = "add volume 5";
        WHEEL_DOWN = "add volume -5";
        WHEEL_LEFT = "ignore";
        WHEEL_RIGHT = "ignore";
        RIGHT = "seek 3";
        LEFT = "seek -3";
        q = "quit-watch-later";
        "[" = "add speed -0.25; script-message-to skipsilence adjust-speed add -0.25";
        "]" = "add speed 0.25; script-message-to skipsilence adjust-speed add 0.25";
        "+" = "add audio-delay 0.01";
        "-" = "add audio-delay -0.01";
        "Shift+s" = "screenshot each-frame";
        F5 = ''apply-profile skipsilence-smooth; script-message-to skipsilence enable no-osd; show-text "skipsilence profile: smooth"'';
      };
    };

    helix = {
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

  systemd.user.services.bitwarden = {
    Unit = {
      Description = "Bitwarden Desktop and SSH agent";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${lib.getExe pkgs.bitwarden-desktop} --autostart";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  home.packages = import ./packages.nix { inherit pkgs; } ++ [
    pkgs.bitwarden-desktop
    pkgs.pangolin-cli
    pkgs.pavucontrol
    (import ./extra-packages.nix { inherit pkgs; }).labctl-iximiuz
    pipelight.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  xdg.configFile = {
    "waybar/config.jsonc".source = ./.config/waybar/config.jsonc;
    "waybar/power_menu.xml".source = ./.config/waybar/power_menu.xml;
  };
}
