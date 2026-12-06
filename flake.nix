{
  description = "NixOS configuration - Dendritic Pattern";

  nixConfig = {
    extra-substituters = ["http://jupiter.spitz-pickerel.ts.net:5000"];
    extra-trusted-public-keys = ["cache:+h9wYaxp+qMa0hHTTnh3cAPmn1DmvlPDj27dfEh+6kA="];
    connect-timeout = 5;
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    # Used only for llama-cpp: nixos-26.05 still ships build b9190, while unstable
    # carries llama.cpp 1.0.0 (build 12359) with Inkling 2 support.
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    # Build llama-cpp from master for latest features (Inkling 2, speculative decoding, etc.).
    # Currently upstream tag v1.1.0 (build 12774), master may have more recent fixes.
    llama-cpp-master.url = "github:ggml-org/llama.cpp";
    deepseek-harness.url = "github:moraxyc/deepseek-harness.nix";
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-anywhere.url = "github:nix-community/nixos-anywhere";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    nixvim = {
      url = "github:nix-community/nixvim/nixos-26.05";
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
