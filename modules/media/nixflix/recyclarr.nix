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
      recyclarr.enable = true;
    };

    systemd.services = {
      recyclarr.after = ["blocky.service"];
      recyclarr.wants = ["blocky.service"];
    };

    sops.secrets = {};
  };
in {
  flake.modules.nixos = {
    mediaRecyclarr = module;
    media = module;
  };
}
