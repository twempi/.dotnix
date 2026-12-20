{
  buildGoModule,
  fetchFromGitHub,
  lib,
  pkg-config,
  makeWrapper,
  libusb1,
  glib,
  gst_all_1,
}: let
  plugins = with gst_all_1; [gstreamer gst-plugins-base gst-plugins-good gst-plugins-bad gst-libav];
in
  buildGoModule {
    pname = "qvh";
    version = "0.6-beta-unstable-2023-05-04";

    src = fetchFromGitHub {
      owner = "danielpaulus";
      repo = "quicktime_video_hack";
      rev = "d81396e2e7758d98c2a594853b64f98b54a8a871";
      hash = "sha256-21gzqtsB52ACtFaeBV/DEi2oBlLWrJLm2+oNVaubofI=";
    };
    vendorHash = "sha256-C867AaDeosCgEg2UZXIzxBd2y/6lXGsO3ZMZ11MZHTo=";
    subPackages = ["."];

    nativeBuildInputs = [pkg-config makeWrapper];
    buildInputs = [libusb1 glib gst_all_1.gstreamer gst_all_1.gst-plugins-base];

    # `qvh gstreamer` builds its pipeline from h264parse (bad), avdec_h264 (libav) and autovideosink (good).
    postInstall = ''
      mv $out/bin/quicktime_video_hack $out/bin/qvh
      wrapProgram $out/bin/qvh --prefix GST_PLUGIN_SYSTEM_PATH_1_0 : ${lib.makeSearchPathOutput "lib" "lib/gstreamer-1.0" plugins}
    '';

    meta = {
      description = "Mirror an iOS device's screen over USB with Apple's QuickTime protocol";
      homepage = "https://github.com/danielpaulus/quicktime_video_hack";
      license = lib.licenses.mit;
      mainProgram = "qvh";
    };
  }
