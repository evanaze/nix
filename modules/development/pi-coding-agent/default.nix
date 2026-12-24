let
  module = {
    pkgs,
    username,
    config,
    lib,
    ...
  }: let
    nocodbEnvFile = config.sops.secrets."nocodb/env".path;
    piWithNocodbEnv = pkgs.symlinkJoin {
      inherit (pkgs.pi-coding-agent) meta;
      name = "${lib.getName pkgs.pi-coding-agent}-with-nocodb-env-${lib.getVersion pkgs.pi-coding-agent}";
      paths = [pkgs.pi-coding-agent];
      nativeBuildInputs = [pkgs.makeWrapper];
      postBuild = ''
        wrapProgram $out/bin/pi \
          --run ${lib.escapeShellArg ''
          if [ -f ${lib.escapeShellArg nocodbEnvFile} ]; then
            set -a
            . ${lib.escapeShellArg nocodbEnvFile}
            set +a
          fi

          export NPM_CONFIG_CACHE="$HOME/.cache/pi/npm"
          export npm_config_cache="$NPM_CONFIG_CACHE"
          export npm_config_nodedir=${lib.escapeShellArg (lib.getDev pkgs.nodejs)}
          export npm_config_node_gyp=${lib.escapeShellArg "${pkgs.nodejs}/lib/node_modules/npm/node_modules/node-gyp/bin/node-gyp.js"}
          export npm_config_python=${lib.escapeShellArg (lib.getExe pkgs.python3)}
          export PYTHON="$npm_config_python"
        ''}
      '';
    };
    local-agent-builder-skill = pkgs.fetchFromGitHub {
      name = "local-agent-builder";
      owner = "kyuz0";
      repo = "local-agent-builder";
      rev = "e5b048925acbf9a981ddb28bf61a72a46f60e34a";
      hash = "sha256-CJ2RIO8x5UsqKBG8962EdeQ5BNmCThpgnubI+Y1nQDg=";
    };
  in {
    programs.nix-ld.enable = true;

    sops.secrets."nocodb/env" = {
      owner = username;
      mode = "0400";
    };

    home-manager.users.${username} = {
      programs.pi-coding-agent = {
        enable = true;
        package = piWithNocodbEnv;
        extraPackages = with pkgs; [
          bun
          gcc
          gnumake
          nodejs
          mcp-nixos
          python3
        ];
        settings = {
          defaultProvider = "openrouter";
          defaultModel = "qwen/qwen4-35b-a3b";
          defaultThinkingLevel = "medium";
          enabledModels = [
            # Hosted OpenRouter copy first so it becomes the session default
            "qwen/qwen4-35b-a3b"
            "qwen4-35b-a3b"
            "gemma-4-12b-q4"
            "lfm2.5-8b-balanced"
            "minicpm-v-4.6"
            "ornith-1.5-9b-q6"
            "qwen3.6-bonsai"
          ];
          packages = [
            # "npm:pi-mcp-adapter"
            "npm:pi-zentui"
            "npm:@juicesharp/rpiv-ask-user-question"
            "npm:@juicesharp/rpiv-todo"
            "npm:@juicesharp/rpiv-web-tools"
            "npm:@plannotator/pi-extension"
          ];
          skills = [
            "${local-agent-builder-skill}/skills"
          ];
        };
        models = {
          providers = {
            "openrouter" = {
              models = [
                {
                  id = "qwen/qwen4-35b-a3b";
                  name = "Qwen4 35B A3B";
                  contextWindow = 1048576;
                  reasoning = true;
                }
              ];
            };
            "llama-local" = {
              api = "openai-completions";
              apiKey = "none";
              baseUrl = "https://llm.spitz-pickerel.ts.net/v1";
              compat = {
                supportsDeveloperRole = false;
                supportsReasoningEffort = false;
              };
              models = [
                {
                  id = "qwen4-35b-a3b";
                  name = "Qwen4 35B A3B Q3";
                  contextWindow = 128000;
                  maxTokens = 8192;
                }
                {
                  id = "gemma-4-12b-q4";
                  name = "Gemma 4 12B Q4";
                  contextWindow = 128000;
                  maxTokens = 8192;
                }
                {
                  id = "lfm2.5-8b-balanced";
                  name = "LFM 2.5 8B Balanced";
                  contextWindow = 128000;
                  maxTokens = 8192;
                }
                {
                  id = "minicpm-v-4.6";
                  name = "MiniCPM-V 4.6";
                  contextWindow = 8192;
                  maxTokens = 4096;
                }
                {
                  id = "ornith-1.5-9b-q6";
                  name = "Ornith 1.5 9B Q6_K";
                  reasoning = true;
                  contextWindow = 128000;
                  maxTokens = 8192;
                }
                {
                  id = "qwen3.6-bonsai";
                  name = "Qwen 3.6 Ternary Bonsai 27B";
                  contextWindow = 128000;
                  maxTokens = 8192;
                }
              ];
            };
          };
        };
      };

      home.file.".pi/IDENTITY.md".text = ''
        # Identity

        ## Name
        Evan

        ## Communication Preferences
        - Address me by name
        - Be direct and concise
        - Use clear, actionable language

        ## Coding Preferences
        - **Test-first**: Write tests before implementation
        - **Clean code**: Prefer minimal, readable solutions
        - **Structure**: Clear organization with good separation of concerns
        - **Documentation**: Only include comments for complex logic

        ## Work Style
        - Value efficiency and correctness
        - Prefer working in small, testable increments
        - Like clear feedback loops
      '';
    };
  };
in {
  flake.modules.nixos = {
    developmentPiAgent = module;
    development = module;
  };
}
