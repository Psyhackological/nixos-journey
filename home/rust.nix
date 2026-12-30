{ pkgs, ... }:

{
  programs = {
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

    helix.languages.language-server.rust-analyzer.config.check.command = "clippy";
  };
}
