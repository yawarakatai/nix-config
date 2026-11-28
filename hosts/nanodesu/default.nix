{
  imports = [
    ./storage/disko.nix
    ./generated/hardware-configuration.nix
    ./hardware.nix
    ./system.nix
    ../../modules/laptop/den.nix
    ../../modules/syncthing/identity.nix
  ];
}
