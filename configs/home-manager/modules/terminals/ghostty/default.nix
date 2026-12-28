{
  flake.modules.homeManager.ghostty = {
    lib,
    pkgs,
    ...
  }: let
    inherit (pkgs.stdenv.hostPlatform) isDarwin;
  in {
    stylix.targets.ghostty = {
      enable = isDarwin;
      fonts.override.sizes.terminal = 12;
      opacity.override.terminal = 1.0;
    };

    programs.ghostty = {
      # Terminal on macOS only; the Linux hosts use kitty.
      enable = isDarwin;
      package = lib.mkIf isDarwin pkgs.ghostty-bin;

      settings = lib.mkMerge [
        {
          window-decoration = "auto";
          window-padding-balance = true;
          window-padding-x = 10;
          window-padding-y = 10;
          window-inherit-working-directory = false;
          confirm-close-surface = false;

          # startup / launch behavior
          quit-after-last-window-closed = false;
          clipboard-read = "ask";
          clipboard-write = "allow";
          copy-on-select = false;

          keybind = [
            "ctrl+shift+k=new_split:up"
            "ctrl+shift+j=new_split:down"
            "ctrl+shift+l=new_split:right"
            "ctrl+shift+h=new_split:left"
            "ctrl+shift+n=new_tab"
          ];
        }

        (lib.mkIf (!isDarwin) {
          font-family = "Geist Mono";
          font-size = 12;
          background-opacity = 0.8;
          background-blur = true;
          gtk-single-instance = true;
        })

        (lib.mkIf isDarwin {
          # Standard macOS title bar with its buttons.
          macos-titlebar-style = "native";
          # Nix updates the app.
          auto-update = "off";
          # The other hosts don't know the xterm-ghostty terminal type.
          shell-integration-features = "ssh-env";

          # Linux copy and paste keys, on top of Cmd+C and Cmd+V.
          keybind = [
            "ctrl+shift+c=copy_to_clipboard"
            "ctrl+shift+v=paste_from_clipboard"
          ];
        })
      ];

      clearDefaultKeybinds = false;
      installVimSyntax = true;
      installBatSyntax = true;
      enableBashIntegration = true;
      enableZshIntegration = true;
      enableFishIntegration = true;
    };
  };
}
