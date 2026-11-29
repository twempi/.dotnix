{
  flake.modules.homeManager.desktop-hyprland = {

    wayland.windowManager.hyprland.settings = {
      config.render.cm_auto_hdr = 0;

      monitor = [
        {
          output = "desc:AOC Q27G3XMN 1APR9UA004000";
          mode = "2560x1440@180";
          position = "0x0";
          scale = 1;
        }
        {
          output = "desc:AOC 27B1 GUHK6HA093196";
          mode = "1920x1080@60";
          position = "2560x0";
          scale = 1;
        }
      ];
    };
  };
}
