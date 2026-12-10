{ inputs, ... }:

{
  # Every host: boot, Nix, users, locale, networking, storage, secrets, and SSH.
  imports = [
    inputs.disko.nixosModules.disko
    ../../core
    ../../storage
    ../../security/agenix.nix
    ../../ssh/server.nix
  ];
}
