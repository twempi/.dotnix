{
  flake.modules.nixos.cachix = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cacheName = "twempi";
    cacheUrl = "https://${cacheName}.cachix.org";
    cachePublicKey = "twempi.cachix.org-1:pF58M/DIEWsxFOeP6mXqRPxzHxcymwqvxrIcBSQU7Ik=";

    secretFile = ../../../../../secrets/cachix.yaml;
    hasCachixSecret = builtins.pathExists secretFile;
    tokenPath =
      if hasCachixSecret
      then config.sops.secrets.cachix_twempi_token.path
      else "/run/secrets/cachix_twempi_token";

    cachixDaemon = pkgs.writeShellApplication {
      name = "cachix-daemon";

      runtimeInputs = [
        pkgs.cachix
        pkgs.coreutils
      ];

      text =
        ''
          token_file="${tokenPath}"
          cache_name="${cacheName}"
        ''
        + builtins.readFile ./daemon.sh;
    };

    cachixPostBuildHook = pkgs.writeShellApplication {
      name = "cachix-post-build-hook";

      runtimeInputs = [
        pkgs.cachix
        pkgs.coreutils
      ];

      text = builtins.readFile ./post-build-hook.sh;
    };
  in {
    environment.systemPackages = with pkgs; [
      cachix
      sops
    ];

    sops = lib.mkIf hasCachixSecret {
      defaultSopsFile = secretFile;

      age.sshKeyPaths = [
        "/etc/ssh/ssh_host_ed25519_key"
      ];

      secrets.cachix_twempi_token = {
        owner = "root";
        group = "root";
        mode = "0400";
      };
    };

    systemd.services.cachix-daemon = {
      description = "Upload locally built Nix store paths to Cachix";
      wantedBy = ["multi-user.target"];
      wants = ["network-online.target"];
      after = ["network-online.target"];
      environment.HOME = "/var/lib/cachix-daemon";
      restartTriggers = lib.optional hasCachixSecret secretFile;

      unitConfig.ConditionPathExists = tokenPath;

      serviceConfig = {
        Type = "simple";
        ExecStart = lib.getExe cachixDaemon;
        Restart = "always";
        RestartSec = "10s";
        RuntimeDirectory = "cachix-daemon";
        RuntimeDirectoryMode = "0700";
        StateDirectory = "cachix-daemon";
      };
    };

    nix.settings = {
      post-build-hook = lib.getExe cachixPostBuildHook;

      extra-substituters = [
        "https://nix-community.cachix.org"
        "https://hyprland.cachix.org"
        "https://comfyui.cachix.org"
        "https://noctalia.cachix.org"
        cacheUrl
      ];

      extra-trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
        "comfyui.cachix.org-1:33mf9VzoIjzVbp0zwj+fT51HG0y31ZTK3nzYZAX0rec="
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
        cachePublicKey
      ];

      trusted-substituters = [
        "https://nix-community.cachix.org"
        "https://hyprland.cachix.org"
        "https://comfyui.cachix.org"
        "https://noctalia.cachix.org"
        cacheUrl
      ];
    };
  };
}
