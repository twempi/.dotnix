{inputs, ...}: {
  flake.modules.homeManager.helium = {
    config,
    hostname,
    lib,
    pkgs,
    ...
  }: let
    # The Mac installs Helium as a Homebrew cask, so only its data files apply there.
    inherit (pkgs.stdenv.hostPlatform) isLinux;

    startpageOrigin = "https://t480s.tailae03d0.ts.net";
    heliumProfileDir = "Profile";
    startpageDir = "${config.xdg.stateHome}/helium/startpage-extension";

    extensions = import ./_extensions {
      inherit config hostname inputs lib pkgs startpageDir startpageOrigin;
    };

    heliumFlags = [
      "--profile-directory=${heliumProfileDir}"
      "--force-dark-mode"
      "--load-extension=${lib.concatStringsSep "," (map toString extensions.unpackedPaths)}"
    ];

    heliumPackage = inputs.helium.packages.${pkgs.stdenv.hostPlatform.system}.helium;
    helium = heliumPackage.override {flags = heliumFlags;};

    # Theme colour lives in user prefs (not the Chromium policy) so each
    # theme-switcher specialisation can set it. Chromium stores the opaque
    # SkColor as a signed 32-bit int, hence the offset.
    themePreferencesFile = "${config.xdg.configHome}/helium/theme-preferences.json";
    themePreferences = {
      browser.theme = {
        user_color2 = lib.fromHexString config.lib.stylix.colors.base00 - 16777216;
        is_grayscale2 = false;
      };
      extensions.theme.id = "user_color_theme_id";
    };

    # Canvas Local Archive's native host also serves the Stylix palette to the
    # extension's side panel, so each theme-switcher specialisation reaches it.
    # Only arguments the pinned helper accepts are passed: older pins lack the theme ones.
    canvasArchiveHost = let
      pdfHost = inputs.twempi.lib.canvas-local-archive.pdfHost;
    in
      pdfHost (builtins.intersectAttrs (lib.functionArgs pdfHost) {
        inherit pkgs;
        colors = config.lib.stylix.colors;
        fonts = {
          sansSerif = config.stylix.fonts.sansSerif.name;
          monospace = config.stylix.fonts.monospace.name;
        };
        polarity = config.stylix.polarity;
      });

    profilePreferences = import ./_preferences.nix;

    # Helium reads Preferences only at startup and rewrites them on exit, so the
    # theme is merged in just before a fresh start rather than at activation.
    heliumLauncher = pkgs.writeShellApplication {
      name = "helium";
      runtimeInputs = [pkgs.coreutils pkgs.jq pkgs.procps];
      text = ''
        prefs_file="$HOME/.config/net.imput.helium/${heliumProfileDir}/Preferences"
        theme_file="${themePreferencesFile}"

        if [[ -f "$prefs_file" && -f "$theme_file" ]] && ! pgrep -f '/opt/helium/helium( |$)' >/dev/null; then
          if merged=$(jq -s '.[0] * .[1]' "$prefs_file" "$theme_file"); then
            printf '%s\n' "$merged" >"$prefs_file.tmp"
            mv "$prefs_file.tmp" "$prefs_file"
          fi
        fi

        exec ${helium}/bin/helium "$@"
      '';
    };
  in {
    imports = [inputs.helium.homeModules.default];

    programs.helium = lib.mkIf isLinux {
      enable = true;
      package = heliumPackage;
      flags = heliumFlags;
    };

    xdg.mimeApps = lib.mkIf isLinux {
      enable = true;
      defaultApplications = {
        "text/html" = "helium.desktop";
        "x-scheme-handler/http" = "helium.desktop";
        "x-scheme-handler/https" = "helium.desktop";
      };
    };

    # Takes priority over the programs.helium binary so every launch applies the theme.
    home.packages = lib.mkIf isLinux [(lib.hiPrio heliumLauncher)];

    xdg.desktopEntries.helium = lib.mkIf isLinux {
      name = "Helium";
      exec = "${heliumLauncher}/bin/helium %U";
      icon = "helium";
      terminal = false;
      categories = [
        "Network"
        "WebBrowser"
      ];
      mimeType = [
        "text/html"
        "x-scheme-handler/http"
        "x-scheme-handler/https"
      ];
    };

    xdg.configFile = lib.mkIf isLinux (
      extensions.webStore.configFiles
      # Native messaging host: Canvas Local Archive's PDF conversion and Stylix palette.
      // canvasArchiveHost.configFiles
      // {
        "helium/theme-preferences.json".text = builtins.toJSON themePreferences;
      }
    );

    # macOS keeps Chromium's user data dir, External Extensions included, in Application Support.
    # Canvas Local Archive is left out there: its private CRX only builds on Linux.
    home.file = lib.mkIf (!isLinux) (
      lib.mapAttrs' (name: lib.nameValuePair "Library/Application Support/${name}")
      (removeAttrs extensions.webStore.configFiles [
        "net.imput.helium/External Extensions/${inputs.twempi.lib.canvas-local-archive.extension.id}.json"
      ])
    );

    home.activation.heliumProfilePreferences = lib.mkIf isLinux (import ./_activation.nix {
      inherit heliumProfileDir lib pkgs profilePreferences;
    });

    # Real files, not a symlink: Chromium resolves symlinked extension paths at
    # load time and rejects resources that resolve outside the extension root.
    home.activation.heliumStartpage = lib.hm.dag.entryAfter ["writeBoundary"] ''
      startpage_dir=${lib.escapeShellArg startpageDir}

      run mkdir -p "$(dirname "$startpage_dir")"
      run rm -rf "$startpage_dir.new"
      run cp -rL --no-preserve=mode,ownership ${extensions.customStartpage} "$startpage_dir.new"
      run rm -rf "$startpage_dir"
      run mv "$startpage_dir.new" "$startpage_dir"
    '';
  };
}
