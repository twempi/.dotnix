{
  flake.modules.homeManager.pomodoro = {
    lib,
    pkgs,
    ...
  }: {
    # tomato-c needs ALSA, which is Linux-only.
    home.packages = with pkgs; [pom] ++ lib.optionals stdenv.hostPlatform.isLinux [tomato-c];
  };
}
