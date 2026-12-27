{
  flake.modules.homeManager.ltspice = {
    lib,
    pkgs,
    ...
  }: {
    # No ARM Linux build.
    home.packages = with pkgs;
      lib.optionals stdenv.hostPlatform.isx86_64 [
        ltspice
      ];
  };
}
