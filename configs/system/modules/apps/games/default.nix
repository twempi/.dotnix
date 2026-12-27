{
  flake.modules.nixos.games = {
    lib,
    pkgs,
    ...
  }: let
    inherit (pkgs.stdenv.hostPlatform) isx86_64;
  in {
    environment.systemPackages = with pkgs;
      [
        steam
        steam-unwrapped
        steam-run
      ]
      # No ARM Linux build.
      ++ lib.optionals isx86_64 [
        (lutris.override {
          extraPkgs = pkgs: [
            pkgs.wineWow64Packages.stable
            pkgs.winetricks
            # Lutris' default wine version is a Proton build, which it launches through umu
            pkgs.umu-launcher
          ];
        })
      ]
      ++ [
        mangohud
        heroic
      ];

    programs.steam = {
      enable = true;
      remotePlay.openFirewall = true;
      dedicatedServer.openFirewall = true;
      localNetworkGameTransfers.openFirewall = true;
      # On ARM these would replace the Proton that Aurora's Steam bundles.
      extraCompatPackages = with pkgs; lib.optionals isx86_64 [proton-ge-bin proton-cachyos-bin];
    };

    programs.gamescope.enable = true;

    programs.gamemode = {
      enable = true;
      enableRenice = true;
      settings.general = {
        renice = 10;
        softrealtime = "auto";
        ioprio = 0;
        inhibit_screensaver = 1;
        desiredgov = "performance";
      };
    };
  };
}
