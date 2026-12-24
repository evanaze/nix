let
  module = {
    config,
    inputs,
    lib,
    pkgs,
    username,
    ...
  }: let
    caddyPorts = import ./default.nix;
  in {
    nixflix = {
      seerr = {
        enable = true;
        # nixflix.seerr requires Seerr >= 3.5.0, but nixos-26.05 ships 3.2.0.
        # Use the seerr build from the nixpkgs nixflix itself pins instead.
        package =
          inputs.nixflix.inputs.nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.seerr;
        apiKey._secret = config.sops.secrets."seerr/api_key".path;
      };
    };

    systemd.services = {
      seerr-setup = {
        wantedBy = lib.mkForce [];
        serviceConfig.SuccessExitStatus = ["0" "1"];
      };
      seerr-users = {
        wantedBy = lib.mkForce [];
        serviceConfig.SuccessExitStatus = ["0" "1"];
      };
      seerr-jellyfin = {
        wantedBy = lib.mkForce [];
        serviceConfig.SuccessExitStatus = ["0" "1"];
      };
      seerr-radarr = {
        wantedBy = lib.mkForce [];
        serviceConfig.SuccessExitStatus = ["0" "1"];
      };
      seerr-sonarr = {
        wantedBy = lib.mkForce [];
        serviceConfig.SuccessExitStatus = ["0" "1"];
      };
      seerr-libraries = {
        wantedBy = lib.mkForce [];
        serviceConfig.SuccessExitStatus = ["0" "1"];
      };
    };

    sops.secrets."seerr/api_key" = {};
  };
in {
  flake.modules.nixos = {
    mediaSeerr = module;
    media = module;
  };
}
