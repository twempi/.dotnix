{
  bookmark_bar = {
    show_apps_shortcut = false;
    show_on_all_tabs = true;
    show_tab_groups = false;
  };

  homepage = "chrome://newtab/";
  homepage_is_newtabpage = true;

  session = {
    restore_on_startup = 5;
  };

  # Helium's own layout setting decides where tabs go; Chromium's vertical_tabs alone doesn't.
  helium.browser = {
    layout = 2; # 0 classic, 1 compact, 2 vertical, 3 dynamic
    show_avatar_button = false;
    show_media_button = false;
    show_vertical_tabs_collapse_button = false;
  };

  vertical_tabs = {
    collapsed_state = true;
    enabled = true;
    uncollapsed_width = 200;
  };

  # Only these show in the toolbar; without a list, every extension gets pinned.
  extensions.pinned_extensions = [
    "blockjmkbacgjkknlgpkjjiijinjdanf" # uBlock Origin, built into Helium
    "cnjifjpddelmedmihgijeibhnjfabmlf" # Obsidian Web Clipper
    "fcoeoabgfenejglbffodgkkbkcdhcgfn" # Claude
    "dhdgffkkebhmkfjojejmpbldmpobfkfo" # Tampermonkey
  ];

  webkit.webprefs.fonts = {
    standard.Zyyy = "Inter";
    sansserif.Zyyy = "Inter";
    serif.Zyyy = "Noto Serif";
    fixed.Zyyy = "JetBrainsMono Nerd Font Mono";
  };

  protocol_handler.allowed_origin_protocol_pairs = {
    "https://discord.com".discord = true;
    "https://discord.gg".discord = true;
  };
}
