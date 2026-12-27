{
  config,
  hostname,
  inputs,
  pkgs,
  startpageOrigin,
}: let
  # twempi has no aarch64-linux packages output, but its overlay builds there.
  startpage = inputs.twempi.packages.${pkgs.stdenv.hostPlatform.system}.startpage or (inputs.twempi.overlays.default pkgs pkgs).startpage;
in
  # Only pass arguments the pinned twempi package accepts, so `hostname`
  # switches on by itself once the twempi lock includes it.
  startpage.override (builtins.intersectAttrs (pkgs.lib.functionArgs startpage.override) {
    colors = config.lib.stylix.colors;
    fontFamily = config.stylix.fonts.monospace.name;
    sansFontFamily = config.stylix.fonts.sansSerif.name;
    inherit hostname startpageOrigin;
  })
