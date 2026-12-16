let
  module = {
    config,
    lib,
    pkgs,
    ...
  }: let
    paseoPort = 6767;
  in {
    services.paseo = {
      enable = true;
      openFirewall = false;
      listenAddress = "127.0.0.1";
      port = paseoPort;
      # No relay: the self-hosted web UI is served by the daemon itself and
      # reached directly over Tailscale Serve (per https://paseo.sh/docs/web-ui).
      # relay.mode = "remote" would make the daemon try to connect *to* a relay
      # server at relay.host (which this host is not) and makes the UI connect
      # via that host instead of same-origin/localhost.
      relay.enable = false;
      hostnames = [".spitz-pickerel.ts.net"];
      settings = {
        features.webUi.enabled = true;
        agents.providers.pi = {
          command = ["${pkgs.pi-coding-agent}/bin/pi"];
        };
      };
    };

    # Tailscale Serve publishes Paseo inside the tailnet, forwarding straight
    # to the daemon (TLS + WebSocket upgrade + X-Forwarded-Proto handled by
    # tailscaled), so no reverse proxy is needed in between.
    systemd.services.paseo-tsserve = {
      after = [
        "tailscaled-autoconnect.service"
        "tailscaled.service"
        "paseo.service"
      ];
      wants = [
        "tailscaled-autoconnect.service"
        "tailscaled.service"
        "paseo.service"
      ];
      wantedBy = ["multi-user.target"];
      description = "Using Tailscale Serve to publish Paseo";
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        Restart = "on-failure";
        RestartSec = "10s";
      };
      script = ''
        ${lib.getExe pkgs.tailscale} serve --service=svc:paseo --https=443 http://127.0.0.1:${toString paseoPort}
      '';
    };
  };
in {
  flake.modules.nixos = {
    servicesPaseo = module;
    # services = module;
  };
}
