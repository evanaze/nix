{
  # aspects/monitoring/blackbox-exporter.nix - Active ICMP probe for internet connectivity
  flake.modules.nixos.blackboxExporter = {
    pkgs,
    ...
  }: {
    services.prometheus.exporters.blackbox = {
      enable = true;
      # ICMP module pinning IPv4 so we reliably probe an IPv4 target (1.1.1.1).
      configFile = pkgs.writeText "blackbox.yml" ''
        modules:
          icmp:
            prober: icmp
            timeout: 5s
            icmp:
              preferred_ip_protocol: ip4
      '';
    };
  };
}