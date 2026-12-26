{
  config,
  inputs,
  ...
}: let
  inherit (config.flake.modules) darwin homeManager;
  rebuild = "sudo darwin-rebuild switch --flake ~/.dotnix#macboob";
in {
  flake.darwinConfigurations.macboob = inputs.nix-darwin.lib.darwinSystem {
    modules = [darwin.macboob];
  };

  flake.modules.darwin.macboob = {lib, ...}: {
    imports = with darwin; [
      inputs.home-manager.darwinModules.home-manager
      fonts
      codex
    ];

    nixpkgs.hostPlatform = "aarch64-darwin";
    nixpkgs.config.allowUnfree = true;

    nix = {
      settings.experimental-features = "nix-command flakes";
      # macOS equivalents of auto-optimise-store and nh clean on the Linux hosts.
      optimise.automatic = true;
      gc = {
        automatic = true;
        options = "--delete-older-than 4d";
      };
    };

    networking.hostName = "macboob";
    system.primaryUser = "edward";
    users.users.edward.home = "/Users/edward";

    programs.fish.enable = true;

    # GUI apps come from Homebrew so they are native .app bundles that update themselves.
    homebrew = {
      enable = true;
      brews = [
        # The mpv cask is disabled upstream.
        "mpv"
      ];
      casks = [
        "anki"
        "arduino-ide"
        "bitwarden"
        "gimp"
        "handy"
        "helium-browser"
        "iloader"
        "librewolf"
        "localsend"
        "ltspice"
        "obs"
        "obsidian"
        "spotify"
        "t3-code"
        "tailscale-app"
        "telegram-desktop"
        "ungoogled-chromium"
        "upscayl"
        "vesktop"
        "zoom"
      ];
    };

    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      backupFileExtension = "hm-backup";

      users.edward = {
        imports = with homeManager; [
          base
          stylix

          # Shell
          fish
          ohmyposh
          fastfetch
          tmux

          # Cli
          core-packages
          dev
          media-tools
          ios
          ani-cli
          codex
          claude-code
          agent-reach
          mcp
          ssh
          yt-dlp
          git
          yazi
          btop
          bat
          lazygit
          gowall
          cyberdrop-dl
          # hermes-agent: upstream pins one pnpm-deps hash that only matches Linux, so it fails to build on macOS.
          pomodoro

          # Editors
          neovim
          latex
          typst

          # Apps without a working Homebrew cask, plus apps with Nix-managed config
          kitty
          zathura
          spotify-player
          qbittorrent
          geogebra
          syncthing
          # Extensions and startpage for the helium-browser cask.
          helium
        ];

        _module.args.hostname = "macboob";

        # base hardcodes the Linux home path.
        home.homeDirectory = lib.mkForce "/Users/edward";

        home.sessionVariables = {
          EDITOR = "nvim";
          VISUAL = "nvim";
        };

        # Home Manager is applied by darwin-rebuild, so both aliases rebuild the system.
        programs.fish.shellAliases = {
          nrs = lib.mkForce rebuild;
          hms = lib.mkForce rebuild;
          nrb = lib.mkForce "echo 'nrb is NixOS-only; use nrs'";
          syu = lib.mkForce "nix flake update --flake ~/.dotnix && nrs";
          die = lib.mkForce "sudo shutdown -h now";
        };
      };
    };

    # Read the nix-darwin changelog before changing.
    system.stateVersion = 6;
  };
}
