{
  pkgs ? import <nixpkgs> { },
}:

with pkgs;
[
  # Configuration and data files
  csvlens
  deadnix
  jq
  kdlfmt
  nixfmt
  shellcheck
  statix

  # Python and related tools. Home Manager configures uv, ty and Ruff.
  python3
  ansible # ansible-core
  ansible-lint
  behave
  changedetection-io
  check-jsonschema
  copier
  httpie
  jellyfin-mpv-shim
  marimo
  maturin
  molecule
  mypy
  openai-whisper
  prek
  pyinfra
  pylint
  python3Packages.debugpy
  python3Packages.notebook # jupyter-notebook
  python3Packages.weasyprint
  semgrep
  tidal-dl
  tiddl
  volatility3
  yamllint

  # Go tools
  chezmoi
  crane
  cue
  d2
  delve # dlv
  fx
  fzf
  go-blueprint
  gofumpt
  golangci-lint
  golangci-lint-langserver
  goose
  gopls
  goreleaser
  goss
  gotools # goimports and the rest of golang.org/x/tools
  hcloud
  jsonnet-bundler # jb
  k9s
  kube-score
  kubectx # kubectx and kubens
  kubelogin-oidc # int128's kubectl-oidc_login
  nfpm
  # This Nixpkgs revision of NilAway panics in its tests with Go 1.27.
  (nilaway.overrideAttrs (
    old:
    lib.optionalAttrs (old.version == "0-unstable-2025-03-07") {
      version = "0-unstable-2026-12-29";
      src = old.src.override {
        rev = "541f9f7fa02120069334f55882c013ccb794267a";
        hash = "sha256-wfcsEc94xV/ikj8iz1WQLYg5eKNzYYCBQnPrYVm01/A=";
      };
      vendorHash = "sha256-zI8rEKJ6VcVXJ6Oml34cQyM6crkDVYLuaO9FJgWn0Kg=";
      # Each parallel test loads a separate Go analysis graph.
      checkFlags = [ "-parallel=1" ];
      env = old.env // {
        GOMEMLIMIT = "2GiB";
      };
    }
  ))
  nuclei
  protoc-gen-go
  protoc-gen-go-grpc
  rclone
  shfmt
  sqlc
  yq-go # Mike Farah's yq

  # Native build tools for the Rust toolchain in home/rust.nix
  gcc # Provides cc for linking Rust binaries.
  mold
  pkg-config

  # Rust tools. NixOS installs ringboard-wayland with its clipboard service.
  ast-grep # NixOS already uses sg to switch groups.
  atac
  bacon
  bat
  bottom # btm
  bpf-linker
  cargo-binstall
  cargo-cross # cross
  cargo-deb
  cargo-deny
  cargo-edit
  cargo-flamegraph # cargo flamegraph and flamegraph
  cargo-generate
  cargo-mutants
  cargo-nextest
  cargo-show-asm # cargo asm
  cargo-shuttle
  cargo-sweep
  cargo-tarpaulin
  cargo-update
  code2prompt
  codesnap
  cpx
  cyme
  delta # git-delta
  deno
  dotter
  dua
  dysk
  eza
  fd
  feroxbuster
  fresh-editor # fresh
  gifski
  git-absorb
  gitui
  grcov
  grex
  grip-grab # gg
  gws # Google Workspace CLI
  harper # harper-ls
  hayagriva
  httm
  hyperfine
  intentrace
  jaq
  jnv
  jujutsu # jj
  just
  kondo
  ludusavi
  lychee
  mdbook
  mdcat
  miro # miro-pdf
  monolith
  mprocs
  navi
  netscanner
  nomino
  oculante
  onefetch
  ouch
  oxipng
  oxker
  oyui
  pastel
  pay-respects
  presenterm
  procs
  rainfrog
  repgrep # rgr
  resvg
  riffdiff # riff
  rio
  rip2 # rip
  ripgrep
  rusti-cal
  rustic
  rustscan
  samply
  scooter
  sd
  serie
  serpl
  silicon
  skim # sk
  sqlx-cli
  starship-jj
  tabiew # tw
  taplo
  tealdeer # tldr
  television # tv
  termusic
  timr-tui
  tinymist
  tokei
  topgrade
  typos
  typst
  uutils-coreutils # The uutils- prefix keeps GNU coreutils on PATH.
  weathr
  wild-unwrapped # Install wild without replacing ld.
  worktrunk # wt
  wyvern
  xan
  xcp
  xh
  yazi # yazi and ya
  zenith

  # Keep the command names used by Git and existing kubeconfigs.
  (linkFarm "tool-aliases" {
    "bin/git-wt" = lib.getExe worktrunk;
    "bin/kubelogin" = lib.getExe kubelogin-oidc;
  })

  # Desktop and network tools
  bitwarden-desktop
  pangolin-cli
  pavucontrol

  # Virtual machines
  quickemu # Includes quickget and quickreport.
  quickgui
  virt-viewer # Includes remote-viewer for Quickemu's SPICE display.

  # Local package definitions
  (callPackage ./labctl.nix { })
  (callPackage ./pipelight.nix { })
]
