{
  config,
  inputs,
  lib,
  ...
}: let
  inherit (config.flake.modules) nixos;
  inherit (inputs) aurora;

  # Copied from the Mac's /etc/nixos/machine.nix after Aurora's installer has run.
  machine = ./_machine.nix;
  hasMachine = builtins.pathExists machine;
in {
  # Aurora's own nixpkgs, so its kernel and Mesa come from its binary cache.
  flake.nixosConfigurations.nixboob = aurora.inputs.nixpkgs.lib.nixosSystem {
    modules = [nixos.nixboob];
  };

  # NixOS on the MacBook (13-inch M4 Air); `macboob` is the same machine under macOS.
  flake.modules.nixos.nixboob = {pkgs, ...}: {
    imports = with nixos;
      [
        aurora.inputs.apple-silicon.nixosModules.default
        aurora.nixosModules.default
        aurora.nixosModules.installed
        aurora.nixosModules.image

        # `base` without its bootloader, which conflicts with Aurora's.
        inputs.sops-nix.nixosModules.sops
        user
        shell
        nh
        home-manager
        cachix

        stylix
        profile-desktop
        profile-gaming
      ]
      ++ lib.optional hasMachine machine;

    nixpkgs = {
      config.allowUnfree = true;
      overlays = [
        aurora.inputs.apple-silicon.overlays.default
        aurora.overlays.default
      ];
    };

    aurora = {
      desktop = "minimal";
      openssh.startAtBoot = true;
      update.flake = "/home/edward/.dotnix#nixboob";
    };

    # Without the installer's disk IDs the new generation could not find its root.
    system.preSwitchChecks = lib.mkIf (!hasMachine) {
      auroraMachine = ''
        echo "Copy /etc/nixos/machine.nix to configs/hosts/nixboob/_machine.nix and git add it first."
        false
      '';
    };

    networking.hostName = "nixboob";

    # macOS keeps the hardware clock in UTC; the shared profile's local time is for Windows.
    time.hardwareClockInLocalTime = lib.mkForce false;

    time.timeZone = "America/Los_Angeles";
    i18n.defaultLocale = "en_US.UTF-8";

    # For `hms`.
    environment.systemPackages = [inputs.home-manager.packages.${pkgs.stdenv.hostPlatform.system}.default];

    # `edward-nixboob` is activated through the standalone Home Manager output, as on g14.
    home-manager.users = lib.mkForce {};
  };
}
