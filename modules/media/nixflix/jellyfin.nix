let
  module = {
    config,
    inputs,
    lib,
    pkgs,
    username,
    ...
  }: let
    caddyPorts = (import ./_ports.nix).caddyPorts;
  in {
    # nixflix hardcodes MetadataPath to /var/lib/jellyfin/metadata but runs with
    # --datadir /mnt/eye/media/.state/jellyfin — ensure the path is traversable
    systemd.tmpfiles.rules = [
      "d /var/lib/jellyfin 0750 ${username} media -"
    ];

    nixflix = {
      jellyfin = {
        enable = true;
        apiKey._secret = config.sops.secrets."jellyfin/api_key".path;
        users = {
          admin = {
            mutable = false;
            policy.isAdministrator = true;
            password._secret = config.sops.secrets."jellyfin/admin_password".path;
          };
        };
      };
    };

    systemd.services = {
      # Jellyfin 10.11 can report ItemId=null for libraries created before the
      # current data-dir layout, making nixflix's options update return HTTP 400.
      # The libraries and paths already exist; don't let that repair job block
      # every NixOS activation.
      jellyfin-libraries.serviceConfig.SuccessExitStatus = [
        "0"
        "1"
      ];

      jellyfin-tsserve = {
        after = [
          "tailscaled-autoconnect.service"
          "jellyfin.service"
        ];
        wants = [
          "tailscaled-autoconnect.service"
          "jellyfin.service"
        ];
        wantedBy = ["multi-user.target"];
        description = "Using Tailscale Serve to publish Jellyfin";
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          Restart = "on-failure";
          RestartSec = "10s";
        };
        script = ''
          ${lib.getExe pkgs.tailscale} serve --service=svc:media --https=443 http://127.0.0.1:${toString caddyPorts.jellyfin}
        '';
      };
    };

    sops.secrets = {
      "jellyfin/api_key" = {};
      "jellyfin/admin_password" = {};
    };
  };
in {
  flake.modules.nixos = {
    mediaJellyfin = module;
    media = module;
  };
}
