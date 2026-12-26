let
  module = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.services.openface;

    openface = pkgs.callPackage ../../pkgs/openface {};

    seederPort = 6881;

    # Local ntfy-sh bridge published by the monitoringNtfy module
    # (modules/monitoring/default.nix), same topic alertmanager uses.
    ntfyListen = toString config.services.ntfy-sh.settings.listen-http;
    ntfyPort = lib.last (lib.splitString ":" ntfyListen);
    ntfyTopic = "server-alerts";
    failureAlertsEnabled = cfg.alertOnFailure && config.services.ntfy-sh.enable;

    # Seeder payload normally lives on the eye ZFS pool; when it does, order
    # the daemon behind zfs-mount like every other /mnt/eye consumer.
    seederZfsBacked = lib.hasPrefix "/mnt/eye" cfg.seeder.dataDir;
  in {
    options.services.openface = {
      seeder = {
        enable = lib.mkEnableOption "the OpenFace community auto-seeder daemon";

        api = lib.mkOption {
          type = lib.types.str;
          default = "https://us.mirror.openface.co";
          description = "OpenFace catalog API URL.";
        };

        budget = lib.mkOption {
          type = lib.types.str;
          default = "500GB";
          description = "Maximum storage budget the seeder may consume.";
        };

        strategy = lib.mkOption {
          type = lib.types.enum ["endangered-first" "tier0-only"];
          default = "endangered-first";
          description = "Adoption strategy: least-replicated Tier-0 archives first, or Tier-0 only.";
        };

        region = lib.mkOption {
          type = lib.types.str;
          default = "global";
          description = "Geographic region label reported to the catalog.";
        };

        dataDir = lib.mkOption {
          type = lib.types.str;
          default = "/mnt/eye/ai/seeder";
          description = ''
            Directory where adopted archives are stored. On jupiter this is
            the dedicated eye/ai/seeder ZFS dataset (NAS storage, snapshotted
            separately from the root disk); the daemon enforces its own
            budget plus a free-disk floor on top of that.
          '';
        };

        metricsAddr = lib.mkOption {
          type = lib.types.str;
          default = "127.0.0.1:9090";
          description = ''
            Loopback status dashboard + Prometheus /metrics endpoint (empty
            disables). Browse http://127.0.0.1:9090/dashboard on the host.
          '';
        };
      };

      crossSeed = {
        enable = lib.mkEnableOption "zero-copy cross-seeding of existing local weights";

        directories = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = ["/mnt/eye/llama-models"];
          description = "Directories scanned for matchable weight archives (seeded with 0 extra disk).";
        };

        stateDir = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/openface-cross-seed";
          description = "State directory for the cross-seed hash cache and seed links.";
        };
      };

      alertOnFailure = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = ''
          Publish a high-priority ntfy notification to the server-alerts
          topic whenever one of the openface services enters failed state
          (requires the monitoringNtfy module's local ntfy-sh bridge).
        '';
      };
    };

    config = lib.mkMerge [
      (lib.mkIf cfg.seeder.enable {
        systemd.services.openface-seeder = {
          description = "OpenFace community auto-seeder (${cfg.seeder.budget} budget)";
          wantedBy = ["multi-user.target"];
          after =
            ["network-online.target"]
            ++ lib.optional seederZfsBacked "zfs-mount.service";
          wants =
            ["network-online.target"]
            ++ lib.optional seederZfsBacked "zfs-mount.service";
          requires = lib.optional seederZfsBacked "zfs-mount.service";
          serviceConfig = {
            Type = "simple";
            Restart = "on-failure";
            RestartSec = "60s";
            NoNewPrivileges = true;
            PrivateTmp = true;
            RequiresMountsFor = [cfg.seeder.dataDir];
          };
          preStart = "${pkgs.coreutils}/bin/mkdir -p ${lib.escapeShellArg cfg.seeder.dataDir}";
          script = ''
            exec ${lib.getExe' openface "openface-seeder"} \
              --api ${lib.escapeShellArg cfg.seeder.api} \
              --data-dir ${lib.escapeShellArg cfg.seeder.dataDir} \
              --budget ${lib.escapeShellArg cfg.seeder.budget} \
              --strategy ${cfg.seeder.strategy} \
              --region ${lib.escapeShellArg cfg.seeder.region} \
              --metrics-addr ${lib.escapeShellArg cfg.seeder.metricsAddr}
          '';
          onFailure = lib.mkIf failureAlertsEnabled ["openface-ntfy-alert@openface-seeder.service"];
        };

        # Allow inbound BitTorrent peers so jupiter can actually contribute
        # upload (UPnP alone isn't enough behind the host firewall).
        networking.firewall = {
          allowedTCPPorts = [seederPort];
          allowedUDPPorts = [seederPort];
        };
      })

      (lib.mkIf cfg.crossSeed.enable {
        systemd.services.openface-cross-seed = {
          description = "OpenFace zero-copy cross-seeder (${toString cfg.crossSeed.directories})";
          wantedBy = ["multi-user.target"];
          after = ["network-online.target"];
          wants = ["network-online.target"];
          serviceConfig = {
            Type = "simple";
            Restart = "on-failure";
            # First run hashes/verifies every archive; give a crash loop room.
            RestartSec = "5m";
            # The CLI keeps its hash cache + seed links under $HOME.
            Environment = "HOME=${lib.escapeShellArg cfg.crossSeed.stateDir}";
            RequiresMountsFor = cfg.crossSeed.directories;
            NoNewPrivileges = true;
            PrivateTmp = true;
          };
          preStart = "${pkgs.coreutils}/bin/mkdir -p ${lib.escapeShellArg cfg.crossSeed.stateDir}";
          script = ''
            exec ${lib.getExe openface} cross-seed ${
              lib.escapeShellArgs cfg.crossSeed.directories
            } --seed
          '';
          onFailure = lib.mkIf failureAlertsEnabled ["openface-ntfy-alert@openface-cross-seed.service"];
        };
      })

      (lib.mkIf failureAlertsEnabled {
        # Oneshot template hooked via unit `onFailure`: publishes a message to
        # the local ntfy-sh instance (loopback only, exposed tailnet-wide via
        # Tailscale Serve by the monitoringNtfy module).
        systemd.services."openface-ntfy-alert@" = {
          description = "Publish failure of %i to ntfy";
          serviceConfig.Type = "oneshot";
          script = ''
            ${pkgs.curl}/bin/curl -fsS -m 10 \
              -H "Title: $HOSTNAME: %i failed" \
              -H "Priority: high" \
              -H "Tags: rotating_light" \
              -d "openface unit %i entered failed state on $HOSTNAME. Check: journalctl -u %i" \
              http://127.0.0.1:${toString ntfyPort}/${ntfyTopic}
          '';
        };
      })
    ];
  };
in {
  flake.modules.nixos = {
    servicesOpenface = module;
  };
}
