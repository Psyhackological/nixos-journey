{ config, lib, osConfig, pipelight, pkgs, ... }:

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

  programs.fuzzel.enable = true;
  programs.swaylock.enable = true;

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

  # Niri starts Waybar. Keep it out of the COSMIC session.
  programs.waybar.enable = true;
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
