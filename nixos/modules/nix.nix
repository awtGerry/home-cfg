_:
{ config, lib, ... }:
let
  allowed = config.nix.allowedUnfree;
  kibibyte = 1024;
  mibibyte = 1024 * kibibyte;
  gibibyte = 1024 * mibibyte;
in
{
  options.nix = {
    allowedUnfree = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = ''Permite paquetes que no libres (por nombre)'';
    };
  };

  config = lib.mkMerge [
    (lib.mkIf (allowed != [ ]) {
      nixpkgs.config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) allowed;
    })
    { nix.settings.auto-optimise-store = lib.mkDefault true; }
    {
      nix.settings.trusted-users = lib.mkDefault [
        "root"
        "@wheel"
      ];
      # Cache de sonora (cliente de musica en Rust): evita compilar ~1400 derivaciones
      nix.settings.extra-substituters = [ "https://sonora.cachix.org" ];
      nix.settings.extra-trusted-public-keys = [
        "sonora.cachix.org-1:qbPeDsvZPbwUWHpQS5Oe0bjz5oHAVscHem+MCzwrc9Q="
      ];
      nix.settings.min-free = lib.mkDefault (5 * gibibyte);
      nix.settings.max-free = lib.mkDefault (25 * gibibyte);
      # nix.settings.allow-import-from-derivation = lib.mkDefault false;
      nix.settings.allow-import-from-derivation = lib.mkDefault true; # Lo necesito para ruby on rails :p
    }
  ];
}
