{
  description = "NixOS configuration for konradkon's machine";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    nixos-hardware.inputs.nixpkgs.follows = "nixpkgs";
    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    rust-overlay.url = "github:oxalica/rust-overlay";
    rust-overlay.inputs.nixpkgs.follows = "nixpkgs";
    pipelight = {
      url = "github:crocuda/pipelight";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        rust-overlay.inputs.nixpkgs.follows = "nixpkgs";
        flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs";
      };
    };
    disko.url = "github:nix-community/disko/latest";
    disko.inputs.nixpkgs.follows = "nixpkgs";
    # Keep the kernel's own Nixpkgs pin so it matches the prebuilt packages.
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";
  };

  nixConfig = {
    extra-substituters = [
      "https://cache.lantian.pub/lantian"
      "https://cache.nixos-cuda.org"
    ];
    extra-trusted-public-keys = [
      "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
      "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
    ];
  };

  outputs =
    {
      nixpkgs,
      nixos-hardware,
      home-manager,
      rust-overlay,
      pipelight,
      disko,
      nix-cachyos-kernel,
      ...
    }:
    {
      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt-tree.override {
        # The installer copies the flake to /etc/nixos without a .git directory.
        settings.tree-root-file = "flake.nix";
      };

      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";

        modules = [
          {
            nixpkgs.overlays = [
              nix-cachyos-kernel.overlays.pinned
              rust-overlay.overlays.default
            ];
            home-manager.extraSpecialArgs = { inherit pipelight; };
          }
          nixos-hardware.nixosModules.system76
          nixos-hardware.nixosModules.common-cpu-intel-cpu-only
          disko.nixosModules.disko
          home-manager.nixosModules.home-manager
          ./disko.nix
          ./configuration.nix
        ];
      };
    };
}
