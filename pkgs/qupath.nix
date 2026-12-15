# QuPath isn't in nixpkgs. Run the upstream Linux build (bundled JRE + JavaFX)
# in an FHS env with the GTK/GL/X11 libs JavaFX and its native plugins load.
{
  lib,
  stdenvNoCC,
  fetchurl,
  buildFHSEnv,
  makeDesktopItem,
}:
let
  version = "0.7.1";

  dist = stdenvNoCC.mkDerivation {
    pname = "qupath-dist";
    inherit version;
    src = fetchurl {
      url = "https://github.com/qupath/qupath/releases/download/v${version}/QuPath-v${version}-Linux.tar.xz";
      hash = "sha256-WJKtKD2bV0NxBksmzHwL5j1cTGfTZXawby/jhX6zCj8=";
    };
    dontBuild = true;
    dontFixup = true;
    installPhase = ''
      mkdir -p $out
      cp -r . $out/
    '';
  };

  desktopItem = makeDesktopItem {
    name = "qupath";
    desktopName = "QuPath";
    comment = "Bioimage analysis and whole slide image viewer";
    exec = "qupath %F";
    icon = "${dist}/lib/QuPath.png";
    categories = [
      "Graphics"
      "Science"
      "Biology"
    ];
  };
in
buildFHSEnv {
  pname = "qupath";
  inherit version;

  targetPkgs =
    pkgs: with pkgs; [
      # JavaFX (glass/prism/media/web)
      gtk3
      glib
      pango
      cairo
      gdk-pixbuf
      atk
      freetype
      fontconfig
      libGL
      alsa-lib
      ffmpeg
      xorg.libX11
      xorg.libXext
      xorg.libXi
      xorg.libXrender
      xorg.libXtst
      xorg.libXxf86vm
      xorg.libXrandr
      xorg.libXcursor
      # JavaCPP / OpenCV / OpenSlide natives unpacked at runtime
      stdenv.cc.cc.lib
      zlib
      libxml2
      sqlite
    ];

  runScript = "${dist}/bin/QuPath";

  extraInstallCommands = ''
    mkdir -p $out/share/applications
    cp ${desktopItem}/share/applications/* $out/share/applications/
  '';

  meta = {
    description = "Bioimage analysis and whole slide image viewer";
    homepage = "https://qupath.github.io";
    license = lib.licenses.gpl3Only;
    mainProgram = "qupath";
    platforms = [ "x86_64-linux" ];
  };
}
