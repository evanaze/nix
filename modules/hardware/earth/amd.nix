let
  module = {pkgs, ...}: {
    services.lact = {
      enable = true;
      # GTK4's default Vulkan renderer (radv) crashes the GUI on this
      # dual-GPU machine ("Error flushing display: Broken pipe"); use GL.
      package = pkgs.symlinkJoin {
        name = "lact-gl";
        paths = [pkgs.lact];
        nativeBuildInputs = [pkgs.makeWrapper];
        postBuild = ''
          wrapProgram $out/bin/lact --set GSK_RENDERER gl
        '';
        inherit (pkgs.lact) meta;
      };
    };
    boot.kernelParams = ["amdgpu.ppfeaturemask=0xffffffff"];
  };
in {
  flake.modules.nixos = {
    hardwareEarth = module;
  };
}
