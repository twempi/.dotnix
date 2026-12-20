{config, ...}: let
  inherit (config.flake.modules) nixos;
in {
  flake.modules.nixos.profile-desktop = {
    imports = with nixos; [
      fonts
      env
      optimizations
      insecure-packages

      dns-over-tls
      usbmuxd
      localsend
      uxplay

      homelab
      remote-access
      services

      wayland
      audio
      gnomeapps
      chromium
      seahorse
      login-manager
      printing
      sway
      hyprland

      anki
      codex
      calendar
      appimage
      handy
      helium
      idescriptor
      ipad-mirror
      bt-dualboot
    ];

    time.hardwareClockInLocalTime = true;
    hardware.enableAllFirmware = true;
  };
}
