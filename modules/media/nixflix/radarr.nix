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
      radarr = {
        enable = true;
        config = {
          apiKey._secret = config.sops.secrets."radarr/api_key".path;
          hostConfig.password._secret = config.sops.secrets."radarr/password".path;
        };
      };
    };

    systemd.services = {
      radarr.after = ["blocky.service"];
      radarr.wants = ["blocky.service"];
    };

    sops.secrets = {
      "radarr/api_key" = {};
      "radarr/password" = {};
    };
  };
in {
  flake.modules.nixos = {
    mediaRadarr = module;
    media = module;
  };
}
