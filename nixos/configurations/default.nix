{ inputs, ... }:
{
  awt.nixosConfigurations.artemis = {
    system = "x86_64-linux";
    modules = [
      inputs.lanzaboote.nixosModules.lanzaboote
    ];
  };
  awt.nixosConfigurations.athena.system = "x86_64-linux";
  awt.nixosConfigurations.freya.system = "x86_64-linux";
}
