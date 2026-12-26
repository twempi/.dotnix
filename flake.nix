{
  description = "edwards flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.05";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };

    import-tree.url = "github:vic/import-tree";

    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # No nixpkgs follows, so the kernel and Mesa hit Aurora's binary cache.
    aurora.url = "github:aurora-silicon/nixos-aurora/channel-testing";

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixWrapperModules = {
      url = "github:BirdeeHub/nix-wrapper-modules";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixcord = {
      url = "github:FlameFlag/nixcord";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    bunny-yazi = {
      url = "github:stelcodes/bunny.yazi";
      flake = false;
    };

    hyprland.url = "github:hyprwm/Hyprland";

    nix-minecraft = {
      url = "github:Infinidoge/nix-minecraft";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    amane = {
      url = "github:MystiaFin/amane";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    tt-schemes = {
      url = "github:tinted-theming/schemes";
      flake = false;
    };

    helium = {
      url = "github:oxcl/nix-flake-helium-browser";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    codex-cli-nix = {
      url = "github:sadjow/codex-cli-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    context7-plugin = {
      url = "github:upstash/context7";
      flake = false;
    };

    ponytail-plugin = {
      url = "github:DietrichGebert/ponytail";
      flake = false;
    };

    caveman-plugin = {
      url = "github:JuliusBrussee/caveman";
      flake = false;
    };

    agent-reach-src = {
      url = "github:Panniantong/Agent-Reach/v1.6.1";
      flake = false;
    };

    claude-code-nix = {
      url = "github:sadjow/claude-code-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pi = {
      url = "github:lukasl-dev/pi.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hermes-agent = {
      url = "github:NousResearch/hermes-agent";
      inputs.nixpkgs.url = "github:NixOS/nixpkgs/f9a75f41be3a74eab55d3a7679d34ad6cc0da977";
    };

    spotify-player = {
      url = "github:aome510/spotify-player";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    twempi = {
      url = "github:twempi/nix-inputs";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sure-nix = {
      url = "github:nSimonFR/sure-nix/298b0039c1ea82bf805d63bab07057c4fd5ca23d";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    milli-nvim = {
      url = "github:Amansingh-afk/milli.nvim";
      flake = false;
    };

    comfyui-nix.url = "github:utensils/comfyui-nix";

    ik-llama-cpp-src = {
      url = "github:ikawrakow/ik_llama.cpp";
      flake = false;
    };

    # The cachix branch tracks the latest commit noctalia.cachix.org has built; no nixpkgs follows so it hits that cache.
    luciole.url = "github:noctalia-dev/luciole/cachix";
  };

  outputs = inputs:
    inputs.flake-parts.lib.mkFlake {inherit inputs;} (inputs.import-tree ./configs);
}
