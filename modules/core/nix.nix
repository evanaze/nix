let
  module =
    # aspects/core/nix.nix - Nix settings, flakes, unfree packages, cache pushing
    {
      pkgs,
      username,
      ...
    }: let
      cacheHost = "evanaze@jupiter.spitz-pickerel.ts.net";
    in {
      nix = {
        extraOptions = ''
          trusted-users = root ${username}
          post-build-hook = ${pkgs.writeShellScript "nix-post-build-hook" ''
            set -eu
            set -f
            export IFS=' '
            # Never push from the cache host itself.
            if [ "$(< /proc/sys/kernel/hostname)" = "jupiter" ]; then
              exit 0
            fi
            # Nix invokes the hook with no arguments and passes the built paths
            # in $OUT_PATHS, so split them here ourselves.
            exec /run/wrappers/bin/sudo -u ${username} ${pkgs.coreutils}/bin/env PATH=${pkgs.openssh}/bin ${pkgs.nix}/bin/nix copy --to ssh://${cacheHost} $OUT_PATHS
          ''}
        '';
        settings = {
          experimental-features = [
            "nix-command"
            "flakes"
          ];
          extra-substituters = ["http://jupiter.spitz-pickerel.ts.net:5000"];
          extra-trusted-public-keys = ["cache:+h9wYaxp+qMa0hHTTnh3cAPmn1DmvlPDj27dfEh+6kA="];
          connect-timeout = 5;
        };
      };

      nixpkgs.config.allowUnfree = true;

      environment = {
        variables = {
          EDITOR = "nvim";
          VISUAL = "nvim";
        };
        pathsToLink = ["/share/zsh"];
      };
    };
in {
  flake.modules.nixos = {
    coreNix = module;
    core = module;
    coreRpi = module;
  };
}
