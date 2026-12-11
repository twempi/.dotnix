{
  flake.modules.nixos.t480s-hermes-agent = {pkgs, ...}: {
    # The gateway's web app (port must match webapp.port in the Home Manager module).
    systemd.services.tailscale-serve-hermes = import ../_tailscale-serve-service.nix {
      inherit pkgs;
      name = "hermes";
      description = "Expose the Hermes web app as a Tailscale Service";
      port = 9119;
    };

    # Read by the Home Manager activation of t480s-hermes-agent, which runs as edward.
    sops.secrets.hermes_env = {
      sopsFile = ../../../../../../../secrets/hermes.yaml;
      owner = "edward";
    };

    # The Hermes gateway is a user service; keep it running without a login session.
    users.users.edward.linger = true;
  };
}
