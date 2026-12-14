{
  flake.modules.homeManager.protonvpn = {pkgs, ...}: {
    home.packages = with pkgs; [
      proton-vpn
    ];
  };
}
