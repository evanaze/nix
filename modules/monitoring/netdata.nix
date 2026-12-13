let
  # aspects/monitoring/netdata.nix - Netdata real-time monitoring for client machines
  module = {...}: {
    services.netdata = {
      enable = true;
    };

    # Allow access to the web UI from other hosts via Tailscale
    networking.firewall.interfaces.tailscale0.allowedTCPPorts = [19999];
  };
in {
  flake.modules.nixos.netdata = module;
}
