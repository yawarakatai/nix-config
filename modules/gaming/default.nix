{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    mangohud
    # 1.6.0 starts extracting maps on HTTP end, before the ZIP has finished writing.
    (bs-manager.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [ ./bs-manager-download.patch ];
    }))
  ];

  programs = {
    gamemode.enable = true;

    gamescope = {
      enable = true;
      capSysNice = true;
    };

    steam = {
      enable = true;
      gamescopeSession.enable = true;
      extraCompatPackages = [ pkgs.proton-ge-bin ];

      remotePlay.openFirewall = true;
      localNetworkGameTransfers.openFirewall = true;
      dedicatedServer.openFirewall = false;
    };
  };
}
