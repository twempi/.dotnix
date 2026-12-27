# The amane CLI as its own flake.nix builds it, for systems that flake has no output for.
{
  amaneSource,
  lib,
  rustPlatform,
  cargo,
  makeWrapper,
  pkg-config,
  rustc,
  stdenv,
  expat,
  fontconfig,
  freetype,
  libpulseaudio,
  libxkbcommon,
  linux-pam,
  vulkan-loader,
  wayland,
}: let
  libraries = [
    fontconfig
    freetype
    expat
    wayland
    libxkbcommon
    vulkan-loader
    libpulseaudio
    linux-pam
  ];
in
  rustPlatform.buildRustPackage {
    pname = "amane";
    version = "0.1.2";

    src = amaneSource;
    cargoLock.lockFile = "${amaneSource}/Cargo.lock";
    cargoBuildFlags = ["-p" "amane-cli"];

    # The workspace tests need a running compositor.
    doCheck = false;

    nativeBuildInputs = [pkg-config makeWrapper];
    buildInputs = libraries;

    # The CLI runs cargo on the user's config, so it carries its own toolchain.
    postFixup = ''
      wrapProgram $out/bin/amane \
        --prefix PATH : ${lib.makeBinPath [cargo rustc pkg-config stdenv.cc]} \
        --prefix PKG_CONFIG_PATH : ${lib.makeSearchPathOutput "dev" "lib/pkgconfig" libraries} \
        --prefix LIBRARY_PATH : ${lib.makeLibraryPath [linux-pam]} \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [vulkan-loader wayland]}
    '';
  }
