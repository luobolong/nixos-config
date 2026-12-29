{
  buildGoModule,
  fetchFromGitHub,
  lib,
  makeWrapper,
}:
buildGoModule (finalAttrs: {
  pname = "vasmax";
  version = "2.2.10";
  src = fetchFromGitHub {
    owner = "jungann2";
    repo = "vasmax";
    tag = "v${finalAttrs.version}";
    hash = "sha256-GvNwAoCQr8xxf6dRy6Sf+L9rkOcFD3JD/uHHSbH4VIo=";
  };
  vendorHash = "sha256-azREMM765ayEZXT/Ra6etcIMQ1ofUpEbdfXRKxZdkVI=";
  postPatch = ''
    # VasmaX recreates the selected units on startup. Avoid writing to
    # NixOS's /etc/systemd/system or stopping unrelated system services.
    substituteInPlace internal/{core,rollback}/manager.go \
      --replace-fail '/etc/systemd/system/' '/run/systemd/system/' \
      --replace-fail '"systemctl", "enable",' '"systemctl", "--runtime", "enable",' \
      --replace-fail '"systemctl", "disable",' '"systemctl", "--runtime", "disable",'
    substituteInPlace internal/core/xray.go internal/rollback/manager.go \
      --replace-fail 'xray.service' 'vasmax-xray.service'
    substituteInPlace internal/core/singbox.go internal/rollback/manager.go \
      --replace-fail 'sing-box.service' 'vasmax-sing-box.service'
    substituteInPlace internal/menu/monitor.go \
      --replace-fail '"restart", "xray"' '"restart", "vasmax-xray"'
    substituteInPlace internal/core/manager.go \
      --replace-fail '"killall", "-USR1", "xray"' '"systemctl", "kill", "--signal=USR1", m.xray.ServiceName'
    # Keep binaries installed by the menu, their backups and GeoData together.
    substituteInPlace internal/core/{xray,singbox,geodata}.go internal/rollback/manager.go \
      internal/menu/monitor.go internal/traffic/xray_stats.go \
      --replace-fail '"/usr/local/' '"/var/lib/vasmax/'
    substituteInPlace internal/menu/main.go \
      --replace-fail 'm.updateSelf()' 'PrintInfo("请通过 NixOS 配置更新 VasmaX")' \
      --replace-fail 'm.uninstallSelf()' 'PrintInfo("请通过 NixOS 配置卸载 VasmaX")'
  '';
  subPackages = [ "cmd/vasmax" ];
  ldflags = [
    "-s"
    "-w"
    "-X main.version=${finalAttrs.version}"
  ];

  nativeBuildInputs = [ makeWrapper ];
  postInstall = ''
    mv "$out/bin/vasmax" "$out/bin/VasmaX"
    makeWrapper "$out/bin/VasmaX" "$out/bin/vasmax" --add-flags --menu
  '';

  meta = {
    description = "Xray and sing-box node manager with Xboard-Plus integration";
    homepage = "https://github.com/jungann2/vasmax";
    license = lib.licenses.agpl3Only;
    mainProgram = "vasmax";
    platforms = lib.platforms.linux;
  };
})
