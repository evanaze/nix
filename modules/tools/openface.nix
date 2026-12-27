let
  module = {pkgs, ...}: {
    environment.systemPackages = [(pkgs.callPackage ../../pkgs/openface {})];
  };
in {
  flake.modules.nixos = {
    toolsOpenface = module;
    tools = module;
  };
}
