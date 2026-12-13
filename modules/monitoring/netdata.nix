let
  # aspects/monitoring/netdata.nix - Netdata real-time monitoring for client machines
  module = {
    pkgs,
    ...
  }: {
    services.netdata = {
      enable = true;

      # Active ICMP probe of an external host, so a real internet outage is
      # distinguishable from an idle LAN. Exposed to Prometheus as
      # netdata_ping_host_packet_loss_*. Requires raw ICMP sockets (CAP_NET_RAW),
      # which netdata's plugin wrapper provides.
      configDir."go.d/ping.conf" = pkgs.writeText "ping.conf" ''
        jobs:
          - name: wan
            hosts:
              - 1.1.1.1
      '';
    };

    # Allow access to the web UI from other hosts via Tailscale
    networking.firewall.interfaces.tailscale0.allowedTCPPorts = [19999];
  };
in {
  flake.modules.nixos.netdata = module;
}
