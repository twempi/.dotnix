{
  config,
  inputs,
  ...
}: let
  inherit (config.flake.modules) darwin homeManager;
in {
  flake.darwinConfigurations.macboob = inputs.nix-darwin.lib.darwinSystem {
    modules = [darwin.macboob];
  };

  flake.modules.darwin.macboob = {lib, ...}: {
    imports = [inputs.home-manager.darwinModules.home-manager];

    nixpkgs.hostPlatform = "aarch64-darwin";
    nixpkgs.config.allowUnfree = true;

    nix.settings.experimental-features = "nix-command flakes";

    networking.hostName = "macboob";
    system.primaryUser = "edward";
    users.users.edward.home = "/Users/edward";

    programs.fish.enable = true;

    # Installs nothing yet; list brews/casks here once the Mac's apps are known.
    homebrew.enable = true;

    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      backupFileExtension = "hm-backup";

      users.edward = {
        imports = with homeManager; [
          base
          stylix
          fish
          fastfetch
          tmux
          bat
          btop
          lazygit
          ohmyposh
        ];

        _module.args.hostname = "macboob";

        # base hardcodes the Linux home path.
        home.homeDirectory = lib.mkForce "/Users/edward";
      };
    };

    # Read the nix-darwin changelog before changing.
    system.stateVersion = 6;
  };
}
