let
  module =
    # aspects/core/nix.nix - Nix settings, flakes, unfree packages, cache pushing
    {
      username,
      ...
    }: {
      nix = {
        extraOptions = ''
          trusted-users = root ${username}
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
