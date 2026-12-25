{
  inputs,
  pkgs,
  ...
}:
let
  inherit (import ../packages { inherit inputs pkgs; }) clash-verge-rev;
  group = "wheel";
in
{
  environment.systemPackages = [ clash-verge-rev ];

  # The client and service share this lock even when the service is stopped.
  systemd.tmpfiles.rules = [
    "d /run/clash-verge-service 0755 root root -"
    "f /run/clash-verge-service/core-execution.lock 0660 root ${group} -"
  ];

  systemd.services.clash-verge = {
    description = "Clash Verge Service Mode";
    wantedBy = [ "multi-user.target" ];
    # The client probes this name with systemctl before connecting.
    aliases = [ "clash-verge-service.service" ];
    serviceConfig = {
      ExecStart = "${clash-verge-rev}/bin/clash-verge-service";
      Restart = "on-failure";
      Group = group;
      StateDirectory = "clash-verge-service";
      ReadWritePaths = [ "/run/clash-verge-service" ];

      ProtectSystem = "strict";
      NoNewPrivileges = true;
      ProtectHostname = true;
      ProtectProc = "invisible";
      ProcSubset = "pid";
      SystemCallArchitectures = "native";
      PrivateTmp = true;
      PrivateMounts = true;
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectKernelLogs = true;
      ProtectControlGroups = true;
      LockPersonality = true;
      RestrictRealtime = true;
      ProtectClock = true;
      MemoryDenyWriteExecute = true;
      RestrictSUIDSGID = true;
      RestrictNamespaces = "~user cgroup mnt uts";
      RestrictAddressFamilies = "AF_INET AF_INET6 AF_NETLINK AF_PACKET AF_UNIX";
      # CAP_FOWNER and @chown let the service hand IPC sockets to their owners.
      CapabilityBoundingSet = [
        "CAP_NET_ADMIN CAP_NET_RAW CAP_SYS_ADMIN CAP_DAC_OVERRIDE CAP_SETUID CAP_SETGID CAP_CHOWN CAP_MKNOD"
        "CAP_FOWNER"
      ];
      SystemCallFilter = [
        "~@aio @chown @clock @cpu-emulation @debug @keyring @memlock @module @mount @obsolete @pkey @privileged @raw-io @reboot @sandbox @setuid @swap @timer"
        "@chown"
      ];
      SystemCallErrorNumber = "EPERM";
    };
  };
}
