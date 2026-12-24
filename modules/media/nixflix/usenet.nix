let
  module = {
    config,
    inputs,
    lib,
    pkgs,
    username,
    ...
  }: {
    nixflix = {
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
    };

    systemd.services = {};

    sops.secrets = {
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
    mediaUsenet = module;
    media = module;
  };
}
