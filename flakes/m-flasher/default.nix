{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  makeWrapper,
  libxkbcommon,
  wayland,
  xkeyboardconfig,
  libGL,
  libx11,
  libxcursor,
  libxi,
  libxrandr,
}:
rustPlatform.buildRustPackage {
  pname = "m-flasher";
  version = "0.13.0";

  src = fetchFromGitHub {
    owner = "jvitkauskas";
    repo = "m-flasher";
    rev = "018e3de02f7395f576a5b49f183102e045d09535";
    hash = "sha256-hXFqh9OKWQ5jd+e9kI7ueGagIZv9VJ+x+OwTM67gv2I=";
  };

  cargoHash = "sha256-1s80ZGietzHDv+NrQdSdYPzg9QWETyeoVwDHcvuLtlk=";

  nativeBuildInputs = [
    pkg-config
    makeWrapper
  ];
  buildInputs = [
    libxkbcommon
    wayland
    libGL
    libx11
    libxcursor
    libxi
    libxrandr
  ];

  postInstall = ''
    install -Dm644 linux/package/io.github.jvitkauskas.m-flasher.desktop \
      "$out/share/applications/io.github.jvitkauskas.m-flasher.desktop"
    install -Dm644 linux/m-flasher.png \
      "$out/share/icons/hicolor/256x256/apps/io.github.jvitkauskas.m-flasher.png"
    install -Dm644 linux/70-m-flasher.rules \
      "$out/lib/udev/rules.d/70-m-flasher.rules"
    install -Dm644 linux/package/m-flasher.1 \
      "$out/share/man/man1/m-flasher.1"
    install -Dm644 linux/package/io.github.jvitkauskas.m-flasher.metainfo.xml \
      "$out/share/metainfo/io.github.jvitkauskas.m-flasher.metainfo.xml"
  '';

  postFixup = ''
    wrapProgram "$out/bin/m-flasher" \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath [ wayland ]}" \
      --set XKB_CONFIG_ROOT "${xkeyboardconfig}/share/X11/xkb"
  '';

  meta = {
    description = "Back up, restore, and flash M-VAVE FM-1 and SMK-37 devices";
    homepage = "https://github.com/jvitkauskas/m-flasher";
    license = lib.licenses.mit;
    mainProgram = "m-flasher";
    platforms = lib.platforms.linux;
  };
}
