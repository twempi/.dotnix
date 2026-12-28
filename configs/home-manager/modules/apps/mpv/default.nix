{
  flake.modules.homeManager.mpv = {
    config,
    lib,
    pkgs,
    ...
  }: {
    stylix.targets.mpv.enable = true;

    # macOS counterpart of the mpv entries in the defaults module, which is Linux-only.
    home.activation = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      mpvDefaultPlayer = lib.hm.dag.entryAfter ["linkGeneration"] ''
        run /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f ${config.programs.mpv.finalPackage}/Applications/mpv.app
        run /usr/bin/osascript -l JavaScript ${./set-default-player.js} \
          mp4 mkv webm mov m4v avi mp3 ogg opus wav flac m4a \
          || warnEcho "Could not make mpv the default player for every file type"
      '';
    };

    programs.mpv = {
      enable = true;
      # The wrapped app starts a second binary, so macOS never remembers its folder permissions.
      package = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin pkgs.mpv-unwrapped;

      config = {
        vo = "gpu-next";
        hwdec = "auto";
        save-position-on-quit = true;
        keep-open = false;
        # autofit-larger = "90%x90%";
        volume = 40;
        volume-max = 100;
        sub-auto = "fuzzy";
        slang = "en,eng";
        osd-duration = 2000;
      };

      bindings = {
        LEFT = "seek -5 relative+exact"; # Back 5 seconds
        RIGHT = "seek 5 relative+exact"; # Forward 5 seconds
        DOWN = "seek -15 relative+exact"; # Back 15 seconds
        UP = "seek 15 relative+exact"; # Forward 15 seconds
      };
    };
  };
}
