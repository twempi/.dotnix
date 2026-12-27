{inputs, ...}: {
  # Wired iPad/iPhone screen mirroring (QuickTime USB protocol, ~60 fps): run `mirror-ipad`, close the window to stop.
  # Needs usbmuxd and the idescriptor module's 0666 udev rule for Apple USB devices (both in profile-desktop).
  flake.modules.nixos.ipad-mirror = {pkgs, ...}: let
    qvh = pkgs.callPackage ./_qvh.nix {};
  in {
    environment.systemPackages = [
      qvh
      (inputs.twempi.packages.${pkgs.stdenv.hostPlatform.system}.blockblast or (inputs.twempi.overlays.default pkgs pkgs).blockblast) # its menu starts mirror-ipad
      (pkgs.writers.writePython3Bin "mirror-ipad" {flakeIgnore = ["E501"];} (
        builtins.replaceStrings ["@qvh@" "@idevice_id@"] ["${qvh}/bin/qvh" "${pkgs.libimobiledevice}/bin/idevice_id"]
        (builtins.readFile ./mirror-ipad.py)
      ))
    ];
  };
}
