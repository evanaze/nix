let
  # Workaround for NixOS/nixpkgs#599382: python3.14-openexr-3.5.4 fails to
  # build (requires build>=1.6.1 / scikit-build-core>=1.1.1, nixpkgs only has
  # 1.5.1 / 1.0.2). openexr is only a *test* dependency of pillow-jxl-plugin,
  # so disabling its checks unblocks immich-ml. Remove once the fix lands in
  # nixos-26.11.
  pillowJxlOverlay = final: prev: {
    pythonPackagesExtensions =
      (prev.pythonPackagesExtensions or [])
      ++ [
        (_pyFinal: pyPrev: {
          pillow-jxl-plugin = pyPrev.pillow-jxl-plugin.overridePythonAttrs {
            doCheck = false;
          };
        })
      ];
  };

  module = {
    lib,
    pkgs,
    username,
    ...
  }: {
    nixpkgs.overlays = [pillowJxlOverlay];

    users.groups.media = {};

    users.users.${username}.extraGroups = ["media"];

    nixpkgs.config.permittedInsecurePackages = [
      "immich-2.7.5"
    ];

    services.immich = {
      enable = true;
      group = "media";
      port = 2283;
      openFirewall = true;
      mediaLocation = "/mnt/eye/media/pictures";
    };

    # Ensure immich owns its data subdirectories so it can write to them
    systemd.tmpfiles.rules = let
      mediaDir = "/mnt/eye/media/pictures";
      immichDirs = ["encoded-video" "thumbs" "upload" "profile" "backups" "library"];
    in
      map (d: "d ${mediaDir}/${d} 0750 immich media -") immichDirs;

    systemd.services.immich-tsserve = {
      after = [
        "tailscaled-autoconnect.service"
        "immich-server.service"
      ];
      wants = [
        "tailscaled-autoconnect.service"
        "immich-server.service"
      ];
      wantedBy = ["multi-user.target"];
      description = "Using Tailscale Serve to publish Immich";
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        Restart = "on-failure";
        RestartSec = "10s";
      };
      script = ''
        ${lib.getExe pkgs.tailscale} serve --service=svc:photos --https=443 http://localhost:2283
      '';
    };
  };
in {
  flake.modules.nixos = {
    mediaImmich = module;
    media = module;
  };
}
