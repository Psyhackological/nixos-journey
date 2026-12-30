{ pkgs, ... }:

{
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = false;
    dedicatedServer.openFirewall = true;
    localNetworkGameTransfers.openFirewall = true;

    extraCompatPackages = [ pkgs.proton-ge-bin ];
    client = {
      enable = true;
      defaultCompatTool = pkgs.proton-ge-bin.steamDisplayName;
      switches.language = "english";

      # Optional Steam language override by app ID (Portal 2).
      # games."620".language = "polish";

      # STEAM_GAME_LAUNCH_SHELL applies these only to games, leaving Steam on Intel.
      gameEnvironment = {
        # Match the NixOS nvidia-offload command for OpenGL and Vulkan.
        __NV_PRIME_RENDER_OFFLOAD = "1";
        __NV_PRIME_RENDER_OFFLOAD_PROVIDER = "NVIDIA-G0";
        __GLX_VENDOR_LIBRARY_NAME = "nvidia";
        __VK_LAYER_NV_optimus = "NVIDIA_only";

        # Games that use the system locale or gettext.
        LANG = "pl_PL.UTF-8";
        LC_MESSAGES = "pl_PL.UTF-8";
        LANGUAGE = "pl:en";
      };
    };
  };
}
