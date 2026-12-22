{
  flake.modules.nixos.desktop = {
    pkgs,
    username,
    ...
  }: {
    environment.systemPackages = with pkgs; [
      bitwarden-desktop
      brave
      calibre
      discord
      google-chrome
      hunspell
      hunspellDicts.en-us
      inkscape
      jellyfin-desktop
      keymapp
      libreoffice
      picard
      postgresql
      python314
      slack
      spotify
      telegram-desktop
      xclip
      zoom-us
    ];

    home-manager.users.${username} = {pkgs, ...}: {
      home.packages = with pkgs; [
        firefox
        obsidian
      ];
    };
  };
}
