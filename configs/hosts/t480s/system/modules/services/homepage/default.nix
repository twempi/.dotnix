{
  flake.modules.nixos.t480s-homepage = {pkgs, ...}: let
    homepagePort = 8082;
    url = name: port: "https://${name}.tailae03d0.ts.net:${toString port}";
  in {
    services.homepage-dashboard = {
      enable = true;
      listenPort = homepagePort;
      allowedHosts = "home.tailae03d0.ts.net:${toString homepagePort},localhost:${toString homepagePort}";

      services = [
        {
          Media = [
            {
              Jellyfin = {
                href = url "jellyfin" 8096;
                icon = "jellyfin.png";
              };
            }
            {
              Sonarr = {
                href = url "sonarr" 8989;
                icon = "sonarr.png";
              };
            }
            {
              Prowlarr = {
                href = url "prowlarr" 9696;
                icon = "prowlarr.png";
              };
            }
            {
              qBittorrent = {
                href = url "qbittorrent" 8081;
                icon = "qbittorrent.png";
              };
            }
            {
              Suwayomi = {
                href = url "suwayomi" 8080;
                icon = "suwayomi.png";
              };
            }
          ];
        }
        {
          Apps = [
            {
              Immich = {
                href = url "immich" 2283;
                icon = "immich.png";
              };
            }
            {
              Vaultwarden = {
                href = url "vaultwarden" 8222;
                icon = "vaultwarden.png";
              };
            }
            {
              Sure = {
                href = url "sure" 3000;
                icon = "sure.png";
              };
            }
            {
              KalshiBot = {
                href = url "kalshi-trader" 8787;
                icon = "kalshi.png";
              };
            }
          ];
        }
      ];
    };

    systemd.services.tailscale-serve-homepage = import ../_tailscale-serve-service.nix {
      inherit pkgs;
      name = "home";
      description = "Expose Homepage as a Tailscale Service";
      port = homepagePort;
    };
  };
}
