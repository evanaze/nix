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
          defaultProvider = "llama-local";
          defaultModel = "glimmer";
          defaultThinkingLevel = "medium";
          enabledModels = [
            "glimmer"
            # Hosted fallback
            "qwen/qwen4-35b-a3b"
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
                # Radiance accepts reasoning_effort (none..xhigh) for glimmer.
                supportsReasoningEffort = true;
              };
              models = [
                {
                  # Served by Radiance on the R9700 (modules/ai/radiance.nix).
                  id = "glimmer";
                  name = "Muse Glimmer 1.5 30B";
                  reasoning = true;
                  contextWindow = 200000;
                  maxTokens = 16384;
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
