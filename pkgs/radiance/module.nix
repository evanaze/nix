{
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
    # src already comes from the overridden radiance-src flake input; only the label is stale.
    __intentionallyOverridingVersion = true;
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
      # 2 full 128k sessions (1.76 GiB KV) instead of 4 (3.52 GiB), leaving
      # room on the R9700 for vllm-embedding (modules/ai/vllm-embedding.nix).
      max-num-seqs = 2;
      max-model-len = 128000;
      kv-cache-dtype = "i8";
      # DFlash2 needs draft+1 to be a power of two: 1, 3, 7 or 15.
      # 15 benchmarked fastest for both prose (67 vs 52 tok/s at 7) and code (291 vs 187).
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
      default = "/mnt/jupiter-llama-models/muse-glimmer-1.5/Muse-Glimmer-1.5-30B-IQ4R.rad";
      description = "Danielkgr/Muse-Glimmer-1.5-30B-IQ4R-Radiance";
    };
  };

  config = {
    environment.systemPackages = [radiance];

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
        # Let radiance mlock its pinned host buffers (token embedding, checkpoint
        # slots) so they can't be swapped; default 8 MiB limit triggers warnings.
        LimitMEMLOCK = "infinity";
        RequiresMountsFor = ["/mnt/jupiter-llama-models"];
      };
    };

    systemd.services.llm-tsserve = lib.mkIf cfg.enable {
      after = [
        "tailscaled-autoconnect.service"
        "radiance.service"
      ];
      wants = [
        "tailscaled-autoconnect.service"
        "radiance.service"
      ];
      wantedBy = ["multi-user.target"];
      description = "Using Tailscale Serve to publish Radiance";
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        Restart = "on-failure";
        RestartSec = "10s";
      };
      script = ''
        ${lib.getExe pkgs.tailscale} serve --service=svc:llm --https=443 ${toString cfg.port}
      '';
    };
  };
}
