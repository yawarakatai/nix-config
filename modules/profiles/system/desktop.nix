{ inputs, ... }:

{
  imports = [
    ./base.nix
    ../../desktop/boot.nix
    ../../desktop/user.nix
    ../../github/system.nix
    ../../security/yubikey.nix
    ../../ssh/system.nix
    inputs.stylix.nixosModules.stylix
    ../../core/i18n.nix
    ../../input/karukan/system.nix
    ../../desktop/wayland.nix
    ../../desktop/noctalia/system.nix
    ../../theme
    ../../hardware/audio.nix
    ../../hardware/bluetooth.nix
    ../../desktop/greetd.nix
    ../../services/networkmanager.nix
    ../../syncthing/system.nix
    ../../services/tailscale.nix
    ../../services/mdns.nix
    ../../input/keyboard/kanata.nix
  ];
}
