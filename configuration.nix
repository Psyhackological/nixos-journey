{ config, lib, modulesPath, pkgs, ... }:

{
  # Use the firmware defaults so Nix can evaluate a fresh clone before the hardware scan.
  imports =
    if builtins.pathExists ./hardware-configuration.nix then
      [ ./hardware-configuration.nix ]
    else
      [ (modulesPath + "/installer/scan/not-detected.nix") ];

  boot = {
    kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest-lto;

    loader = {
      systemd-boot.enable = false;

      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot";
      };

      limine = {
        enable = true;
        efiSupport = true;
        maxGenerations = 10;
      };
    };
  };

  networking = {
    hostName = "nixos";
    networkmanager.enable = true;
  };

  time.timeZone = "Europe/Warsaw";

  i18n.defaultLocale = "en_GB.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "pl_PL.UTF-8";
    LC_IDENTIFICATION = "pl_PL.UTF-8";
    LC_MEASUREMENT = "pl_PL.UTF-8";
    LC_MONETARY = "pl_PL.UTF-8";
    LC_NAME = "pl_PL.UTF-8";
    LC_NUMERIC = "pl_PL.UTF-8";
    LC_PAPER = "pl_PL.UTF-8";
    LC_TELEPHONE = "pl_PL.UTF-8";
    LC_TIME = "pl_PL.UTF-8";
  };

  services.xserver.xkb = {
    layout = "pl";
    variant = "";
  };
  console.keyMap = "pl2";

  services.desktopManager.cosmic.enable = true;
  services.displayManager.cosmic-greeter.enable = true;
  services.displayManager.defaultSession = "cosmic";
  services.printing.enable = true;
  services.btrfs.autoScrub.enable = true;

  # Snapper needs a .snapshots subvolume inside each subvolume it tracks.
  systemd.tmpfiles.rules = [
    "v /.snapshots 0700 root root -"
    "v /home/.snapshots 0700 root root -"
  ];

  services.snapper = {
    snapshotInterval = "hourly";
    persistentTimer = true;
    cleanupInterval = "1h";

    configs =
      let
        timeline = subvolume: {
          SUBVOLUME = subvolume;
          TIMELINE_CREATE = true;
          TIMELINE_CLEANUP = true;
          TIMELINE_LIMIT_HOURLY = 12;
          TIMELINE_LIMIT_DAILY = 7;
          TIMELINE_LIMIT_WEEKLY = 4;
          TIMELINE_LIMIT_MONTHLY = 0;
          TIMELINE_LIMIT_YEARLY = 0;
        };
      in
      {
        root = timeline "/";
        home = timeline "/home";
      };
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-backup";
    users.konradkon = ./home.nix;
  };

  users.users.konradkon = {
    isNormalUser = true;
    description = "Konrad Konieczny";
    extraGroups = [ "networkmanager" "wheel" "input" ];
    shell = pkgs.fish;

    packages = with pkgs; [
      vim
      neovim
      helix
      calibre
      libreoffice-stable
      signal-desktop
      alacritty
      kitty
      mullvad-browser
      mullvad
      mpv
      tidal-hifi
      blender
      inkscape
      gimp
      fastfetch
      mangohud
      protonup-ng
    ];
  };

  security.rtkit.enable = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  nixpkgs.config = {
    allowUnfree = true;
    packageOverrides = pkgs: {
      intel-vaapi-driver = pkgs.intel-vaapi-driver.override {
        enableHybridCodec = true;
      };
    };
  };

  environment.systemPackages = with pkgs; [
    wl-clipboard
    wget
    lshw
    brightnessctl
    nvtopPackages.nvidia
  ];

  environment.variables.EDITOR = "hx";
  environment.sessionVariables.LIBVA_DRIVER_NAME = "iHD";

  programs = {
    fish.enable = true;

    niri = {
      enable = true;
      useNautilus = false;
    };

    git = {
      enable = true;
      lfs.enable = true;
    };

    steam = {
      enable = true;
      remotePlay.openFirewall = false;
      dedicatedServer.openFirewall = true;
      localNetworkGameTransfers.openFirewall = true;
    };
  };

  fonts = {
    enableDefaultPackages = true;
    packages = [ pkgs.nerd-fonts.jetbrains-mono ];
  };

  nix = {
    settings = {
      experimental-features = [ "nix-command" "flakes" ];
      auto-optimise-store = true;
      min-free = 2147483648;
      max-free = 10737418240;
    };

    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 35d";
    };
  };

  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
      intel-vaapi-driver
      libvdpau-va-gl
    ];
  };

  services.xserver.videoDrivers = [ "modesetting" "nvidia" ];

  hardware.nvidia = {
    modesetting.enable = true;
    powerManagement.enable = false;
    # Let the NVIDIA GPU sleep between jobs while the laptop stays awake.
    powerManagement.finegrained = true;
    open = true;
    nvidiaSettings = true;
    package = config.boot.kernelPackages.nvidiaPackages.latest;

    prime = {
      offload = {
        enable = true;
        enableOffloadCmd = true;
      };

      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";
    };
  };

  # With the NVIDIA driver loaded, system76-power reads this file to detect hybrid mode.
  environment.etc."prime-discrete" = lib.mkIf (
    config.hardware.system76.power-daemon.enable && config.hardware.nvidia.prime.offload.enable
  ) {
    text = "on-demand\n";
  };

  system.stateVersion = "26.11";
}
