{inputs, ...}: {
  flake.modules.nixos.t480s-sure = {
    lib,
    pkgs,
    config,
    ...
  }: let
    surePort = 3000;
    sureRedisPort = 6380;
    sureEnv = "/var/lib/sure/sure.env";
  in {
    imports = [inputs.sure-nix.nixosModules.sure];

    services.sure = {
      enable = true;
      port = surePort;
      # Peer auth over the local socket, so no database password.
      databaseUrl = "postgresql:///sure?host=/run/postgresql";
      redisUrl = "redis://127.0.0.1:${toString sureRedisPort}/0";
      environmentFile = sureEnv;
      settings.APP_DOMAIN = "sure.tailae03d0.ts.net";
    };

    # Puma's default bind is 0.0.0.0; keep it on loopback like the other services.
    systemd.services.sure-web.serviceConfig.ExecStart =
      lib.mkForce "${config.services.sure.package}/bin/sure-web -b tcp://127.0.0.1:${toString surePort}";

    services.postgresql = {
      ensureDatabases = ["sure"];
      ensureUsers = [
        {
          name = "sure";
          ensureDBOwnership = true;
        }
      ];
    };

    services.redis.servers.sure = {
      enable = true;
      bind = "127.0.0.1";
      port = sureRedisPort;
    };

    # Generate SECRET_KEY_BASE once on the host instead of keeping it in sops.
    systemd.services.sure-secret = {
      description = "Sure: create SECRET_KEY_BASE";
      before = ["sure-setup.service"];
      requiredBy = ["sure-setup.service"];
      serviceConfig.Type = "oneshot";
      script = ''
        if [ ! -s ${sureEnv} ]; then
          umask 077
          echo "SECRET_KEY_BASE=$(${pkgs.openssl}/bin/openssl rand -hex 64)" > ${sureEnv}
          chown sure:sure ${sureEnv}
        fi
      '';
    };

    systemd.services.sure-setup = {
      after = ["postgresql-setup.service" "redis-sure.service"];
      requires = ["postgresql-setup.service" "redis-sure.service"];
    };

    systemd.services.tailscale-serve-sure = import ../_tailscale-serve-service.nix {
      inherit pkgs;
      name = "sure";
      description = "Expose Sure as a Tailscale Service";
      port = surePort;
    };
  };
}
