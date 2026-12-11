let
  module = {
    inputs,
    lib,
    pkgs,
    username,
    ...
  }: {
    users.users.hermes.extraGroups = [username];

    system.activationScripts.hermesWorkspaceAcl = {
      deps = ["users"];
      text = ''
        setfacl=${pkgs.acl}/bin/setfacl
        find=${pkgs.findutils}/bin/find
        install=${pkgs.coreutils}/bin/install

        grant_workspace_acl() {
          workspace="$1"

          if [ ! -d "$workspace" ]; then
            "$install" -d -m 0750 -o ${username} -g users "$workspace"
          fi

          "$setfacl" -m u:hermes:rwx "$workspace"
          "$find" "$workspace" -type d -exec "$setfacl" -m u:hermes:rwx,d:u:hermes:rwx {} +
          "$find" "$workspace" -type f -perm /111 -exec "$setfacl" -m u:hermes:rwx {} +
          "$find" "$workspace" -type f ! -perm /111 -exec "$setfacl" -m u:hermes:rw {} +
        }

        "$setfacl" -m u:hermes:--x ${"/home/${username}"}
        "$setfacl" -m u:hermes:--x ${"/home/${username}/.config"}

        ${lib.concatMapStringsSep "\n" (
            path: "grant_workspace_acl ${lib.escapeShellArg path}"
          )
          [
            "/home/${username}/.config/nix"
            "/home/${username}/workspace"
          ]}
      '';
    };

    services.hermes-webui = {
      enable = true;
      package = inputs.hermes-webui.packages.${pkgs.stdenv.hostPlatform.system}.hermes-webui;
      user = "hermes";
      group = "hermes";
      host = "127.0.0.1";
      port = 8787;
      stateDir = "/mnt/eye/appdata/hermes/.hermes/webui";
      hermesHome = "/mnt/eye/appdata/hermes/.hermes";
      # Infer HERMES_WEBUI_PYTHON from the agent package's passthru.hermesVenv
      # so spawned agents run with the full Hermes venv rather than the WebUI's
      # minimal runtime env.
      agent.package = pkgs.hermes-agent;
      agent.dir = "${inputs.hermes-agent.outPath}";
      extraEnvironment = {
        HERMES_WEBUI_CHAT_BACKEND = "api_server";
        # 0750: group-write (e.g. 0770) trips the hermes gateway's
        # unsafe_control_permissions check; evanaze gets read-only ACLs instead
        # (see hermesAppdataAcl in modules/hardware/jupiter/zfs.nix)
        HERMES_HOME_MODE = "0750";
      };
    };

    systemd.services.hermes-webui = {
      after = [
        "hermes-agent.service"
        "tailscaled.service"
      ];
      wants = ["hermes-agent.service"];
    };

    systemd.services.agent-tsserve = {
      after = [
        "hermes-webui.service"
        "tailscaled.service"
      ];
      wants = [
        "hermes-webui.service"
        "tailscaled.service"
      ];
      wantedBy = ["multi-user.target"];
      description = "Publish Hermes WebUI via Tailscale Serve";
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        Restart = "on-failure";
        RestartSec = "10s";
      };
      script = ''
        ${lib.getExe pkgs.tailscale} serve --service=svc:agent --https=443 8787
      '';
    };
  };
in {
  flake.modules.nixos = {
    servicesHermesWebui = module;
    services = module;
  };
}
