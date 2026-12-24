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
      recyclarr.enable = true;
    };

    sops.secrets = {};
  };
in {
  flake.modules.nixos = {
    mediaRecyclarr = module;
    media = module;
  };
}
