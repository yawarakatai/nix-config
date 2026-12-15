{ config, pkgs, ... }:

let
  # The same derivation the nvidia module puts on PATH; referencing it rather
  # than system.path keeps the unit from changing whenever any package does.
  nvidiaSmi = pkgs.callPackage ../../modules/hardware/gpu/nvidia-smi.nix {
    nvidia = config.hardware.nvidia.package;
  };
in

{
  imports = [
    ../../modules/hardware/gpu/nvidia.nix
    ../../modules/input/mouse/logiops.nix
    ../../modules/input/keyboard/lofree.nix
  ];

  # ddcutil's seat rules grant access to GPU I2C buses without exposing SMBus.
  boot.kernelModules = [ "i2c-dev" ];
  services.udev.packages = [ pkgs.ddcutil ];
  environment.systemPackages = [ pkgs.ddcutil ];

  # Keep the factory-overclocked RTX 3080 near its best gaming efficiency point.
  systemd.services.nvidia-power-limit = {
    description = "Set NVIDIA GPU power limit";
    # A driver upgrade cannot work with the already loaded kernel module until reboot.
    restartIfChanged = false;
    after = [ "systemd-modules-load.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${nvidiaSmi}/bin/nvidia-smi --id=0 --power-limit=320";
      RemainAfterExit = true;
    };
  };
}
