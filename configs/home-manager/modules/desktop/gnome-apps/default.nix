{
  flake.modules.homeManager.gnome-apps = {pkgs, ...}: {
    home.packages = with pkgs; [
      eog
      gnome-calculator
    ];
  };
}
