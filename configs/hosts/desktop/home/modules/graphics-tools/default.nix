{
  flake.modules.homeManager.desktop-graphics-tools = {pkgs, ...}: {
    home.packages = with pkgs; [
      mesa-demos
      nvidia-system-monitor-qt
      nvtop
      vulkan-tools
    ];
  };
}
