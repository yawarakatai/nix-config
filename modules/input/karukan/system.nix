{ pkgs, ... }:

{
  i18n.inputMethod.fcitx5 = {
    addons = [ (pkgs.callPackage ./package.nix { }) ];
    # Written to /etc/xdg/fcitx5/profile, so it seeds hosts without a user
    # profile; fcitx5 keeps preferring ~/.config/fcitx5/profile once it exists.
    settings.inputMethod = {
      GroupOrder."0" = "Default";
      "Groups/0" = {
        Name = "Default";
        "Default Layout" = "us";
        DefaultIM = "karukan";
      };
      "Groups/0/Items/0".Name = "keyboard-us";
      "Groups/0/Items/1".Name = "karukan";
    };
  };
}
