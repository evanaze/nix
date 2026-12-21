let
  module = {username, ...}: {
    home-manager.users.${username} = {pkgs, ...}: {
      programs.thunderbird = {
        enable = true;
        profiles."Default".isDefault = true;
      };

      accounts.calendar.accounts = {
        "StackMagic" = {
          remote = {
            type = "caldav";
            url = "https://cal.spitz-pickerel.ts.net/evanaze/438EC57C-DD26-4ACA-AA26-FB8DE57BF377/";
            userName = "evanaze";
          };
          thunderbird.enable = true;
        };
        "evanaze@gmail.com" = {
          primary = true;
          remote = {
            type = "caldav";
            url = "https://apidata.googleusercontent.com/caldav/v2/evanaze@gmail.com/events/";
            userName = "evanaze@gmail.com";
          };
          thunderbird.enable = true;
        };
        "evanazzvd@gmail.com" = {
          remote = {
            type = "caldav";
            url = "https://apidata.googleusercontent.com/caldav/v2/evanazzvd@gmail.com/events/";
            userName = "evanazzvd@gmail.com";
          };
          thunderbird.enable = true;
        };
      };

      accounts.email.accounts = {
        "evanaze@gmail.com" = {
          address = "evanaze@gmail.com";
          flavor = "gmail.com";
          primary = true;
          realName = "Evan Azevedo";
          thunderbird.enable = true;
        };
        "evanazzvd@gmail.com" = {
          address = "evanazzvd@gmail.com";
          flavor = "gmail.com";
          realName = "Evan Azevedo";
          thunderbird.enable = true;
        };
        "evan@azevedo.com" = {
          address = "evan@azevedo.com";
          userName = "evan@azevedo.com";
          realName = "Evan Azevedo";
          thunderbird.enable = true;
          imap = {
            host = "mail.hover.com";
            port = 993;
            tls.enable = true;
          };
          smtp = {
            host = "mail.hover.com";
            port = 465;
            tls.enable = true;
          };
        };
        "me@evanazevedo.com" = {
          address = "me@evanazevedo.com";
          userName = "evanazz@icloud.com";
          realName = "Evan Azevedo";
          thunderbird.enable = true;
          imap = {
            host = "imap.mail.me.com";
            port = 993;
            tls.enable = true;
          };
          smtp = {
            host = "smtp.mail.me.com";
            port = 587;
            tls.useStartTls = true;
          };
        };
        "evan@stackmagic.io" = {
          address = "evan@stackmagic.io";
          userName = "evan@stackmagic.io";
          realName = "Evan Azevedo";
          thunderbird.enable = true;
          imap = {
            host = "imap.hostinger.com";
            tls.useStartTls = true;
          };
          smtp = {
            host = "smtp.hostinger.com";
            tls.useStartTls = true;
          };
        };
      };
    };
  };
in {
  flake.modules.nixos = {
    desktopThunderbird = module;
    desktop = module;
  };
}
