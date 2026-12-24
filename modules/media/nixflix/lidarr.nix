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
    nixflix = {
      lidarr = {
        enable = true;
        config = {
          apiKey._secret = config.sops.secrets."lidarr/api_key".path;
          hostConfig.password._secret = config.sops.secrets."lidarr/password".path;
        };
      };
    };

    systemd.services = {
      # nixflix sends Lidarr a Radarr/Sonarr-style delayprofile payload (items[]),
      # but Lidarr's API expects flat enableUsenet/enableTorrent fields, so this
      # unit fails with HTTP 400 on every boot. Upstream bug; disable until fixed.
      lidarr-delayprofiles.enable = false;

      lidarr = {
        serviceConfig.Type = lib.mkForce "exec";
        after = ["blocky.service"];
        wants = ["blocky.service"];
        environment.DOTNET_SYSTEM_NET_DISABLEIPV6 = "1";
      };

      lidarr-tsserve = {
        after = [
          "tailscaled-autoconnect.service"
          "lidarr.service"
        ];
        wants = [
          "tailscaled-autoconnect.service"
          "lidarr.service"
        ];
        wantedBy = ["multi-user.target"];
        description = "Using Tailscale Serve to publish Lidarr";
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          Restart = "on-failure";
          RestartSec = "10s";
        };
        script = ''
          ${lib.getExe pkgs.tailscale} serve --service=svc:lidarr --https=443 http://127.0.0.1:${toString caddyPorts.lidarr}
        '';
      };
    };

    sops.secrets = {
      "lidarr/api_key" = {};
      "lidarr/password" = {};
    };
  };
in {
  flake.modules.nixos = {
    mediaLidarr = module;
    media = module;
  };
}
