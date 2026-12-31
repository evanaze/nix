let
  module = {
    config,
    pkgs,
    ...
  }: let
    r9700-tune-module = pkgs.callPackage ../../../pkgs/r9700-tune/module.nix {
      inherit (config.boot.kernelPackages) kernel;
    };
  in {
    environment.systemPackages = [
      (pkgs.callPackage ../../../pkgs/r9700-tune {})
      r9700-tune-module
    ];

    # Runtime-only tuning (SCLK cap, fan curve, power cap). Reboot = stock behavior.
    systemd.services.r9700-tune = {
      description = "Apply R9700 clock/fan/power tuning";
      wantedBy = ["multi-user.target"];
      after = ["display-manager.service"];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${r9700-tune-module}/bin/r9700-tune-apply";
      };
    };
  };
in {
  flake.modules.nixos.hardwareEarth = module;
}
