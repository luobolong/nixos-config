{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  extraPackages = import ../packages { inherit inputs pkgs; };
  cfg = config.programs.clash-verge;
in
{
  programs.clash-verge = {
    enable = true;
    package = extraPackages.clash-verge-rev;
    autoStart = false;
    serviceMode = true;
    group = "wheel";
  };

  # Backport the service changes from nixpkgs PR #567454 alongside 2.5.10.
  # The client and service share this lock even when the service is stopped.
  systemd.tmpfiles.rules = [
    "d /run/clash-verge-service 0755 root root -"
    "f /run/clash-verge-service/core-execution.lock 0660 root ${cfg.group} -"
  ];

  systemd.services.clash-verge = {
    # The client probes this name with systemctl before connecting.
    aliases = [ "clash-verge-service.service" ];
    serviceConfig = {
      RuntimeDirectory = lib.mkForce [ ];
      ReadWritePaths = [ "/run/clash-verge-service" ];
      # Allow the service to hand per-user IPC sockets to their owners.
      CapabilityBoundingSet = [ "CAP_FOWNER" ];
      SystemCallFilter = lib.mkAfter [ "@chown" ];
    };
  };
}
