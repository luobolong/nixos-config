{
  inputs,
  pkgs,
  ...
}:
let
  inherit (import ../packages { inherit inputs pkgs; }) vasmax;
  # Seed only on first use. The menu stores the node ID and panel token here.
  initialConfig = pkgs.writeText "vasmax-default.yaml" ''
    standalone: true
    api_host: http://127.0.0.1:7001
    lang: zh
    core_type: dual
    protocols: []
    log:
      level: info
      file_path: /var/log/vasmax/VasmaX.log
    audit:
      enabled: true
      file_path: /var/log/vasmax/audit.log
      max_size: 50
      max_files: 3
  '';
  tools = with pkgs; [
    bash
    curl
    iproute2
    jq
    openssl
    procps
    socat
    unzip
    wget
  ];
in
{
  environment.systemPackages = [ vasmax ] ++ tools;
  systemd.tmpfiles.rules = [
    "d /etc/vasmax 0700 root root -"
    "C /etc/vasmax/config.yaml 0600 root root - ${initialConfig}"
    "d /etc/vasmax/xray/conf 0700 root root -"
    "d /etc/vasmax/sing-box/conf/config 0700 root root -"
    "d /etc/vasmax/subscribe 0700 root root -"
    "d /etc/vasmax/subscribe_local 0700 root root -"
    "d /etc/vasmax/subscribe_remote 0700 root root -"
    "d /etc/vasmax/cache 0700 root root -"
    "d /etc/vasmax/tls 0700 root root -"
    "d /var/lib/vasmax 0700 root root -"
    "d /var/log/vasmax 0700 root root -"
  ];
  systemd.services.VasmaX = {
    description = "VasmaX node manager";
    after = [
      "network.target"
      "xboard-plus.service"
    ];
    wantedBy = [ "multi-user.target" ];
    path = tools;
    serviceConfig = {
      ExecStart = "${vasmax}/bin/VasmaX -c /etc/vasmax/config.yaml";
      Restart = "on-failure";
      RestartSec = 10;
      LimitNOFILE = 65535;
      UMask = "0077";
    };
  };
}
