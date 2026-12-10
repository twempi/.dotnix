{
  flake.modules.nixos.uxplay = {pkgs, ...}: {
    environment.systemPackages = [pkgs.uxplay];

    # UxPlay registers its AirPlay service through Avahi.
    services.avahi.publish = {
      enable = true;
      userServices = true;
    };

    # Ports UxPlay uses when started with `-p`
    networking.firewall = {
      allowedTCPPorts = [7000 7001 7100];
      allowedUDPPorts = [6000 6001 7011];
    };
  };
}
