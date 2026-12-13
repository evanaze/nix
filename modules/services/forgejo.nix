let
  module = {
    config,
    lib,
    pkgs,
    ...
  }: let
    forgejoPort = 5010;
    caddyPort = 5011;
    domain = "git.spitz-pickerel.ts.net";
    adminUser = "evanaze";
  in {
    sops.secrets."forgejo/admin-password".owner = "forgejo";

    services.forgejo = {
      enable = true;
      database.type = "postgres";
      lfs.enable = false;
      settings = {
        server = {
          DOMAIN = domain;
          ROOT_URL = "https://${domain}/";
          HTTP_ADDR = "127.0.0.1";
          HTTP_PORT = forgejoPort;
        };
        service.DISABLE_REGISTRATION = true;
        actions.ENABLED = true;
      };
    };

    # Declaratively ensure the admin user always exists (NixOS wiki pattern).
    systemd.services.forgejo.preStart = let
      adminCmd = "${lib.getExe config.services.forgejo.package} admin user";
      pwd = config.sops.secrets."forgejo/admin-password";
    in ''
      ${adminCmd} create --admin --email "${adminUser}@localhost" --username ${adminUser} --password "$(tr -d '\n' < ${pwd.path})" || true
      ## uncomment this line to change the admin user's password from sops
      # ${adminCmd} change-password --username ${adminUser} --password "$(tr -d '\n' < ${pwd.path})" || true
    '';

    services.caddy.virtualHosts."http://:${toString caddyPort}" = {
      extraConfig = ''
        reverse_proxy localhost:${toString forgejoPort} {
          header_up X-Forwarded-Proto https
          header_up X-Forwarded-For {remote_host}
          header_up X-Forwarded-Host {host}
        }
      '';
    };

    systemd.services.forgejo-tsserve = {
      after = [
        "tailscaled-autoconnect.service"
        "tailscaled.service"
        "forgejo.service"
      ];
      wants = [
        "tailscaled-autoconnect.service"
        "tailscaled.service"
        "forgejo.service"
      ];
      wantedBy = ["multi-user.target"];
      description = "Using Tailscale Serve to publish Forgejo";
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        Restart = "on-failure";
        RestartSec = "10s";
      };
      script = ''
        ${lib.getExe pkgs.tailscale} serve --service=svc:git --https=443 http://127.0.0.1:${toString caddyPort}
      '';
    };
  };
in {
  flake.modules.nixos = {
    servicesForgejo = module;
    services = module;
  };
}
