{
  flake.modules.homeManager.nixboob-hyprland = {lib, ...}: {
    wayland.windowManager.hyprland.settings = {
      monitor = [
        {
          output = "eDP-1";
          mode = "preferred";
          position = "0x0";
          scale = 1.6;
        }
      ];

      # As on g14: allow pointer acceleration settings, which the trackpad needs.
      config.input.force_no_accel = lib.mkForce false;
    };
  };
}
