{
  self,
  inputs,
  config,
  lib,
  ...
}:
let
  artemis = config.awt.nixosConfigurations.artemis;
in
{
  awt.nixosConfigurations.artemis = {
    system = "x86_64-linux";
    modules = [
      inputs.lanzaboote.nixosModules.lanzaboote
      inputs.eac-nix.nixosModules.update
      {
        programs.eac-nix.update = {
          enable = true;
          flake = self.outPath;
          configuration = "artemis-eac";
        };
      }
    ];
  };
  awt.nixosConfigurations.athena.system = "x86_64-linux";
  awt.nixosConfigurations.freya.system = "x86_64-linux";

  flake.nixosConfigurations.artemis-eac = artemis.nixpkgs.lib.nixosSystem {
    specialArgs = {
      inherit inputs self;
    };
    modules = [
      { boot.tmp.cleanOnBoot = true; }
      { networking.hostName = "artemis"; }
      { nix.flakes.enable = true; }
      { system.configurationRevision = self.rev or "${self.dirtyRev or "unknown"}-dirty"; }
      { documentation.man.enable = true; }
      { documentation.man.cache.enable = true; }
      { nixpkgs.hostPlatform.system = artemis.system; }
      inputs.sops-nix.nixosModules.sops
      artemis.entryPoint
      artemis.hardware
      inputs.eac-nix.nixosModules.default
      {
        programs.eac-nix.enable = true;
        # El kernel precompilado de eac-nix usa stdenvNoCC, asi que cpupower no puede compilarse.
        powerManagement.cpuFreqGovernor = lib.mkForce null;
      }
    ]
    ++ builtins.attrValues self.nixosModules;
  };
}
