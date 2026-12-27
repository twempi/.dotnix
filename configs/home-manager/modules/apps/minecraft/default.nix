{
  flake.modules.homeManager.minecraft = {
    lib,
    pkgs,
    ...
  }: {
    home.packages = with pkgs;
      [
        prismlauncher
        (lib.meta.lowPrio jdk8)
        jdk21
      ]
      # No ARM Linux build.
      ++ lib.optionals stdenv.hostPlatform.isx86_64 [lunar-client];
  };
}
