{ pkgs, ... }:

{
  home.packages = with pkgs; [
    wlr-randr
    swayimg
    playerctl
    brightnessctl
    # Helix's `clipboard-provider = "wayland"` runs wl-copy and wl-paste.
    wl-clipboard
  ];

  programs.btop.settings = {
    proc_sorting = "cpu direct";
    update_ms = 1000;
    save_config_on_exit = false;
  };

  programs.mpv = {
    enable = true;
    # Pause on the last frame instead of closing the file, so it can still be
    # seeked back from the end.
    config.keep-open = "yes";
    # Shown by `o`, on seeks, and permanently after toggling with `O`.
    # estimated-frame-number is derived from time and fps, so it can be off
    # for variable-frame-rate files.
    config.osd-status-msg = "\${osd-sym-cc} \${time-pos} / \${duration} (\${percent-pos}%)  frame \${estimated-frame-number} / \${estimated-frame-count}";
  };
}
