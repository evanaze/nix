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

    # Pin Steam (and everything it launches, incl. Proton/DXVK) to the RTX 3060.
    # The R9700 is reserved for compute; hide it from Vulkan inside Steam.
    programs.steam.package = pkgs.steam.override {
      extraEnv = {
        VK_DRIVER_FILES = "/run/opengl-driver/share/vulkan/icd.d/nvidia_icd.json:/run/opengl-driver-32/share/vulkan/icd.d/nvidia_icd.json";
        __GLX_VENDOR_LIBRARY_NAME = "nvidia";
      };
    };
  };
in {
  flake.modules.nixos = {
    hardwareEarth = module;
  };
}
