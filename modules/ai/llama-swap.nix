let
  module = {
    lib,
    pkgs,
    inputs,
    ...
  }: let
    # llama.cpp latest release, as packaged by nixpkgs-unstable (which tracks
    # upstream releases closely). Built with CUDA (RTX 3060) and Vulkan
    # (R9700) backends; see the device pinning in the service environment.
    llama-cpp = let
      pkgsUnstable = import inputs.nixpkgs-unstable {
        inherit (pkgs.stdenv.hostPlatform) system;
        config.allowUnfree = true;
      };
    in
      pkgsUnstable.llama-cpp.override {
        cudaSupport = true;
        vulkanSupport = true;
      };
    llama-server = lib.getExe' llama-cpp "llama-server";
    systemd-inhibit = lib.getExe' pkgs.systemd "systemd-inhibit";
    source-model-dir = "/mnt/jupiter-llama-models";
    staging-root = "/var/tmp/llama-cpp";
    # Local dir for the Qwen4 split GGUF: shard 2 (per-layer/n-gram embedding table)
    # lives on NVMe; shard 1 and the mmproj are symlinks to the NAS.
    qwen4-local-dir = "/var/lib/llama-models/qwen4";

    stage-helper = ''
      set -euo pipefail

      STAGE_ROOT="${staging-root}"
      STAGE_DIR=""

      log_msg() {
        /run/current-system/sw/bin/logger -t llama-swap-launch "$*" || true
        echo "$*"
      }

      cleanup() {
        if [ -n "$STAGE_DIR" ] && [ -d "$STAGE_DIR" ]; then
          /run/current-system/sw/bin/rm -rf -- "$STAGE_DIR"
        fi
      }
      trap cleanup EXIT INT TERM HUP QUIT

      /run/current-system/sw/bin/mkdir -p "$STAGE_ROOT"
      STAGE_DIR="$(/run/current-system/sw/bin/mktemp -d "$STAGE_ROOT"/llama-swap-launch.XXXXXXXX)"
      log_msg "[llama-swap] prepared staging directory $STAGE_DIR"

      run_llama_server() {
        local port="$1"
        shift

        if [ -z "$port" ]; then
          log_msg "llama-swap: missing PORT for launch"
          exit 1
        fi

        local log_file="$STAGE_DIR/.llama-server.$port.log"
        log_msg "[llama-swap] launching on $(/run/current-system/sw/bin/date '+%Y-%m-%dT%H:%M:%S%:z')"
        log_msg "[llama-swap] stage=$STAGE_DIR port=$port"
        command=""
        for arg in "$@"; do
          command="$command $(printf '%q' "$arg")"
        done
        log_msg "[llama-swap] command:$command"

        if "${systemd-inhibit}" \
          --what=sleep \
          --mode=block \
          --why="llama-swap model on port $port is loaded" \
          "$@" >"$log_file" 2>&1; then
          return 0
        else
          local status=$?
          log_msg "[llama-swap] upstream command exited with status $status"
          /run/current-system/sw/bin/tail -n 200 "$log_file" >&2 || true
          return "$status"
        fi
      }
    '';

    mk-launch-script = name: script-body:
      pkgs.writeShellScript "llama-swap-${name}" ''
        ${stage-helper}

        PORT="''${1:-}"

        ${script-body}
      '';

    launchScriptQwenBonsai = mk-launch-script "qwen3.6-bonsai" ''
      run_llama_server "$PORT" \
        "${llama-server}" \
        -m "${source-model-dir}/Ternary-Bonsai-27B-dspark-bf16.gguf" \
        --ctx-size 128000 \
        --fit on --fit-target 1536 --fit-ctx 128000 \
        -ctk q8_0 -ctv q8_0 \
        --flash-attn on \
        --parallel 1 \
        --batch-size 512 --ubatch-size 256 \
        --threads 10 --threads-batch 12 \
        --temp 0.7 \
        --top-p 0.95 \
        --top-k 20 \
        --min-p 0.0 \
        --threads 10 --threads-batch 12 \
        --batch-size 512 --ubatch-size 256 \
        --presence-penalty 0.0 \
        --repeat-penalty 1.0 \
        --jinja \
        --cache-reuse 256 \
        --port "$PORT"
    '';

    launchScriptQwen435B = mk-launch-script "qwen4-35b-a3b" ''
      run_llama_server "$PORT" \
        "${llama-server}" \
        -m "${qwen4-local-dir}/Qwen4-35B-A3B-Uncensored-AD-IQ3_S-00001-of-00002.gguf" \
        --mmproj "${qwen4-local-dir}/mmproj-F16.gguf" \
        --spec-type draft-mtp --spec-draft-n-max 2 \
        --fit on --fit-target 1024 --fit-ctx 32768 \
        --flash-attn on \
        --parallel 1 \
        --ctx-size 32768 \
        -ctk q8_0 -ctv q8_0 \
        --threads 12 --threads-batch 16 \
        --temp 1.0 \
        --top-p 0.95 \
        --top-k 20 \
        --min-p 0.0 \
        --jinja \
        --chat-template-kwargs '{"preserve_thinking": true}' \
        --port "$PORT"
    '';

    launchScriptGemma = mk-launch-script "gemma-4-12b-q4" ''
      run_llama_server "$PORT" \
        "${llama-server}" \
        -m "${source-model-dir}/gemma-4/gemma-4-12b-it-UD-Q4_K_XL.gguf" \
        --spec-draft-model "${source-model-dir}/gemma-4/mtp-gemma-4-12B-it.gguf" \
        --mmproj "${source-model-dir}/gemma-4/gemma-4-mmproj-F16.gguf" \
        --spec-type draft-mtp \
        --spec-draft-n-max 3 \
        --flash-attn on \
        --fit on --fit-target 1536 --fit-ctx 128000 \
        --parallel 1 \
        --ctx-size 128000 \
        -ctk q8_0 -ctv q8_0 \
        --temp 1.0 \
        --top-p 0.95 \
        --top-k 64 \
        --threads 10 --threads-batch 12 \
        --batch-size 512 --ubatch-size 256 \
        --jinja \
        --chat-template-kwargs '{"preserve_thinking": true}' \
        --port "$PORT"
    '';

    launchScriptInkling = mk-launch-script "inkling-2-mini-q2" ''
      run_llama_server "$PORT" \
        "${llama-server}" \
        -m "${source-model-dir}/inkling-2/Inkling-2-Mini-UD-Q2_K_XL.gguf" \
        --mmproj inkling-2/mmproj-F16.gguf \
        --model-draft inkling-2/dspark-Inkling-2-Mini-Q8_0.gguf \
        --spec-type draft-dspark --spec-draft-n-max 2 --n-gpu-layers-draft 99 \
        --flash-attn on \
        --fit on --fit-target 1536 --fit-ctx 128000 \
        --parallel 1 \
        --ctx-size 128000 \
        -ctk q8_0 -ctv q8_0 \
        --temp 1.0 \
        --top-p 1.0 \
        --top-k 0 \
        --min-p 0.0 \
        --threads 10 --threads-batch 12 \
        --batch-size 512 --ubatch-size 256 \
        --jinja \
        --chat-template-kwargs '{"preserve_thinking": true}' \
        --port "$PORT"
    '';

    launchScriptGemmaUnsensored = mk-launch-script "gemma-4-12b-q4-us" ''
      run_llama_server "$PORT" \
        "${llama-server}" \
        -m "${source-model-dir}/gemma-4/Gemma4-12B-QAT-Uncensored-HauhauCS-Balanced-Q4_K_M.gguf" \
        --spec-draft-model "${source-model-dir}/gemma-4/gemma-4-mmproj-F16.gguf" \
        --spec-type draft-mtp \
        --spec-draft-n-max 3 \
        --flash-attn on \
        --fit on --fit-target 1536 --fit-ctx 128000 \
        --parallel 1 \
        --ctx-size 128000 \
        -ctk q8_0 -ctv q8_0 \
        --temp 1.0 \
        --top-p 0.95 \
        --top-k 64 \
        --threads 10 --threads-batch 12 \
        --batch-size 512 --ubatch-size 256 \
        --jinja \
        --chat-template-kwargs '{"preserve_thinking": true}' \
        --port "$PORT"
    '';

    launchScriptOrnithQ6 = mk-launch-script "ornith-1.5-9b-q6" ''
      run_llama_server "$PORT" \
        "${llama-server}" \
        -m "${source-model-dir}/ornith-1.5-9b-Q6_K.gguf" \
        --reasoning-format deepseek \
        --flash-attn on \
        --fit on --fit-target 1536 --fit-ctx 128000 \
        --parallel 1 \
        --ctx-size 128000 \
        -ctk q8_0 -ctv q8_0 \
        --temp 0.6 \
        --top-p 0.95 \
        --top-k 20 \
        --threads 10 --threads-batch 12 \
        --batch-size 512 --ubatch-size 256 \
        --jinja \
        --port "$PORT"
    '';

    launchScriptLfmBalanced = mk-launch-script "lfm2.5-8b-balanced" ''
      run_llama_server "$PORT" \
        "${llama-server}" \
        -m "${source-model-dir}/LFM2.5-8B-A1B-APEX-I-Balanced.gguf" \
        --flash-attn on \
        --fit on --fit-target 1536 --fit-ctx 128000 \
        --parallel 1 \
        --ctx-size 128000 \
        -ctk q8_0 -ctv q8_0 \
        --threads 10 --threads-batch 12 \
        --batch-size 512 --ubatch-size 256 \
        --jinja \
        --port "$PORT"
    '';

    launchScriptMiniCPM = mk-launch-script "minicpm-v-4.6" ''
      run_llama_server "$PORT" \
        "${llama-server}" \
        -m "${source-model-dir}/MiniCPM-V-4_6-F16.gguf" \
        --mmproj "${source-model-dir}/mmproj-MiniCPM-V-4_6-F16.gguf" \
        --ctx-size 8192 --temp 0.7 --top-p 0.8 --top-k 100 --repeat-penalty 1.05 \
        --reasoning off \
        --port "$PORT"
    '';

    launchScriptPaddleOcr = mk-launch-script "paddleocr-vl-1.8" ''
      run_llama_server "$PORT" \
        "${llama-server}" \
        -m "${source-model-dir}/paddleocr/PaddleOCR-VL-1.8-GGUF.gguf" \
        --mmproj "${source-model-dir}/paddleocr/PaddleOCR-VL-1.8-GGUF-mmproj.gguf" \
        --alias "PaddleOCR-VL-1.8-0.9B" \
        --n-gpu-layers 99 \
        --flash-attn on \
        --ctx-size 16384 \
        --parallel 4 \
        --host 127.0.0.1 \
        --port "$PORT"
    '';

    # Embeddings for the RSS -> FalkorDB pipeline. Runs on the R9700 next to
    # Radiance, keeping the 3060 free for games. Qwen3-Embedding uses last-token
    # pooling; llama.cpp appends <|endoftext|> itself. Queries need an
    # "Instruct: ...\nQuery: ..." prefix, documents don't. 8k ctx in a single
    # ubatch because llama.cpp embeds each input in one pass.
    launchScriptQwen3Embedding4B = mk-launch-script "qwen3-embedding-4b" ''
      run_llama_server "$PORT" \
        "${llama-server}" \
        -m "${source-model-dir}/qwen3-embedding/Qwen3-Embedding-4B-Q8_0.gguf" \
        --device Vulkan0 \
        --embedding \
        --pooling last \
        --n-gpu-layers 99 \
        --flash-attn on \
        --ctx-size 8192 \
        --batch-size 8192 --ubatch-size 8192 \
        --parallel 1 \
        --port "$PORT"
    '';
  in {
    services.llama-swap = {
      enable = true;
      port = 8724;
      settings = {
        # Global only: per-model healthCheckTimeout is ignored by llama-swap.
        # Cold loads of the NAS-backed models can exceed the 120s default.
        healthCheckTimeout = 900;
        # The embedding model lives on a different GPU from the chat models,
        # so it must not swap with them: loading it leaves the chat model
        # running, and loading a chat model leaves it running (until its ttl).
        routing.router = {
          use = "group";
          settings.groups.embeddings = {
            swap = false;
            exclusive = false;
            persistent = true;
            members = ["qwen3-embedding-4b"];
          };
        };
        models = {
          "qwen3.6-bonsai" = {
            cmd = "${launchScriptQwenBonsai} ${"$"}{PORT}";
            healthCheckTimeout = 900;
          };
          "inkling-2-mini-q2" = {
            cmd = "${launchScriptInkling} ${"$"}{PORT}";
            healthCheckTimeout = 600;
          };
          "gemma-4-12b-q4" = {
            cmd = "${launchScriptGemma} ${"$"}{PORT}";
            healthCheckTimeout = 600;
          };
          "gemma-4-12b-q4-us" = {
            cmd = "${launchScriptGemmaUnsensored} ${"$"}{PORT}";
            healthCheckTimeout = 600;
          };
          "lfm2.5-8b-balanced" = {
            cmd = "${launchScriptLfmBalanced} ${"$"}{PORT}";
            healthCheckTimeout = 600;
          };
          "minicpm-v-4.6" = {
            cmd = "${launchScriptMiniCPM} ${"$"}{PORT}";
            healthCheckTimeout = 600;
          };
          "paddleocr-vl-1.8" = {
            cmd = "${launchScriptPaddleOcr} ${"$"}{PORT}";
            aliases = ["PaddleOCR-VL-1.8-0.9B"];
            concurrencyLimit = 200;
            healthCheckTimeout = 600;
          };
          "ornith-1.5-9b-q6" = {
            cmd = "${launchScriptOrnithQ6} ${"$"}{PORT}";
            healthCheckTimeout = 600;
          };
          "qwen4-35b-a3b" = {
            cmd = "${launchScriptQwen435B} ${"$"}{PORT}";
            healthCheckTimeout = 600;
          };
          "qwen3-embedding-4b" = {
            cmd = "${launchScriptQwen3Embedding4B} ${"$"}{PORT}";
            # Free the R9700 VRAM once an ingest run goes quiet.
            ttl = 300;
          };
        };
      };
    };

    security.polkit.extraConfig = ''
      polkit.addRule(function(action, subject) {
        if (
          action.id === "org.freedesktop.login1.inhibit-block-sleep" &&
          subject.system_unit === "llama-swap.service"
        ) {
          return polkit.Result.YES;
        }
      });
    '';

    systemd.services.llama-swap.serviceConfig = {
      MemoryDenyWriteExecute = lib.mkForce false;
      ProtectSystem = lib.mkForce "full";
      # The model path is a systemd automount; keep the service in the host mount namespace.
      PrivateTmp = lib.mkForce false;
      PrivateMounts = lib.mkForce false;
      StateDirectory = "llama-cpp";
    };

    systemd.services.llama-swap.environment = {
      # Vulkan device 0 is the RTX 3060 (already served by CUDA); expose only
      # the R9700 (device 1), so it shows up to llama.cpp as Vulkan0.
      GGML_VK_VISIBLE_DEVICES = "1";
      # Default every model to the 3060 so `--fit` never spills onto the R9700
      # that Radiance uses. Pass `--device Vulkan0` to target the R9700.
      LLAMA_ARG_DEVICE = "CUDA0";
    };

    systemd.tmpfiles.rules = [
      "d ${staging-root} 1777 root root -"
      "d /var/lib/llama-models 0755 evanaze users -"
    ];

    systemd.services.llama-swap-stale-cleanup = {
      description = "Prune stale llama-swap staging directories under ${staging-root}";
      after = ["local-fs.target"];
      before = ["llama-swap.service"];
      wantedBy = ["multi-user.target"];
      serviceConfig = {
        Type = "oneshot";
        User = "root";
      };
      script = ''
        set -euo pipefail

        STAGE_ROOT="${staging-root}"
        /run/current-system/sw/bin/mkdir -p "$STAGE_ROOT"

        for d in "$STAGE_ROOT"/llama-swap-launch.*; do
          if [ -d "$d" ]; then
            /run/current-system/sw/bin/rm -rf -- "$d"
          fi
        done
      '';
    };
  };
in {
  flake.modules.nixos = {
    aiLlamaSwap = module;
    aiServer = module;
  };
}
