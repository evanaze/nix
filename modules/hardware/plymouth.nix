let
  module = {pkgs, ...}: {
    boot = {
      plymouth = {
        enable = true;
        theme = "cubes";
        themePackages = with pkgs; [
          # By default we would install all themes
          (adi1090x-plymouth-themes.override {
            selected_themes = ["cubes"];
          })
        ];
      };

      # Enable "Silent boot"
      consoleLogLevel = 3;
      kernelParams = [
        "quiet"
        "udev.log_level=3"
        "systemd.show_status=auto"
      ];
      # Hide the OS choice for bootloaders.
      # It's still possible to open the bootloader list by pressing any key
      # It will just not appear on screen unless a key is pressed
      loader.timeout = 0;
    };
  };
in {
  flake.modules.nixos = {
    hardwarePlymouth = module;
    hardware = module;
  };
}
