{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;

    # OpenSSH reads private hosts at runtime, outside Git and the Nix store.
    includes = [ "config.local" ];

    settings = {
      # The public keys select the matching private keys in Bitwarden.
      "github.com github-personal" = {
        HostName = "github.com";
        User = "git";
        IdentityFile = "~/.ssh/github.pub";
        IdentitiesOnly = true;
      };

      "codeberg.org" = {
        User = "git";
        IdentityFile = "~/.ssh/codeberg.pub";
        IdentitiesOnly = true;
      };

      "*".PreferredAuthentications = "publickey";
    };
  };
}
