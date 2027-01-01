let
  module =
    # aspects/core/nix.nix - Nix settings, flakes, unfree packages, cache pushing
    {
      username,
      ...
    }: {
      nix = {
        extraOptions = ''
          trusted-users = root ${username}
        '';
        settings = {
          experimental-features = [
            "nix-command"
            "flakes"
          ];
          extra-substituters = ["http://jupiter.spitz-pickerel.ts.net:5000"];
          extra-trusted-public-keys = ["cache:+h9wYaxp+qMa0hHTTnh3cAPmn1DmvlPDj27dfEh+6kA="];
          connect-timeout = 5;
          # jupiter's nix-serve advertises paths that may later be GC'd; the
          # default 30d positive TTL makes clients keep trusting stale narinfo
          # and warn "nar/... does not exist in binary cache".
          narinfo-cache-positive-ttl = 3600;
        };
      };

      nixpkgs.config.allowUnfree = true;

      # Workaround for nixpkgs python3.14-doc failing with Sphinx 9.1:
      # Doc/conf.py sets html_search_scorer to the relative path
      # "tools/static/search_scorer.js", but Sphinx 9.1 opens it relative
      # to the build cwd (source root) instead of the confdir, so the
      # build dies with FileNotFoundError. documentation.doc.enable pulls
      # python314.doc into system-path via extraOutputsToInstall=["doc"].
      # Make the path absolute relative to conf.py instead.
      nixpkgs.overlays = [
        (final: prev: {
          python314 = prev.python314.overrideAttrs (old: {
            passthru = old.passthru // {
              doc = old.passthru.doc.overrideAttrs (oldDoc: {
                postPatch = (oldDoc.postPatch or "") + ''
                  substituteInPlace Doc/conf.py \
                    --replace-fail 'html_search_scorer = "tools/static/search_scorer.js"' \
                                   'html_search_scorer = os.path.join(os.path.dirname(__file__), "tools/static/search_scorer.js")'
                '';
              });
            };
          });
        })
      ];

      environment = {
        variables = {
          EDITOR = "nvim";
          VISUAL = "nvim";
        };
        pathsToLink = ["/share/zsh"];
      };
    };
in {
  flake.modules.nixos = {
    coreNix = module;
    core = module;
    coreRpi = module;
  };
}
