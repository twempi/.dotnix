{
  flake.modules.homeManager.core-packages = {
    lib,
    pkgs,
    ...
  }: {
    home.packages = with pkgs;
      [
        home-manager
        curl
        wget
        fd
        file
        fzf
        jq
        killall
        ncdu
        progress
        ripgrep
        tree
        unzip
        watch
        zip
        sl
        chntpw
        nix-prefetch-git
        trash-cli
      ]
      ++ lib.optionals stdenv.hostPlatform.isLinux [upower]
      ++ [eza];
  };
}
