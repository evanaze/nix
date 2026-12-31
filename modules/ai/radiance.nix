let
  module = {
    imports = [../../pkgs/radiance/module.nix];
    services.radiance.enable = true;
  };
in {
  flake.modules.nixos = {
    aiRadiance = module;
    aiServer = module;
  };
}
