{
  pkgs ? import <nixpkgs> { },
}:

{
  # pkgs.labctl points to an unrelated project.
  labctl-iximiuz = pkgs.buildGoModule (finalAttrs: {
    pname = "labctl-iximiuz";
    version = "0.1.126";

    src = pkgs.fetchFromGitHub {
      owner = "iximiuz";
      repo = "labctl";
      tag = "v${finalAttrs.version}";
      hash = "sha256-s67AKJgI/1QfZnzSZI7rWP64R0bh3e92CVsXqj8P8R0=";
    };
    vendorHash = "sha256-1CeUQ34I/mXvFQ9UbnS+LAhBLP6fZMmho1V7Ic9KRqI=";

    env.CGO_ENABLED = 0;
    ldflags = [
      "-s"
      "-w"
      "-X main.version=${finalAttrs.version}"
    ];

    # In v0.1.126 the bundled challenge-authoring rule exceeds Antigravity's size limit.
    checkFlags = [ "-skip=^TestDefaultKit$" ];
    nativeInstallCheckInputs = [ pkgs.versionCheckHook ];
    doInstallCheck = true;

    meta = {
      description = "Command-line interface for iximiuz Labs";
      homepage = "https://github.com/iximiuz/labctl";
      license = pkgs.lib.licenses.asl20;
      mainProgram = "labctl";
    };
  });
}
