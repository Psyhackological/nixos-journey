{
  config,
  lib,
  modulesPath,
  pkgs,
  ...
}:

{
  # Use the firmware defaults so Nix can evaluate a fresh clone before the hardware scan.
  imports =
    if builtins.pathExists ./hardware-configuration.nix then
      [ ./hardware-configuration.nix ]
    else
      [ (modulesPath + "/installer/scan/not-detected.nix") ];

  boot = {
    kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest-lto;
    kernelModules = [
      "kvm-intel"
      "ntsync"
    ];

    # CachyOS enables zswap by default. Let zram handle compression on its own.
    kernelParams = [ "zswap.enabled=0" ];

    # Keep file data in RAM when idle pages can be compressed in zram.
    kernel.sysctl = {
      "vm.swappiness" = 150;
      "vm.page-cluster" = 0;
      "vm.vfs_cache_pressure" = 50;
      "vm.dirty_background_ratio" = 3;
      "vm.dirty_ratio" = 10;
    };

    # Only compact memory for huge pages when an application asks for them.
    kernel.sysfs.kernel.mm.transparent_hugepage.defrag = "madvise";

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

  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 100;
    priority = 100;
  };

  systemd = {
    # Monitor apps and background jobs separately from the desktop session.
    oomd.enableSystemSlice = true;
    slices.system.sliceConfig.ManagedOOMSwap = "kill";
    user.slices = lib.genAttrs [ "app" "background" ] (_: {
      overrideStrategy = "asDropin";
      sliceConfig = {
        ManagedOOMSwap = "kill";
        ManagedOOMMemoryPressure = "kill";
        ManagedOOMMemoryPressureLimit = "80%";
      };
    });

    tmpfiles.rules = [
      # Snapper needs a .snapshots subvolume inside each subvolume it tracks.
      "v /.snapshots 0700 root root -"
      "v /home/.snapshots 0700 root root -"

      # Autostart libvirt's NAT network, equivalent to `virsh net-autostart default`.
      "L /var/lib/libvirt/qemu/networks/autostart/default.xml - - - - ../default.xml"
    ];
  };

  services = {
    ananicy = {
      enable = true;
      package = pkgs.ananicy-cpp;
      rulesProvider = pkgs.ananicy-rules-cachyos;
      # Let systemd keep processes in their original scopes for memory accounting.
      settings = {
        cgroup_load = false;
        apply_cgroup = false;
        cgroup_realtime_workaround = false;
      };
    };

    # Apply the smaller USB limit last, even if the drive also matches an earlier rule.
    udev.extraRules =
      let
        writebackLimitMiB =
          size: ''ATTR{bdi/strict_limit}="1", ATTR{bdi/max_bytes}="${toString (size * 1024 * 1024)}"'';
      in
      ''
        ACTION!="add|change", GOTO="cachyos_disk_end"
        SUBSYSTEM!="block", GOTO="cachyos_disk_end"
        ENV{DEVTYPE}!="disk", GOTO="cachyos_disk_end"

        KERNEL=="nvme[0-9]*", ATTR{queue/scheduler}="none"
        KERNEL=="sd[a-z]*|mmcblk[0-9]*", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="mq-deadline"
        KERNEL=="sd[a-z]*", ATTR{queue/rotational}=="1", ATTR{queue/scheduler}="bfq"

        ATTR{removable}=="1", ${writebackLimitMiB 256}
        KERNEL=="sd[a-z]*", ATTR{queue/rotational}=="1", ${writebackLimitMiB 256}
        KERNEL=="mmcblk[0-9]*", ${writebackLimitMiB 256}
        ENV{ID_BUS}=="usb", ${writebackLimitMiB 16}
        LABEL="cachyos_disk_end"
      '';

    xserver = {
      xkb = {
        layout = "pl";
        variant = "";
      };
      videoDrivers = [
        "modesetting"
        "nvidia"
      ];
    };

    desktopManager.cosmic.enable = true;
    displayManager = {
      cosmic-greeter.enable = true;
      defaultSession = "cosmic";
    };
    # Keep GNOME Keyring for desktop secrets. Bitwarden handles SSH.
    gnome.gcr-ssh-agent.enable = false;
    ringboard.wayland.enable = true;
    printing.enable = true;
    btrfs.autoScrub.enable = true;

    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };

    snapper = {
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
  };

  networking = {
    hostName = "nixos";
    networkmanager.enable = true;
  };

  virtualisation.libvirtd = {
    enable = true;
    qemu = {
      # Reuse the same QEMU build as Quickemu.
      package = pkgs.qemu.override { smbdSupport = true; };
      runAsRoot = false;
      swtpm.enable = true;
      vhostUserPackages = [ pkgs.virtiofsd ];
    };
  };

  time.timeZone = "Europe/Warsaw";
  console.keyMap = "pl2";

  i18n = {
    defaultLocale = "en_GB.UTF-8";
    extraLocaleSettings = {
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
    extraGroups = [
      "networkmanager"
      "wheel"
      "input"
      "kvm"
      "libvirtd"
    ];
    shell = pkgs.fish;

    packages = with pkgs; [
      vim
      neovim
      calibre
      libreoffice-stable
      signal-desktop
      kitty
      mullvad-browser
      mullvad
      tidal-hifi
      pkgsCuda.blender
      inkscape
      gimp
      fastfetch
      mangohud
      protonup-ng
    ];
  };

  security.rtkit.enable = true;

  nixpkgs.config = {
    allowUnfree = true;
    packageOverrides = pkgs: {
      intel-vaapi-driver = pkgs.intel-vaapi-driver.override {
        enableHybridCodec = true;
      };
    };
  };

  environment = {
    systemPackages = with pkgs; [
      wl-clipboard
      wget
      lshw
      brightnessctl
      nvtopPackages.nvidia
    ];

    variables.EDITOR = "hx";
    sessionVariables = {
      LIBVA_DRIVER_NAME = "iHD";
      LIBVIRT_DEFAULT_URI = "qemu:///system";
      SSH_AUTH_SOCK = "$HOME/.bitwarden-ssh-agent.sock";
    };

    # With the NVIDIA driver loaded, system76-power reads this file to detect hybrid mode.
    etc."prime-discrete" =
      lib.mkIf
        (config.hardware.system76.power-daemon.enable && config.hardware.nvidia.prime.offload.enable)
        {
          text = "on-demand\n";
        };
  };

  programs = {
    fish.enable = true;
    virt-manager.enable = true;

    niri = {
      enable = true;
      useNautilus = false;
    };

    git = {
      enable = true;
      lfs.enable = true;
    };
  };

  fonts = {
    enableDefaultPackages = true;
    packages = with pkgs; [
      lato
      nerd-fonts.jetbrains-mono
      stix-two
    ];
  };

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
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

  system.stateVersion = "26.11";
}
