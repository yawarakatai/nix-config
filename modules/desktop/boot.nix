{ pkgs, ... }:

{
  # Desktops run the newest kernel and boot quietly. dayo keeps the NixOS
  # defaults instead: an LTS kernel, the lockup detectors, and boot messages on
  # its serial console.
  boot = {
    kernelPackages = pkgs.linuxPackages_latest;

    # Keep routine boot messages from overwriting the greetd TTY.
    consoleLogLevel = 3;

    # Kernel parameters
    kernelParams = [
      "nowatchdog"
      "mitigations=auto"
      "quiet"
      "systemd.show_status=false"
      "rd.systemd.show_status=false"
      "udev.log_level=3"
      "rd.udev.log_level=3"
    ];

    # Plymouth for boot splash (optional)
    plymouth = {
      enable = false; # Set to true if you want boot splash
    };
  };
}
