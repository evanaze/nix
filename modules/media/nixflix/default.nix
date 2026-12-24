let
  module = {
    config,
    inputs,
    lib,
    pkgs,
    username,
    ...
  }: let
    inherit (import ./_ports.nix) ports caddyPorts;
  in {
    # hardware.graphics = {
    #   enable = true;
    #   extraPackages = with pkgs; [
    #     rocmPackages.clr.icd
    #     libva-utils
    #   ];
    # };

    systemd.services.nixflix-setup-dirs.script = lib.mkForce ''
      ${pkgs.systemd}/bin/systemd-tmpfiles --create \
        /etc/tmpfiles.d/10-nixflix.conf \
        /etc/tmpfiles.d/10-jellyfin.conf \
        /etc/tmpfiles.d/10-lidarr.conf \
        /etc/tmpfiles.d/10-prowlarr.conf \
        /etc/tmpfiles.d/10-radarr.conf \
        /etc/tmpfiles.d/10-seerr.conf \
        /etc/tmpfiles.d/10-sonarr.conf
    '';

    nixflix = {
      enable = true;
      mediaDir = "/mnt/eye/media";
      stateDir = "/mnt/eye/media/.state";
      mediaUsers = [username];

      theme = {
        enable = true;
        name = "overseerr";
      };

      vpn = {
        enable = true;
        wgConfFile = config.sops.secrets."wireguard/conf".path;
        allowedIngress = ["192.168.1.0/24"];
      };
    };

    sops.secrets."wireguard/conf" = {};

    services.caddy.virtualHosts = builtins.listToAttrs (
      map (name: {
        name = "http://:${toString caddyPorts.${name}}";
        value = {
          extraConfig = ''
            reverse_proxy localhost:${toString ports.${name}} {
              header_up X-Forwarded-Proto https
              header_up X-Forwarded-For {remote_host}
              header_up X-Forwarded-Host {hostport}
            }
          '';
        };
      }) (builtins.attrNames caddyPorts)
    );
  };
in {
  flake.modules.nixos = {
    mediaNixflix = module;
    media = module;
  };
}
