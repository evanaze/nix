let
  module = {
    config,
    lib,
    pkgs,
    inputs,
    system,
    ...
  }: let
    # Separate nixpkgs-unstable instance with ROCm enabled, used only for vLLM.
    # Its ROCm torch is in cache.nixos.org; vLLM itself builds locally, so
    # compile kernels for the R9700 (gfx1201) alone.
    rocmPkgs = import inputs.nixpkgs-unstable {
      inherit system;
      config = {
        rocmSupport = true;
        allowUnfree = true;
      };
    };
    vllm =
      (rocmPkgs.python3Packages.vllm.override {gpuTargets = ["gfx1201"];}).overridePythonAttrs
      (old: {
        # xformers is only used for Pixtral, and its ROCm build fails (its mslk
        # dependency wants flydsl, which nixpkgs lacks). Drop it.
        dependencies = builtins.filter (d: (d.pname or "") != "xformers") old.dependencies;
      });

    port = 8725;
    model = "Qwen/Qwen3-VL-Embedding-2B";
    servedName = "qwen3-vl-embedding-2b";
  in {
    config = lib.mkIf (config.networking.hostName == "earth") {
      # Multimodal (text + image + video) embeddings on the R9700, next to
      # Radiance. This replaces the Q8_0 GGUF: vLLM 0.36 moved GGUF loading to
      # an out-of-tree plugin, and that GGUF has no vision tower anyway.
      # OpenAI-compatible: POST /v1/embeddings, with `messages` for images.
      systemd.services.vllm-embedding = {
        description = "vLLM Qwen3-VL-Embedding-2B server (R9700)";
        # The two only fit because Radiance is capped at max-num-seqs = 2
        # (pkgs/radiance/module.nix). Loading both at once can still fail
        # Radiance's arena allocation, so vLLM waits for Radiance to finish
        # loading (~90 s), and restarting Radiance restarts vLLM too (PartOf).
        after = ["network-online.target" "radiance.service"];
        wants = ["network-online.target"];
        partOf = ["radiance.service"];
        wantedBy = ["multi-user.target"];
        # Bounded, so vLLM still starts if Radiance is down or disabled.
        preStart = ''
          for _ in $(seq 100); do
            ${lib.getExe pkgs.curl} -sf -m 5 -o /dev/null \
              http://127.0.0.1:${toString config.services.radiance.port}/v1/models && break
            sleep 3
          done
        '';
        environment = {
          # ROCm only sees AMD GPUs, so the R9700 is device 0 here.
          HIP_VISIBLE_DEVICES = "0";
          HF_HOME = "/var/cache/vllm-embedding/huggingface";
          VLLM_CACHE_ROOT = "/var/cache/vllm-embedding/vllm";
          XDG_CACHE_HOME = "/var/cache/vllm-embedding/xdg";
          TRITON_CACHE_DIR = "/var/cache/vllm-embedding/triton";
          HOME = "/var/lib/vllm-embedding";
          VLLM_NO_USAGE_STATS = "1";
          DO_NOT_TRACK = "1";
        };
        serviceConfig = {
          # Weights (~4.3 GB BF16) download from Hugging Face on first start.
          # --gpu-memory-utilization is a fraction of the whole 32 GB card and
          # must fit in what Radiance leaves free (~7 GB) while leaving some of
          # Radiance's 768 MiB headroom. vLLM refuses to start unless the KV
          # cache holds one full 8192-token request (0.88 GiB): 0.17 ≈ 0.9 GiB.
          # --enforce-eager skips graph capture (saves VRAM and startup time).
          ExecStart = lib.escapeShellArgs [
            "${vllm}/bin/vllm"
            "serve"
            model
            "--served-model-name"
            servedName
            "--runner"
            "pooling"
            "--host"
            "127.0.0.1"
            "--port"
            (toString port)
            "--max-model-len"
            "8192"
            "--gpu-memory-utilization"
            "0.17"
            "--max-num-seqs"
            "16"
            "--enforce-eager"
            # Text + images only. Profiling a dummy 12k-token video segfaults
            # in HIP on the R9700 and would take VRAM from the KV cache.
            "--limit-mm-per-prompt"
            (builtins.toJSON {
              image = 4;
              video = 0;
            })
          ];
          DynamicUser = true;
          SupplementaryGroups = ["video" "render"];
          # NVML can see the RTX 3060, so vLLM detects both CUDA and ROCm and
          # refuses to start. Hide the NVIDIA nodes so NVML init fails and only
          # ROCm is detected; allow just the AMD compute and DRM devices.
          DevicePolicy = "closed";
          DeviceAllow = ["/dev/kfd rw" "char-drm rw"];
          InaccessiblePaths = map (p: "-${p}") [
            "/dev/nvidiactl"
            "/dev/nvidia0"
            "/dev/nvidia-modeset"
            "/dev/nvidia-uvm"
            "/dev/nvidia-uvm-tools"
            "/dev/nvidia-caps"
          ];
          StateDirectory = "vllm-embedding";
          CacheDirectory = "vllm-embedding";
          WorkingDirectory = "/var/lib/vllm-embedding";
          # DynamicUser mounts these noexec, but Triton dlopens the kernels and
          # helpers it JIT-compiles into its cache.
          ExecPaths = ["/var/lib/vllm-embedding" "/var/cache/vllm-embedding"];
          Restart = "on-failure";
          RestartSec = "30s";
          # First start downloads weights and compiles kernels.
          TimeoutStartSec = "15min";
        };
      };
    };
  };
in {
  flake.modules.nixos = {
    aiVllmEmbedding = module;
    aiServer = module;
  };
}
