{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.mihomo;
  defaultConfig = pkgs.writeText "mihomo-default.yaml" ''
    mixed-port: 7890
    allow-lan: false
    external-controller: 127.0.0.1:9090
    external-controller-cors:
      allow-origins:
        - http://127.0.0.1:9090
      allow-private-network: false
    mode: rule
    tun:
      enable: false
      auto-route: true
      auto-detect-interface: true
    rules:
      - MATCH,DIRECT
  '';
in
{
  boot.kernelModules = [ "tun" ];
  environment.systemPackages = [ cfg.package ];

  services.mihomo = {
    enable = true;
    configFile = "/etc/mihomo/config.yaml";
    tunMode = true;
    webui = pkgs.metacubexd;
  };

  systemd.services.mihomo.wantedBy = lib.mkForce [ ];
  systemd.tmpfiles.rules = [
    "d /etc/mihomo 0700 root root - -"
    "C ${cfg.configFile} 0600 root root - ${defaultConfig}"
  ];
}
