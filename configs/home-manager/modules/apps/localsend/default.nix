{
  flake.modules.homeManager.localsend = {pkgs, ...}: {
    home.packages = [
      # The packaged wrapper quotes its LD_LIBRARY_PATH entry, so libz.so.1 is not found.
      (pkgs.localsend.overrideAttrs (old: {
        postFixup =
          (old.postFixup or "")
          + ''
            wrapProgram $out/bin/localsend_app --prefix LD_LIBRARY_PATH : ${pkgs.zlib}/lib
          '';
      }))
    ];
  };
}
