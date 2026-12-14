let
  module =
    # aspects/networking/blocky.nix - Blocky DNS ad-blocking
    {lib, ...}: {
      services.blocky = {
        enable = true;
        settings = {
          ports = {
            dns = 53;
            http = 4000;
          };
          upstreams.groups.default = ["https://1.1.1.1/dns-query"];
          # For initially solving DoH/DoT Requests when no system Resolver is available.
          bootstrapDns = {
            upstream = "https://1.1.1.1/dns-query";
            ips = [
              "1.1.1.1"
              "1.0.0.1"
            ];
          };
          blocking = {
            denylists = {
              ads = ["https://raw.githubusercontent.com/StevenBlack/hosts/master/hosts"];
              youtube = [
                ''
                  *.youtube.com
                  *.youtu.be
                  *.ytimg.com
                  *.googlevideo.com
                  *.youtubeeducation.com
                  *.youtubekids.com
                  *.youtube-nocookie.com

                ''
              ];
              reddit = [
                ''
                  *.reddit.com
                  *.redd.it
                  *.redditmedia.com
                  *.redditstatic.com
                  *.redditspace.com

                ''
              ];
            };
            clientGroupsBlock = {
              # (DISABLED) reddit & youtube removed to disable their blocking.
              # To re-enable, add "reddit" and "youtube" back to these lists.
              default = [
                "ads"
                "reddit"
              ];
              host = [
                "ads"
                "reddit"
              ];
            };
          };

          clientLookup = {
            clients = {
              host = [
                "127.0.0.1"
                "::1"
              ];
            };
          };

          conditional = {
            mapping = {
              "ts.net" = "100.100.100.100";
              "168.192.in-addr.arpa" = "100.100.100.100";
              "100.100.in-addr.arpa" = "100.100.100.100";
            };
          };

          caching = {
            minTime = "5m";
            maxTime = "30m";
            prefetching = true;
          };
        };
      };

      networking = {
        nameservers = lib.mkBefore ["127.0.0.1"];
        firewall = {
          allowedTCPPorts = [53];
          allowedUDPPorts = [53];
        };
      };
    };
in {
  flake.modules.nixos = {
    networkingBlocky = module;
    networking = module;
  };
}
