{
  config,
  inputs,
  pkgs,
  ...
}:
let
  inherit (import ../packages { inherit inputs pkgs; }) xboard-plus;
  inherit (xboard-plus) php;
  src = "${xboard-plus}/share/php/xboard-plus";
  redis = config.services.redis.servers.xboard-plus;
  serviceConfig = {
    User = "xboard-plus";
    Group = "xboard-plus";
    SupplementaryGroups = [ redis.group ];
    WorkingDirectory = "/var/lib/xboard-plus";
    StateDirectory = "xboard-plus";
    StateDirectoryMode = "0700";
    UMask = "0077";
    PrivateTmp = true;
    NoNewPrivileges = true;
    ProtectSystem = "strict";
    ProtectHome = true;
  };
  artisan = command: {
    requires = [ "xboard-plus-setup.service" ];
    after = [ "xboard-plus-setup.service" ];
    restartTriggers = [ xboard-plus ];
    path = [
      php
      pkgs.procps
    ];
    serviceConfig = serviceConfig // {
      ExecStart = "${php}/bin/php artisan ${command}";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
in
{
  users.groups.xboard-plus = { };
  users.users.xboard-plus = {
    isSystemUser = true;
    group = "xboard-plus";
  };
  services.redis.servers.xboard-plus = {
    enable = true;
    port = 0;
  };

  systemd.services = {
    xboard-plus-setup = {
      description = "Prepare Xboard-Plus and migrate its SQLite database";
      requires = [ "redis-xboard-plus.service" ];
      after = [ "redis-xboard-plus.service" ];
      path = [ php ];
      serviceConfig = serviceConfig // {
        Type = "oneshot";
        RemainAfterExit = true;
        TimeoutStartSec = 120;
      };
      environment = {
        ENABLE_SQLITE = "true";
        REDIS_SOCKET = redis.unixSocket;
        ADMIN_ACCOUNT = "admin@xboard.invalid";
      };
      script = ''
        # Laravel resolves its writable base directory from artisan and bootstrap/app.php.
        src=${src}
        mkdir -p bootstrap/cache public/theme storage/app/public .docker/.data
        ln -sfn "$src"/{app,config,database,plugins,resources,routes,theme,vendor,composer.json,composer.lock} .
        install -m600 "$src"/artisan .
        install -m600 "$src"/bootstrap/app.php bootstrap/
        cp -r --no-preserve=mode "$src"/storage/. storage/
        ln -sfn "$src"/public/assets public/
        ln -sfn ../storage/app/public public/storage

        # The installer prints a random admin password and URL. Keep both out of the journal.
        if [ ! -s .env ] && [ ! -s .docker/.data/database.sqlite ]; then
          sed 's|^APP_URL=.*|APP_URL=http://127.0.0.1:7001|' "$src"/.env.example > .env.example
          php artisan xboard:install --no-interaction > initial-admin.txt 2>&1
        fi
        if ! grep -qx 'INSTALLED=1' .env || [ ! -s .docker/.data/database.sqlite ]; then
          echo "Incomplete Xboard-Plus setup. Check /var/lib/xboard-plus/initial-admin.txt." >&2
          exit 1
        fi
        php artisan config:clear
        php artisan package:discover
        php artisan migrate --force
        php artisan view:clear
      '';
    };

    xboard-plus = artisan "octane:start --host=127.0.0.1 --port=7001 --workers=2 --task-workers=1" // {
      description = "Xboard-Plus panel";
      wantedBy = [ "multi-user.target" ];
      wants = [
        "xboard-plus-horizon.service"
        "xboard-plus-ws.service"
      ];
    };
    xboard-plus-horizon = artisan "horizon" // {
      description = "Xboard-Plus queue workers";
      partOf = [ "xboard-plus.service" ];
    };
    xboard-plus-ws = artisan "ws-server start --host=127.0.0.1 --port=8076" // {
      description = "Xboard-Plus node WebSocket server";
      partOf = [ "xboard-plus.service" ];
    };
  };
}
