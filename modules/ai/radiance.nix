let
  module = {
    config,
    lib,
    pkgs,
    inputs,
    system,
    ...
  }: let
    cfg = config.services.radiance;
    # radiance-nix labels this build 2.9.0; its radiance-src input is overridden to v2.14.0 in flake.nix.
    radiance = (inputs.radiance-nix.lib.${system}.mkRadiance {inherit pkgs;}).overrideAttrs (_: {
      version = "2.14.0-9de96b5";
    });
    configFile = pkgs.writeText "radiance.yaml" (lib.generators.toYAML {} {
      server = {
        host = "127.0.0.1";
        inherit (cfg) port;
      };
      memory.gpu-headroom-mib = 768;
      models.glimmer = {
        aliases = ["muse-glimmer-1.5"];
        model = cfg.modelFile;
        tp = 1;
        max-num-seqs = 4;
        max-model-len = 200000;
        kv-cache-dtype = "i8";
        num-speculative-tokens = 15;
      };
    });
  in {
    options.services.radiance = {
      enable = lib.mkEnableOption "Radiance LLM inference server (AMD RDNA4)";
      port = lib.mkOption {
        type = lib.types.port;
        default = 18994;
      };
      modelFile = lib.mkOption {
        type = lib.types.str;
        default = "/var/lib/radiance/models/Muse-Glimmer-1.5-30B-IQ4R.rad";
        description = "Danielkgr/Muse-Glimmer-1.5-30B-IQ4R-Radiance; download it by hand.";
      };
    };

    config = {
      # Installed on any host importing this module; the service is opt-in.
      environment.systemPackages = [radiance];

      # Prebuilt Radiance + TheRock SDK, avoids compiling the kernels locally.
      # Note: only matches when nixpkgs equals radiance-nix's lock; with
      # nixpkgs following ours, store paths differ and it builds locally.
      nix.settings = {
        extra-substituters = ["https://cache.ethanwtodd.com"];
        extra-trusted-public-keys = ["e-desktop:35K0AY3HcDOSHVQ/lklmbvmrXjIspM/LYf7yek5lyVA="];
      };

      systemd.services.radiance = lib.mkIf cfg.enable {
        description = "Radiance LLM inference server";
        after = ["network-online.target"];
        wants = ["network-online.target"];
        wantedBy = ["multi-user.target"];
        serviceConfig = {
          ExecStart = "${radiance}/bin/radiance --config ${configFile}";
          DynamicUser = true;
          SupplementaryGroups = ["video" "render"];
          StateDirectory = "radiance";
          CacheDirectory = "radiance";
          WorkingDirectory = "/var/lib/radiance";
          Restart = "on-failure";
          RestartSec = "10s";
        };
      };
    };
  };
in {
  flake.modules.nixos = {
    aiRadiance = module;
    aiServer = module;
  };
}
