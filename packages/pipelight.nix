{
  lib,
  rustPlatform,
  fetchFromGitHub,
  installShellFiles,
  versionCheckHook,
}:

# pkgs.pipelight is an unrelated browser plugin.
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "pipelight";
  version = "0.10.1";

  # Upstream hasn't tagged 0.10.1.
  src = fetchFromGitHub {
    owner = "crocuda";
    repo = "pipelight";
    rev = "478d67baa8d1db9d4620528d2e05d6d88a51c004";
    hash = "sha256-CZRypF3gr/u6kq/DFFuP6DmXP5PKnlzBTGVXB98kfY8=";
  };

  # Reading Cargo.lock fetches the source during evaluation. To defer the
  # fetch until build time, replace cargoLock with this revision's cargoHash.
  cargoLock.lockFile = "${finalAttrs.src}/Cargo.lock";
  # cargoHash = "sha256-8HqLVXoax1nZXWwzMU/o5Fe3ftGo/QdLPn99K6g182s=";

  cargoBuildFlags = [ "--package=pipelight" ];
  cargoTestFlags = finalAttrs.cargoBuildFlags;

  # Clap otherwise reports the internal cli crate's version (0.1.0).
  postPatch = ''
    substituteInPlace cli/src/types/mod.rs \
      --replace-fail '#[clap(version)]' '#[clap(version = "${finalAttrs.version}")]'
  '';

  nativeBuildInputs = [ installShellFiles ];
  postInstall = ''
    installShellCompletion \
      --bash autocompletion/pipelight.bash \
      --fish autocompletion/pipelight.fish \
      --zsh autocompletion/_pipelight
  '';
  nativeInstallCheckInputs = [ versionCheckHook ];
  doInstallCheck = true;

  meta = {
    description = "Command-line tool for running automation pipelines";
    homepage = "https://github.com/crocuda/pipelight";
    license = lib.licenses.gpl2Only;
    mainProgram = "pipelight";
  };
})
