{
  description = "Configuracion de NixOS";

  outputs =
    { flake-parts, ... }@inputs:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      imports = [
        ./parts/system.nix
        ./parts/home.nix
        ./parts/home_modules.nix
        ./parts/nixos_modules.nix
        ./parts/checks.nix

        ./nixos/configurations
        ./home/configurations

        ./home/modules
        ./nixos/modules

        ./packages
      ];
    };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-24.11";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    systems.url = "github:nix-systems/default-linux";
    hardware.url = "github:nixos/nixos-hardware";

    # nix.url = "github:nixos/nix";
    # nix.inputs.flake-parts.follows = "flake-parts";
    # nix.inputs.nixpkgs.follows = "nixpkgs";

    # Arregla errores de sqlite
    programsdb.url = "github:wamserma/flake-programs-sqlite";
    programsdb.inputs.nixpkgs.follows = "nixpkgs";

    # Simplificar nix flakes
    flake-parts.url = "github:hercules-ci/flake-parts";
    flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs";

    # Mantiene el sistema limpio
    # impermanence = "github:nix-community/impermanence?ref=opensource";

    # eww.url = "github:elkowar/eww";
    # eww.inputs.nixpkgs.follows = "nixpkgs";

    firefox-addons.url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
    firefox-addons.inputs.nixpkgs.follows = "nixpkgs";

    # Modifica la apariencia de spotify
    # spictify.url = "github:MichaelPachec0/spicetify-nix";
    # spictify.inputs.nixpkgs.follows = "nixpkgs";
    sonora.url = "github:sonorahq/sonora/nightly"; # probando sonora

    # Rust
    rust-overlay.url = "github:oxalica/rust-overlay";
    rust-overlay.inputs.nixpkgs.follows = "nixpkgs";

    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    eac-nix = {
      url = "github:d1shburn/eac-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Hermes Desktop empaquetado. Fijado al mismo commit que ~/.hermes/hermes-agent
    # (que se actualiza solo): ambos comparten ~/.hermes, subirlos juntos.
    # Sin nixpkgs.follows: hermes-agent parchea patchelf 0.19.2 de su propio lock.
    hermes-agent.url = "github:NousResearch/hermes-agent/5654c0e67bb74b71efec76e48a95b251eda1eba9";
    hermes-agent.inputs.flake-parts.follows = "flake-parts";
    hermes-agent.inputs.home-manager.follows = "home-manager";

    # Terminal vilya + su daemon vilyad. Commit de v1.4.0; usa su propio nixpkgs.
    # El repo es privado, por eso se baja por ssh.
    vilya.url = "git+ssh://git@github.com/awtGerry/vilya?rev=9ef9f6f6afa42b7c4247c1bcd23f8e05bc011708";

    # nixvim.url = "github:nix-community/nixvim";
    # nixvim.inputs.nixpkgs.follows = "nixpkgs";
  };
}
