let
  module = {
    config,
    inputs,
    lib,
    pkgs,
    username,
    ...
  }: let
    caddyPorts = import ./default.nix;
  in {
    nixflix = {
      sonarr = {
        enable = true;
        config = {
          apiKey._secret = config.sops.secrets."sonarr/api_key".path;
          hostConfig.password._secret = config.sops.secrets."sonarr/password".path;
        };
      };

      radarr = {
        enable = true;
        config = {
          apiKey._secret = config.sops.secrets."radarr/api_key".path;
          hostConfig.password._secret = config.sops.secrets."radarr/password".path;
        };
      };

      recyclarr = {
        enable = true;
      };

      lidarr = {
        enable = true;
        config = {
          apiKey._secret = config.sops.secrets."lidarr/api_key".path;
          hostConfig.password._secret = config.sops.secrets."lidarr/password".path;
        };
      };

      prowlarr = {
        enable = true;
        config = {
          apiKey._secret = config.sops.secrets."prowlarr/api_key".path;
          hostConfig.password._secret = config.sops.secrets."prowlarr/password".path;
          indexers = [
            {
              name = "NZBFinder";
              apiKey._secret = config.sops.secrets."indexer-api-keys/NZBFinder".path;
            }
          ];
        };
      };

      downloadarr.sabnzbd = {
        enable = true;
      };

      usenetClients.sabnzbd = {
        enable = true;
        settings = {
          misc = {
            api_key._secret = config.sops.secrets."sabnzbd/api_key".path;
            nzb_key._secret = config.sops.secrets."sabnzbd/nzb_key".path;
          };

          servers = [
            {
              name = "Eweka";
              host = "sslreader.eweka.nl";
              port = 563;
              username._secret = config.sops.secrets."usenet/eweka/username".path;
              password._secret = config.sops.secrets."usenet/eweka/password".path;
              connections = 20;
              ssl = true;
              priority = 0;
              retention = 3000;
            }
            {
              name = "NewsgroupDirect";
              host = "news.newsgroupdirect.com";
              port = 563;
              username._secret = config.sops.secrets."usenet/newsgroupdirect/username".path;
              password._secret = config.sops.secrets."usenet/newsgroupdirect/password".path;
              connections = 10;
              ssl = true;
              priority = 1;
              optional = true;
              backup = true;
            }
          ];
        };
      };

      seerr = {
        enable = true;
        # nixflix.seerr requires Seerr >= 3.5.0, but nixos-26.05 ships 3.2.0.
        # Use the seerr build from the nixpkgs nixflix itself pins instead.
        package =
          inputs.nixflix.inputs.nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.seerr;
        apiKey._secret = config.sops.secrets."seerr/api_key".path;
      };

      navidrome = {
        enable = true;
        users.aze = {
          userName = "aze";
          isAdmin = true;
          email = "evanaze@gmail.com";
          password._secret = config.sops.secrets."navidrome/password".path;
        };
        settings.Port = ports.navidrome;
      };
    };

    systemd.services = {
      seerr-setup = {
        wantedBy = lib.mkForce [];
        serviceConfig.SuccessExitStatus = ["0" "1"];
      };
      seerr-users = {
        wantedBy = lib.mkForce [];
        serviceConfig.SuccessExitStatus = ["0" "1"];
      };
      seerr-jellyfin = {
        wantedBy = lib.mkForce [];
        serviceConfig.SuccessExitStatus = ["0" "1"];
      };
      seerr-radarr = {
        wantedBy = lib.mkForce [];
        serviceConfig.SuccessExitStatus = ["0" "1"];
      };
      seerr-sonarr = {
        wantedBy = lib.mkForce [];
        serviceConfig.SuccessExitStatus = ["0" "1"];
      };
      seerr-libraries = {
        wantedBy = lib.mkForce [];
        serviceConfig.SuccessExitStatus = ["0" "1"];
      };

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

      # Apply same DNS ordering to other *arr services
      sonarr.after = ["blocky.service"];
      sonarr.wants = ["blocky.service"];
      radarr.after = ["blocky.service"];
      radarr.wants = ["blocky.service"];
      prowlarr.after = ["blocky.service"];
      prowlarr.wants = ["blocky.service"];
      recyclarr.after = ["blocky.service"];
      recyclarr.wants = ["blocky.service"];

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
      "sonarr/api_key" = {};
      "sonarr/password" = {};
      "radarr/api_key" = {};
      "radarr/password" = {};
      "lidarr/api_key" = {};
      "lidarr/password" = {};
      "prowlarr/api_key" = {};
      "prowlarr/password" = {};
      "indexer-api-keys/NZBFinder" = {};
      "seerr/api_key" = {};
      "navidrome/password" = {};
      "wireguard/conf" = {};
      "sabnzbd/api_key" = {};
      "sabnzbd/nzb_key" = {};
      "usenet/eweka/username" = {};
      "usenet/eweka/password" = {};
      "usenet/newsgroupdirect/username" = {};
      "usenet/newsgroupdirect/password" = {};
    };
  };
in {
  flake.modules.nixos = {
    mediaNixflix = module;
    media = module;
  };
}
