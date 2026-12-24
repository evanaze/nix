let
  module = {
    config,
    inputs,
    lib,
    pkgs,
    username,
    ...
  }: {
    nixflix = {
      sonarr = {
        enable = true;
        config = {
          apiKey._secret = config.sops.secrets."sonarr/api_key".path;
          hostConfig.password._secret = config.sops.secrets."sonarr/password".path;
        };
      };
    };

    systemd.services = {
      sonarr.after = ["blocky.service"];
      sonarr.wants = ["blocky.service"];
    };

    sops.secrets = {
      "sonarr/api_key" = {};
      "sonarr/password" = {};
    };
  };
in {
  flake.modules.nixos = {
    mediaSonarr = module;
    media = module;
  };
}
