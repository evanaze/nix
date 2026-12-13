let
  module = {
    config,
    lib,
    pkgs,
    ...
  }: {
    services.grafana = {
      enable = true;
      dataDir = "/mnt/eye/appdata/grafana";
      settings = {
        server = {
          http_port = 2342;
          http_addr = "127.0.0.1";
          domain = "monitoring.spitz-pickerel.ts.net";
        };
        security.secret_key = "/run/secrets/grafana";
      };

      provision = {
        datasources.settings.datasources = [
          {
            name = "Prometheus";
            type = "prometheus";
            # Pin the UID so provisioned dashboards can reference it. Without
            # this Grafana invents one at first start, and dashboards that
            # hardcode a UID break on a fresh dataDir.
            uid = "PBFA97CFB590B2093";
            url = "http://localhost:${toString config.services.prometheus.port}";
          }
        ];

        dashboards.settings.providers = [
          {
            name = "default";
            # Read-only in the UI; edit the JSON in this repo instead.
            allowUiUpdates = false;
            # Remove dashboards from Grafana when their file is deleted.
            disableDeletion = false;
            updateIntervalSeconds = 30;
            options.path = ./dashboards;
          }
        ];
      };
    };

    systemd.services.grafana-tsserve = {
      after = [
        "tailscaled-autoconnect.service"
        "grafana.service"
      ];
      wants = [
        "tailscaled-autoconnect.service"
        "grafana.service"
      ];
      wantedBy = ["multi-user.target"];
      description = "Using Tailscale Serve to publish Grafana";
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        Restart = "on-failure";
        RestartSec = "10s";
      };
      script = ''
        ${lib.getExe pkgs.tailscale} serve --service=svc:monitoring --https=443 http://127.0.0.1:2342
      '';
    };
  };
in {
  flake.modules.nixos = {
    servicesGrafana = module;
    services = module;
  };
}
