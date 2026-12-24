let
  module = {
    config,
    inputs,
    lib,
    pkgs,
    username,
    ...
  }: let
    ports = (import ./_ports.nix).ports;
  in {
    nixflix = {
      navidrome = {
        enable = true;
        users.aze = {
          userName = "aze";
          isAdmin = true;
          email = "evanaze@gmail.com";
          password._secret = config.sops.secrets."navidrome/password".path;
        };
        settings.Port = ports.navidrome;
      };
    };

    sops.secrets."navidrome/password" = {};
  };
in {
  flake.modules.nixos = {
    mediaNavidrome = module;
    media = module;
  };
}
