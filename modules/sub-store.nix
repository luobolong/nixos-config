{ lib, pkgs, ... }:
let
  frontendVersion = "2.34.6";
  frontend = pkgs.fetchzip {
    name = "sub-store-frontend-${frontendVersion}";
    url = "https://github.com/sub-store-org/Sub-Store-Front-End/releases/download/${frontendVersion}/dist.zip";
    hash = "sha256-KvnWcbpqWUcypPvqBwdr7gr+3VPNm3TBgAsweKYh9ys=";
  };

  host = "127.0.0.1";
  port = "3001";
  stateDirectory = "sub-store";
in
{
  systemd.services.sub-store = {
    description = "Sub-Store subscription manager";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];

    environment = {
      SUB_STORE_BACKEND_API_HOST = host;
      SUB_STORE_BACKEND_API_PORT = port;
      SUB_STORE_BACKEND_MERGE = "true";
      SUB_STORE_FRONTEND_BACKEND_PATH = "/";
      SUB_STORE_FRONTEND_PATH = "${frontend}";
      SUB_STORE_CORS_ALLOWED_ORIGINS = "http://${host}:${port}";
      SUB_STORE_DATA_BASE_PATH = "/var/lib/${stateDirectory}";
    };

    serviceConfig = {
      ExecStart = lib.getExe pkgs.sub-store;
      DynamicUser = true;
      StateDirectory = stateDirectory;
      StateDirectoryMode = "0700";
      WorkingDirectory = "/var/lib/${stateDirectory}";
      Restart = "on-failure";
      RestartSec = "5s";
    };
  };
}
