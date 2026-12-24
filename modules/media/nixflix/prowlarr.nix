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
      prowlarr = {
        enable = true;
        config = {
          apiKey._secret = config.sops.secrets."prowlarr/api_key".path;
          hostConfig.password._secret = config.sops.secrets."prowlarr/password".path;
          indexers = [
            {
              name = "NZBFinder";
              apiKey._secret = config.sops.secrets."indexer-api-keys/NZBFinder".path;
            }
          ];
        };
      };
    };

    systemd.services = {
      prowlarr = {
        after = ["blocky.service"];
        wants = ["blocky.service"];
      };
    };

    sops.secrets = {
      "prowlarr/api_key" = {};
      "prowlarr/password" = {};
    };
  };
in {
  flake.modules.nixos = {
    mediaProwlarr = module;
    media = module;
  };
}
