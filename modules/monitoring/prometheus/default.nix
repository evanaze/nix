{
  flake.modules.nixos.prometheus =
    # aspects/monitoring/prometheus.nix - Prometheus monitoring
    {config, lib, ...}: {
      services.prometheus = {
        enable = true;
        port = 9001;

        globalConfig.scrape_interval = "15s";

        alertmanagers = [
          {
            static_configs = [
              {targets = ["127.0.0.1:${toString config.services.prometheus.alertmanager.port}"];}
            ];
          }
        ];

        scrapeConfigs = [
          {
            job_name = "nodes";
            static_configs = [
              {
                targets = ["127.0.0.1:${toString config.services.prometheus.exporters.node.port}"];
                labels.host = "jupiter";
              }
              {
                targets = ["earth.spitz-pickerel.ts.net:9002"];
                labels.host = "earth";
              }
              {
                targets = ["mars.spitz-pickerel.ts.net:9002"];
                labels.host = "mars";
              }
              {
                targets = ["mercury.spitz-pickerel.ts.net:9002"];
                labels.host = "mercury";
              }
            ];
          }
          {
            job_name = "restic";
            static_configs = [
              {
                targets = ["127.0.0.1:${toString config.services.prometheus.exporters.restic.port}"];
                labels.host = "jupiter";
              }
            ];
          }
          {
            job_name = "smartctl";
            static_configs = [
              {
                targets = ["127.0.0.1:${toString config.services.prometheus.exporters.smartctl.port}"];
                labels.host = "jupiter";
              }
            ];
          }
          {
            job_name = "blackbox";
            metrics_path = "/probe";
            params = {
              module = ["icmp"];
            };
            static_configs = [
              {
                targets = ["1.1.1.1"];
                labels.host = "jupiter";
              }
            ];
            relabel_configs = [
              {
                source_labels = ["__address__"];
                target_label = "__param_target";
              }
              {
                source_labels = ["__param_target"];
                target_label = "instance";
              }
              {
                target_label = "__address__";
                replacement = "127.0.0.1:${toString config.services.prometheus.exporters.blackbox.port}";
              }
            ];
          }
          {
            job_name = "postgres";
            static_configs = [
              {
                targets = ["127.0.0.1:${toString config.services.prometheus.exporters.postgres.port}"];
                labels.host = "jupiter";
              }
            ];
          }
        ] ++ [
          # OpenFace seeder status dashboard exposes Prometheus /metrics on
          # loopback (services.openface.seeder.metricsAddr).
          (lib.mkIf (
            config ? services.openface
            && config.services.openface.seeder.enable
            && config.services.openface.seeder.metricsAddr != ""
          ) {
            job_name = "openface-seeder";
            static_configs = [
              {
                targets = [config.services.openface.seeder.metricsAddr];
                labels.host = "jupiter";
              }
            ];
          })
        ];

        rules = [
          ''
            groups:
              - name: server-health
                rules:
                  - alert: InstanceDown
                    expr: up == 0
                    for: 5m
                    labels:
                      severity: critical
                    annotations:
                      summary: "{{ $labels.host }} is down"
                      description: "Prometheus has been unable to scrape {{ $labels.job }} on {{ $labels.host }} for 5 minutes."

                  - alert: HighDiskUsage
                    expr: 100 * (1 - node_filesystem_avail_bytes{fstype!~"tmpfs|devtmpfs|overlay|squashfs"} / node_filesystem_size_bytes{fstype!~"tmpfs|devtmpfs|overlay|squashfs"}) > 90
                    for: 15m
                    labels:
                      severity: warning
                    annotations:
                      summary: "{{ $labels.host }} disk usage is high"
                      description: "{{ $labels.mountpoint }} on {{ $labels.host }} is above 90% used."

                  - alert: LowDiskSpace
                    expr: node_filesystem_avail_bytes{fstype!~"tmpfs|devtmpfs|overlay|squashfs"} < 10 * 1024 * 1024 * 1024
                    for: 15m
                    labels:
                      severity: warning
                    annotations:
                      summary: "{{ $labels.host }} disk space is low"
                      description: "{{ $labels.mountpoint }} on {{ $labels.host }} has less than 10 GiB available."

                  - alert: SystemdUnitFailed
                    expr: node_systemd_unit_state{state="failed"} > 0
                    for: 5m
                    labels:
                      severity: warning
                    annotations:
                      summary: "{{ $labels.host }} has a failed systemd unit"
                      description: "{{ $labels.name }} is failed on {{ $labels.host }}."

                  - alert: SmartDeviceUnhealthy
                    expr: smartctl_device_smart_status != 1
                    for: 15m
                    labels:
                      severity: critical
                    annotations:
                      summary: "{{ $labels.host }} SMART health check failed"
                      description: "SMART health status is unhealthy for {{ $labels.device }} on {{ $labels.host }}."

                  - alert: DiskMissing
                    expr: count(node_disk_info{host="jupiter", device=~"sd."}) < 4
                    for: 10m
                    labels:
                      severity: critical
                    annotations:
                      summary: "jupiter disk missing"
                      description: "Only {{ $value }} of 4 sd* disks are visible on jupiter. A disk may have failed or dropped off the bus."

                  - alert: SmartSectorErrors
                    expr: smartctl_device_attribute{attribute_name=~"Reallocated_Sector_Ct|Current_Pending_Sector|Offline_Uncorrectable", attribute_value_type="raw"} > 0
                    for: 30m
                    labels:
                      severity: warning
                    annotations:
                      summary: "{{ $labels.host }} disk {{ $labels.device }} reports bad sectors"
                      description: "{{ $labels.attribute_name }} is {{ $value }} on {{ $labels.device }} ({{ $labels.host }}) - an early sign of disk failure."

                  - alert: ZfsPoolUnhealthy
                    expr: zfs_pools_healthy{host="jupiter"} == 0
                    for: 5m
                    labels:
                      severity: critical
                    annotations:
                      summary: "jupiter ZFS pool health check failed"
                      description: "zpool status -x reports that one or more imported ZFS pools on jupiter are not healthy."

                  - alert: ZfsPoolHealthMissing
                    expr: absent(zfs_pools_healthy{host="jupiter"})
                    for: 10m
                    labels:
                      severity: warning
                    annotations:
                      summary: "jupiter ZFS pool health metric is missing"
                      description: "Prometheus is not receiving the zfs_pools_healthy metric from jupiter."

                  - alert: ResticBackupFailed
                    expr: node_systemd_unit_state{name=~"restic-backups-.+[.]service",state="failed"} > 0
                    for: 5m
                    labels:
                      severity: critical
                    annotations:
                      summary: "{{ $labels.host }} restic backup failed"
                      description: "{{ $labels.name }} is in the failed state on {{ $labels.host }}. Run 'systemctl status {{ $labels.name }}' and 'journalctl -u {{ $labels.name }}' to see why."

                  - alert: ResticBackupStale
                    expr: time() - max by (host) (restic_backup_timestamp) > 3 * 3600
                    for: 15m
                    labels:
                      severity: critical
                    annotations:
                      summary: "{{ $labels.host }} restic backup is stale"
                      description: "No new restic snapshot has been written on {{ $labels.host }} for over 3 hours (last snapshot {{ $value | humanizeDuration }} ago). The scheduled backup is failing, stalled, or not running."

                  - alert: InternetConnectionDown
                    expr: probe_success{job="blackbox"} == 0
                    for: 2m
                    labels:
                      severity: warning
                    annotations:
                      summary: "jupiter lost internet connectivity"
                      description: "ICMP probe to {{ $labels.instance }} is failing. The internet connection is down or severely degraded."
          ''
        ];
      };
    };
}
