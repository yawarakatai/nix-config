{ pkgs, username, ... }:
{
  # The rules are static and do not require building PlatformIO's Python dependencies.
  services.udev.packages = [
    (pkgs.runCommand "platformio-udev-rules" { } ''
      install -Dm644 ${pkgs.platformio-core.src}/platformio/assets/system/99-platformio-udev.rules \
        "$out/lib/udev/rules.d/99-platformio-udev.rules"
    '')
  ];

  users.users.${username}.extraGroups = [ "dialout" ];

  services.udev.extraRules = ''
    KERNEL=="ttyACM[0-9]*", MODE="0666"
  '';
}
