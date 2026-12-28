{inputs, ...}: {
  flake.modules.nixos.t480s-suwayomi = {pkgs, ...}: let
    suwayomiPort = 8080;
    extensionStoreUrl = "https://raw.githubusercontent.com/keiyoushi/extensions/repo/index.min.json";
  in {
    services.suwayomi-server = {
      enable = true;

      package = inputs.twempi.packages.${pkgs.stdenv.hostPlatform.system}.suwayomi-server;

      # Tailscale Serve exposes it, so don't open this on LAN/Wi-Fi.
      openFirewall = false;

      settings.server = {
        ip = "127.0.0.1";
        port = suwayomiPort;
        kcefEnabled = false;

        flareSolverrEnabled = true;
        flareSolverrUrl = "http://127.0.0.1:8191";
        flareSolverrTimeout = 60;
        flareSolverrSessionName = "suwayomi";
        flareSolverrSessionTtl = 15;
        flareSolverrAsResponseFallback = true;

        webUIEnabled = true;
        initialOpenInBrowserEnabled = true;
        webUIInterface = "browser";
        webUIFlavor = "WebUI";
        webUIChannel = "bundled";
        # Disable scheduled WebUI update checks; retain bundled assets with the server release.
        webUIUpdateCheckInterval = 0;

        # Keep the legacy setting in sync with the v2.3 extension store setting.
        extensionRepos = [
          extensionStoreUrl
        ];
        extensionStores = [
          extensionStoreUrl
        ];
      };
    };

    services.flaresolverr = {
      enable = true;
      port = 8191;
      openFirewall = false;
    };

    # Suwayomi serves the WebUI from /tmp for the lifetime of the process.
    # Keep tmpfiles from aging out assets for pages that are used infrequently.
    systemd.tmpfiles.rules = [
      "x /tmp/Tachidesk/webUI-serve - - - -"
    ];

    systemd.services.tailscale-serve-suwayomi = import ../_tailscale-serve-service.nix {
      inherit pkgs;
      name = "suwayomi";
      description = "Expose Suwayomi as a Tailscale Service";
      port = suwayomiPort;
    };
  };
}
