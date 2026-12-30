{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:

{
  imports = [
    ./home/helix.nix
    ./home/python.nix
    ./home/rust.nix
    ./home/shell.nix
    ./home/ssh.nix
  ];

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

  home.packages = import ./packages { inherit pkgs; };

  xdg.configFile = {
    "waybar/config.jsonc".source = ./.config/waybar/config.jsonc;
    "waybar/power_menu.xml".source = ./.config/waybar/power_menu.xml;
  };
}
