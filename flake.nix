{
  description = "NixOS configuration - Dendritic Pattern";

  nixConfig = {
    extra-substituters = ["http://jupiter.spitz-pickerel.ts.net:5000"];
    extra-trusted-public-keys = ["cache:+h9wYaxp+qMa0hHTTnh3cAPmn1DmvlPDj27dfEh+6kA="];
    connect-timeout = 5;
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    # Used only for llama-cpp: unstable tracks the latest upstream llama.cpp
    # release, while the stable nixpkgs branch lags behind.
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    deepseek-harness.url = "github:moraxyc/deepseek-harness.nix";
    radiance-nix = {
      url = "github:ewtodd/radiance-nix";
      inputs.nixpkgs.follows = "nixpkgs";
      # radiance 2.14.0 (radiance-nix itself pins 2.9.0)
      inputs.radiance-src.url = "git+https://git.stilldeadco.de/radiance/radiance-ro?rev=9de96b5faed138c869a36611e8f269d229454c4c&shallow=1";
    };
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-anywhere.url = "github:nix-community/nixos-anywhere";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    nixvim = {
      url = "github:nix-community/nixvim/nixos-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixflix.url = "github:kiriwalawren/nixflix";
    paseo.url = "github:getpaseo/paseo";
    slippi = {
      url = "github:lytedev/slippi-nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hermes-agent.url = "github:NousResearch/hermes-agent";
    hermes-webui.url = "github:nesquena/hermes-webui";
    camoufox-nix = {
      url = "github:maximoffua/camoufox-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ghostty = {
      url = "github:ghostty-org/ghostty";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    bun2nix = {
      url = "github:nix-community/bun2nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs: inputs.flake-parts.lib.mkFlake {inherit inputs;} (inputs.import-tree ./modules);
}
