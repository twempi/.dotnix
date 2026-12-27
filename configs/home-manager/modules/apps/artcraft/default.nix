{
  flake.modules.homeManager.artcraft = {pkgs, ...}: {
    home.packages = with pkgs; [
      photocraft
      vectorcraft
      pdfcraft
      lightcraft
      # Not in the binary cache for ARM, where its tests take far longer to compile than the app.
      (
        if stdenv.hostPlatform.isx86_64
        then cadcraft
        else cadcraft.overrideAttrs {doCheck = false;}
      )
      filmcraft
    ];
  };
}
