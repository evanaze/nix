{
  perSystem = {pkgs, ...}: let
    sqlmeshPkgs = pkgs.python313Packages.override {
      overrides = self: super: {
        sqlglot = self.callPackage ../pkgs/sqlmesh/sqlglot.nix {};
        hyperscript = self.callPackage ../pkgs/sqlmesh/hyperscript.nix {};
        dateparser = self.callPackage ../pkgs/sqlmesh/dateparser.nix {};
      };
    };
  in {
    packages = {
      llama-prisma = pkgs.callPackage ../pkgs/llama-prisma {};
      nupd = pkgs.callPackage ../pkgs/nupd {};
      openface = pkgs.callPackage ../pkgs/openface {};
      svr-mgmt = pkgs.callPackage ../pkgs/svr-mgmt {};
      stackmagic-research = pkgs.python313Packages.callPackage ../pkgs/stackmagic-research {};
      writr = pkgs.callPackage ../pkgs/writr {};
      sqlmesh = sqlmeshPkgs.callPackage ../pkgs/sqlmesh/default.nix {};
      learnharness = pkgs.callPackage ../pkgs/learnharness {};
      falkordb = pkgs.callPackage ../pkgs/falkordb {};
      falkordb-browser = pkgs.callPackage ../pkgs/falkordb/browser.nix {};
      falkordb-python = pkgs.python313Packages.callPackage ../pkgs/falkordb/python-client.nix {};
    };
  };
}
