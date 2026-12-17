{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  wrapGAppsHook3,
  makeWrapper,
  asar,
  binutils,
  alsa-lib,
  at-spi2-core,
  bash,
  cairo,
  coreutils,
  cups,
  dbus,
  expat,
  glib,
  gtk3,
  libgbm,
  libglvnd,
  libx11,
  libxcb,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxkbcommon,
  libxrandr,
  nspr,
  nss,
  pango,
  systemd,
  util-linux,
  xdg-utils,
  zstd,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "balena-etcher";
  version = "2.1.12";

  src = fetchurl {
    url = "https://github.com/balena-io/etcher/releases/download/v${finalAttrs.version}/balena-etcher_${finalAttrs.version}_amd64.deb";
    hash = "sha256-EhDdTHCHRuF2BXXwxlz6YAvENadZRxFl7ajDbjCLRik=";
  };

  nativeBuildInputs = [
    asar
    autoPatchelfHook
    binutils
    makeWrapper
    wrapGAppsHook3
    zstd
  ];
  buildInputs = [
    alsa-lib
    at-spi2-core
    cairo
    cups
    dbus
    expat
    glib
    gtk3
    libgbm
    libglvnd
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxkbcommon
    libxrandr
    nspr
    nss
    pango
    stdenv.cc.cc.lib
    systemd
  ];

  dontWrapGApps = true;
  dontStrip = true;

  unpackPhase = ''
    runHook preUnpack
    ar p "$src" data.tar.zst | tar --zstd -xf -
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin" "$out/lib" "$out/share"
    cp -r usr/lib/balena-etcher "$out/lib/"
    cp -r usr/share/{applications,pixmaps} "$out/share/"
    app="$out/lib/balena-etcher"
    # The vendor includes a dangling build-machine symlink and a setuid helper.
    # Use Chromium's namespace sandbox instead of the setuid helper.
    rm "$app/balena-etcher" "$app/chrome-sandbox"

    # Etcher normally discovers pkexec and bash at fixed FHS paths.
    # Use NixOS's polkit wrapper when present, with the normal Linux fallback.
    asar extract "$app/resources/app.asar" app-src
    substituteInPlace app-src/.webpack/renderer/main_window/index.js \
      --replace-fail '"/usr/bin/kdesudo","/usr/bin/pkexec"' '"/run/wrappers/bin/pkexec","/usr/bin/pkexec"' \
      --replace-fail '"/bin/bash"' '"${lib.getExe bash}"'
    rm -r "$app/resources/app.asar.unpacked"
    asar pack app-src "$app/resources/app.asar" --unpack '*.node'
    test -f "$app/resources/app.asar.unpacked/.webpack/renderer/native_modules/prebuilds/linux-x64/node.napi.node"
    runHook postInstall
  '';

  preFixup = ''
    addAutoPatchelfSearchPath "$out/lib/balena-etcher"

    # etcher-util is a pkg-packed Node executable; patchelf changes the file
    # layout that pkg uses to locate its embedded payload. Keep the vendor ELF
    # intact and restore it after autoPatchelf has processed the other binaries.
    cp "$out/lib/balena-etcher/resources/etcher-util" "$TMPDIR/etcher-util"
    restoreEtcherUtil() {
      cp "$TMPDIR/etcher-util" "$out/lib/balena-etcher/resources/etcher-util"
      chmod 0555 "$out/lib/balena-etcher/resources/etcher-util"
    }
    postFixupHooks+=(restoreEtcherUtil)

    makeWrapper "$out/lib/balena-etcher/etcher" "$out/bin/balena-etcher" \
      "''${gappsWrapperArgs[@]}" \
      --prefix PATH : ${
        lib.makeBinPath [
          coreutils
          util-linux
          xdg-utils
        ]
      } \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ libglvnd ]} \
      --add-flags "--disable-setuid-sandbox --ozone-platform=x11"
  '';

  meta = {
    description = "Flash OS images to SD cards and USB drives";
    homepage = "https://etcher.balena.io/";
    license = lib.licenses.asl20;
    mainProgram = "balena-etcher";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
