let
  module =
    # aspects/shell/zsh.nix - Combined system and home-manager zsh configuration
    {
      config,
      pkgs,
      username,
      hostname,
      ...
    }: {
      # System-level zsh configuration
      programs.zsh.enable = true;
      users.defaultUserShell = pkgs.zsh;

      # System packages needed for zsh functionality
      environment.systemPackages = with pkgs; [
        bat
        doppler
        eza
        fd
        fzf
        gh
        jq
        pass
        pure-prompt
        ripgrep
        yq
        zoxide
        zsh-fast-syntax-highlighting
      ];

      # Home-Manager Configuration
      home-manager.users.${username} = {
        programs = {
          zsh = {
            enable = true;
            autosuggestion.enable = true;
            syntaxHighlighting.enable = true;
            enableCompletion = true;
            history.size = 10000;

            initContent = ''
              export OPENROUTER_API_KEY="$(cat ${config.sops.secrets.openrouter-api-key.path})"

              function epush() {
                  git add .
                  git commit -m "$*"
                  git pull
                  git push
              }

              function ebranch() {
                  bname="$1"
                  git checkout main
                  git pull
                  git checkout -b $bname
                  git push -u origin $bname
              }

              function dbranch() {
                  bname=$(git rev-parse --abbrev-ref HEAD)
                  git checkout main
                  git pull
                  git branch -D $bname
              }

              function ggufdl() {
                  local source_path="$1"
                  if [ -z "$source_path" ]; then
                      print -u2 "usage: ggufdl owner/repo/file.gguf"
                      return 1
                  fi

                  dfget --output "''${source_path##*/}" "gguf://$source_path"
              }

              autoload -U promptinit; promptinit

              # Style Prompt
              zstyle :prompt:pure:prompt color red
              zstyle :prompt:pure:git:branch color green
              zstyle :prompt:pure:virtualenv color yellow

              prompt pure
            '';

            shellAliases = {
              dka = "docker container kill $(docker ps -q)}";
              econf = "pushd $HOME/.config/nix && nvim .";
              findpi = "arp -na | grep -i 2c:cf:67";
              gconflicts = "git diff --name-only --diff-filter=U --relative";
              gsminit = "git submodule update --init --recursive";
              gsmupd = "git submodule update --remote --recursive";
              ll = "ls -al";
              cd = "z";
              n = "nvim";
              t = "tree -L 2";
              jls = "journalctl -l --no-pager -n 50 -u $1";
              dup = "devenv up";
              ducklake = "$HOME/.local/bin/ducklake";
              aic = "nono run --profile pi --allow-cwd -- pi";
              pgconn = "psql -h pg.spitz-pickerel.ts.net -p 5432 -U postgres";
              showsvcs = "systemctl --type=service --state=running";
              sshpi = "tailscale ssh evanaze@europa.spitz-pickerel.ts.net";
              sshdt = "tailscale ssh evanaze@earth.spitz-pickerel.ts.net";
              sshlt = "tailscale ssh evanaze@mars.spitz-pickerel.ts.net";
              sshnas = "tailscale ssh evanaze@jupiter.spitz-pickerel.ts.net";
              nixfix = "hostname | pi \"Fix any NixOS build issues on this host (hostname is read from stdin). The build command is: nh os switch ~/.config/nix. Afterwards, run nix flake check, but only for this host's build.\"";
              update = "pushd $HOME/.config/nix && git pull && nix flake update && epush updating flake inputs && popd";
              unpack = "fd . $1/ -x mv {} .";
              npush = "pushd $HOME/.config/nix && epush $@ && popd";
              rebuild = "nh os switch $HOME/.config/nix && nclean";
              nclean = "nh clean all --keep-since 7d --keep 3";
            };
          };

          zoxide = {
            enable = true;
            enableZshIntegration = true;
          };
        };
      };
    };
in {
  flake.modules.nixos = {
    developmentZsh = module;
    development = module;
  };
}
