# Shared port tables for the nixflix module split.
# The leading underscore keeps this file out of import-tree's module scan;
# it is only ever imported explicitly.
{
  ports = {
    sonarr = 8989;
    "sonarr-anime" = 8990;
    radarr = 7878;
    lidarr = 8686;
    prowlarr = 9696;
    qbittorrent = 8282;
    sabnzbd = 8080;
    jellyfin = 8096;
    seerr = 5055;
    navidrome = 4533;
  };
  caddyPorts = {
    sonarr = 8300;
    "sonarr-anime" = 8301;
    radarr = 8302;
    lidarr = 8303;
    prowlarr = 8304;
    sabnzbd = 8305;
    jellyfin = 8307;
    seerr = 8308;
  };
}
