{
  flake.modules.homeManager.nixboob-sway = {
    wayland.windowManager.sway.config.output."eDP-1" = {
      pos = "0 0";
      scale = "1.5";
    };
  };
}
