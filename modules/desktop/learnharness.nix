let
  module = {pkgs, ...}: {
    environment.systemPackages = [(pkgs.callPackage ../../pkgs/learnharness {})];
  };
in {
  flake.modules.nixos = {
    desktopLearnharness = module;
    desktop = module;
  };
}
