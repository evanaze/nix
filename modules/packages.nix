{
  inputs,
  lib ? inputs.nixpkgs.lib,
  ...
}: {
  perSystem = {system, ...}: let
    pkgs = import inputs.nixpkgs {
      inherit system;
      config.allowUnfree = true;
    };
    sqlmeshPkgs = pkgs.python313Packages.override {
      overrides = self: super: {
        sqlglot = self.callPackage ../pkgs/sqlmesh/sqlglot.nix {};
        hyperscript = self.callPackage ../pkgs/sqlmesh/hyperscript.nix {};
        dateparser = self.callPackage ../pkgs/sqlmesh/dateparser.nix {};
      };
    };
  in {
    packages =
      {
        llama-prisma = pkgs.callPackage ../pkgs/llama-prisma {};
        nupd = pkgs.callPackage ../pkgs/nupd {};
        r9700-tune = pkgs.callPackage ../pkgs/r9700-tune {};
        openface = pkgs.callPackage ../pkgs/openface {};
        svr-mgmt = pkgs.callPackage ../pkgs/svr-mgmt {};
        stackmagic-research = pkgs.python313Packages.callPackage ../pkgs/stackmagic-research {};
        writr = pkgs.callPackage ../pkgs/writr {};
        sqlmesh = sqlmeshPkgs.callPackage ../pkgs/sqlmesh/default.nix {};
        falkordb = pkgs.callPackage ../pkgs/falkordb {};
        falkordb-browser = pkgs.callPackage ../pkgs/falkordb/browser.nix {};
        falkordb-python = pkgs.python313Packages.callPackage ../pkgs/falkordb/python-client.nix {};
      }
      # learnharness ships an x86_64-only AppImage; exposing it on other
      # systems trips nixpkgs' unsupported-platform assertion.
      // lib.optionalAttrs (system == "x86_64-linux") {
        learnharness = pkgs.callPackage ../pkgs/learnharness {};
      };
  };
}
