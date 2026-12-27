{
  config,
  inputs,
  ...
}: let
  inherit (config.flake.modules) homeManager;
in {
  # Aurora's nixpkgs, as in the system: its ARM packages are in the binary cache more often than the main pin's.
  flake.homeConfigurations.edward-nixboob = inputs.home-manager.lib.homeManagerConfiguration {
    pkgs = import inputs.aurora.inputs.nixpkgs {
      system = "aarch64-linux";
      config.allowUnfree = true;
    };
    modules = [
      homeManager.nixboob
      homeManager.stylix
    ];
  };

  flake.modules.homeManager.nixboob = {
    imports = with homeManager; [
      profile-desktop
      nixboob-hyprland
      nixboob-sway
      g14-fastfetch
    ];

    _module.args.hostname = "nixboob";
  };
}
