let
  module = {...}: {
    services.lact.enable = true;
    boot.kernelParams = ["amdgpu.ppfeaturemask=0xffffffff"];
  };
in {
  flake.modules.nixos = {
    hardwareEarth = module;
  };
}
