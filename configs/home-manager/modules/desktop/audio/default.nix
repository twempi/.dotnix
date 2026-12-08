{
  flake.modules.homeManager.audio = {pkgs, ...}: {
    home.packages = with pkgs; [
      paprefs
      pasystray
      playerctl
      # pipewire.jack.enable is deprecated; point Reaper's JACK backend at PipeWire directly
      (reaper.override {jackLibrary = pipewire.jack;})
    ];
  };
}
