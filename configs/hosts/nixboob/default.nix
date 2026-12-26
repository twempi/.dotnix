{
  config,
  inputs,
  lib,
  ...
}: let
  inherit (config.flake.modules) nixos homeManager;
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
  flake.modules.nixos.nixboob = {
    imports = with nixos;
      [
        aurora.inputs.apple-silicon.nixosModules.default
        aurora.nixosModules.default
        aurora.nixosModules.installed
        aurora.nixosModules.image

        # Not `base`: its bootloader settings conflict with Aurora's.
        stylix
        user
        shell
        nh
        home-manager
        remote-access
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
    time.timeZone = "America/Los_Angeles";
    i18n.defaultLocale = "en_US.UTF-8";

    home-manager.users.edward = {
      imports = with homeManager; [
        base
        core-packages
        fish
        ohmyposh
        fastfetch
        tmux
        git
        ssh
        neovim
        yazi
        btop
        bat
        lazygit
      ];

      _module.args.hostname = "nixboob";

      # Home Manager is applied by nixos-rebuild, so both aliases rebuild the system.
      programs.fish.shellAliases = {
        hms = "nrs";
        syu = lib.mkForce "nix flake update --flake ~/.dotnix && nrs";
      };
    };
  };
}
