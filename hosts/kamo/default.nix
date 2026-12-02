{
  imports = [
    ./storage/disko.nix
    ./generated/hardware-configuration.nix
    ./hardware.nix
    ./system.nix
    ../../modules/laptop/den.nix
    ../../modules/gaming/jovian.nix
    ../../modules/syncthing/identity.nix
    ../../modules/agent/system.nix
  ];
}
