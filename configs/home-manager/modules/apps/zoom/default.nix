{
  flake.modules.homeManager.zoom = {
    lib,
    pkgs,
    ...
  }: {
    # No ARM Linux build.
    home.packages = with pkgs;
      lib.optionals stdenv.hostPlatform.isx86_64 [
        zoom-us
      ];
  };
}
