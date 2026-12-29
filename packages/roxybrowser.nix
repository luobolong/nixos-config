{
  buildFHSEnv,
  dpkg,
  fetchurl,
  lib,
  stdenvNoCC,
}:
let
  pname = "roxybrowser";
  version = "4.1.6";
  src = fetchurl {
    # Upstream only serves the latest build and needs a nonempty visitorId.
    name = "RoxyBrowser_x64_${version}.deb";
    url = "https://dl.roxybrowser.com/app-download/Linux-64-latest?visitorId=nix&version=${version}";
    hash = "sha256-HSDReDx6gXwvJOFzSgD8whQCk/4cWI6Gt9oliq8khZE=";
  };
  app = stdenvNoCC.mkDerivation {
    inherit version src;
    pname = "${pname}-unwrapped";
    nativeBuildInputs = [ dpkg ];
    dontUnpack = true;
    dontFixup = true;
    installPhase = ''
      runHook preInstall
      dpkg-deb -x "$src" .
      mkdir -p "$out"
      mv opt/RoxyBrowser "$out/libexec"
      mv usr/share "$out/share"
      # Launch through the FHS wrapper and keep Chromium sandboxing enabled.
      substituteInPlace "$out/share/applications/roxybrowser.desktop" \
        --replace-fail 'Exec=/opt/RoxyBrowser/roxybrowser --no-sandbox --disable-setuid-sandbox' 'Exec=roxybrowser' \
        --replace-fail 'StartupWMClass=RoxyBrowser' 'StartupWMClass=roxybrowser'
      runHook postInstall
    '';
  };
in
# The client downloads additional browser engines outside the Nix store.
# Give those processes the same libraries as the bundled Electron client.
buildFHSEnv {
  inherit pname version src;
  runScript = "${app}/libexec/roxybrowser";
  extraInstallCommands = ''
    ln -s ${app}/share "$out/share"
  '';
  targetPkgs =
    pkgs: with pkgs; [
      alsa-lib
      at-spi2-core
      cairo
      cups
      dbus
      expat
      fontconfig
      freetype
      glib
      gtk3
      libappindicator
      libdrm
      libgbm
      libglvnd
      libnotify
      libpulseaudio
      libsecret
      libuuid
      libx11
      libxcb
      libxcomposite
      libxdamage
      libxext
      libxfixes
      libxkbcommon
      libxrandr
      libxscrnsaver
      libxtst
      nspr
      nss
      pango
      pipewire
      systemdLibs
      wayland
      xdg-utils
    ];
  meta = {
    description = "Browser profile manager";
    homepage = "https://roxybrowser.com";
    license = lib.licenses.unfree;
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
  };
}
