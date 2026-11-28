{
  config,
  lib,
  pkgs,
  ...
}:

let
  nvidiaSmi = pkgs.callPackage ./nvidia-smi.nix { nvidia = config.hardware.nvidia.package; };
in
{
  services.xserver.videoDrivers = [ "nvidia" ];

  # Prevent the in-tree drivers from claiming the GPU before the proprietary
  # userspace stack and NVIDIA open kernel modules are available.
  boot.blacklistedKernelModules = [
    "nouveau"
    "nova"
  ];

  hardware = {
    graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = [ pkgs.nvidia-vaapi-driver ];
    };

    nvidia = {
      modesetting.enable = true;
      open = true;
      nvidiaSettings = true;
      package = config.boot.kernelPackages.nvidiaPackages.stable;
    };
  };

  # Prefer the fixed binary over the driver's unpatched command in the system PATH.
  environment.systemPackages = [ (lib.hiPrio nvidiaSmi) ];

  environment.sessionVariables.LIBVA_DRIVER_NAME = "nvidia";
}
