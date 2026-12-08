{inputs, ...}: {
  flake.modules.nixos.wayland = {pkgs, ...}: let
    # Session-specific portal files override `common`, so each session gets the FileChooser entry.
    lucioleFileChooser = {"org.freedesktop.impl.portal.FileChooser" = ["luciole" "gtk"];};
  in {
    programs.xwayland.enable = true;

    environment.sessionVariables = {
      GSK_RENDERER = "ngl";
      # GTK_USE_PORTAL = "0";
      GDK_BACKEND = "wayland,x11";
      # SDL_VIDEODRIVER = "wayland";
      CLUTTER_BACKEND = "wayland";
      QT_QPA_PLATFORMTHEME = "qt5ct";
      ELECTRON_OZONE_PLATFORM_HINT = "wayland";
      # XDG_SESSION_TYPE = "wayland";
      NIXOS_OZONE_WL = "1";
    };

    security.pam.services.ly.enableGnomeKeyring = true;

    xdg = {
      portal = {
        enable = true;
        xdgOpenUsePortal = true;
        config.common.default = ["gtk"];
        config.hyprland = lucioleFileChooser;
        config.sway = lucioleFileChooser;
        # extraPortals are also installed system-wide, so this installs Luciole itself.
        extraPortals = with pkgs; [
          xdg-desktop-portal-gtk
          xdg-desktop-portal-wlr
          inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default
        ];
      };
    };
  };
}
