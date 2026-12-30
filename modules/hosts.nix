{inputs, ...}: let
  username = "evanaze";

  mkHost = {
    system,
    hostname,
    stateVersion,
    homeStateVersion ? "23.11",
    modules,
    extraModules ? [],
    homeModules ? [],
  }:
    inputs.nixpkgs.lib.nixosSystem {
      inherit system;
      modules =
        [
          {
            _module.args = {
              inherit
                inputs
                username
                hostname
                system
                ;
            };

            networking.hostName = hostname;
            system.stateVersion = stateVersion;
          }

          inputs.home-manager.nixosModules.home-manager
          {
            home-manager.backupFileExtension = "backup";
            home-manager.overwriteBackup = true;
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.users.${username} = {
              imports =
                [
                  {
                    home.stateVersion = homeStateVersion;
                    programs.home-manager.enable = true;
                  }
                ]
                ++ homeModules;
            };
          }

          inputs.sops-nix.nixosModules.sops
        ]
        ++ modules
        ++ extraModules;
    };
in {
  flake.nixosConfigurations = {
    earth = mkHost {
      system = "x86_64-linux";
      hostname = "earth";
      stateVersion = "23.11";
      homeStateVersion = "23.11";
      modules = with inputs.self.modules.nixos; [
        aiServer
        backupNutClient
        backupSyncthing
        businessDuckdbClient
        core
        desktop
        development
        gaming
        hardware
        hardwareNvidia
        hardwareEarth
        monitoring
        tools
      ];
      extraModules = [
        inputs.nixos-hardware.nixosModules.common-pc
        inputs.nixos-hardware.nixosModules.common-pc-ssd
        inputs.nixos-hardware.nixosModules.common-cpu-intel-cpu-only
        inputs.slippi.nixosModules.default
      ];
      homeModules = [
        inputs.slippi.homeManagerModules.default
      ];
    };

    mars = mkHost {
      system = "x86_64-linux";
      hostname = "mars";
      stateVersion = "25.05";
      homeStateVersion = "23.11";
      modules = with inputs.self.modules.nixos; [
        backupSyncthing
        businessDuckdbClient
        core
        desktop
        development
        gamingSteam
        hardware
        hardwareMars
        hardwareUsbTethering
        networkingVpn
        monitoring
        tools
      ];
      extraModules = [
        inputs.nixos-hardware.nixosModules.framework-13-7040-amd
        {hardware.kyocera-kyodialog.enable = true;}
      ];
    };

    jupiter = mkHost {
      system = "x86_64-linux";
      hostname = "jupiter";
      stateVersion = "25.11";
      homeStateVersion = "23.11";
      modules = with inputs.self.modules.nixos; [
        backup
        blackboxExporter
        business
        core
        coreFlakeUpdate
        corePrivateGit
        development
        hardware
        hardwareJupiter
        hardwareJupiterLlamaModels
        media
        monitoring
        prometheus
        prometheusAlertmanager
        monitoringNtfy
        smartctlExporter
        networking
        services
        servicesOpenface
        servicesPaseo
        tools
      ];
      # Enable the OpenFace seeding stack on this NAS: 500GB community
      # auto-seeder (payload on the dedicated eye/ai/seeder ZFS dataset) plus
      # zero-copy cross-seeding of the llama-models export.
      extraModules = [
        {
          services.openface.seeder.enable = true;
          services.openface.crossSeed.enable = true;
        }
        # Upstream mismatch on nixos-26.11: prowlarr 3.2.1's global.json pins
        # .NET SDK 10.0.405, but this branch only ships 10.0.404, so restore
        # fails with "A compatible .NET SDK was not found". Use the matching
        # SDK from nixpkgs-unstable until the stable branch catches up.
        {
          nixpkgs.overlays = [
            (final: prev: {
              prowlarr = let
                sdkVersion = prev.lib.getVersion prev.dotnet-sdk_10;
              in
                prev.prowlarr.overrideAttrs (_old: {
                  postPatch =
                    (_old.postPatch or "")
                    + ''
                      cat > global.json <<EOF
                      {
                        "sdk": {
                          "version": "${sdkVersion}",
                          "rollForward": "latestFeature"
                        }
                      }
                      EOF
                    '';
                });
            })
          ];
        }
        inputs.hermes-agent.nixosModules.default
        inputs.hermes-webui.nixosModules.default
        inputs.nixflix.nixosModules.default
        inputs.paseo.nixosModules.default
      ];
    };
  };
}
