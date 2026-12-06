{ lib, pkgs, ... }:
let
  frontendVersion = "2.34.6";
  frontendRelease = pkgs.fetchzip {
    name = "sub-store-frontend-${frontendVersion}";
    url = "https://github.com/sub-store-org/Sub-Store-Front-End/releases/download/${frontendVersion}/dist.zip";
    hash = "sha256-KvnWcbpqWUcypPvqBwdr7gr+3VPNm3TBgAsweKYh9ys=";
  };
  frontend = pkgs.runCommand "sub-store-frontend-local-${frontendVersion}" { } ''
    mkdir -p "$out"
    cp -R ${frontendRelease}/. "$out/"
    chmod u+w "$out" "$out/index.html" "$out/sw.js"

    substituteInPlace "$out/index.html" --replace-fail '<head>' '<head>
      <script>
        const url = new URL(window.location.href);
        if (localStorage.getItem("backendConfigured") !== "true" &&
            !url.searchParams.has("api") && !url.searchParams.has("magicpath")) {
          url.searchParams.set("api", url.origin);
          window.history.replaceState(window.history.state, "", url);
        }
      </script>'

    # Refresh the precached HTML when an existing browser updates its service worker.
    releaseRevision=$(md5sum ${frontendRelease}/index.html | cut -d " " -f 1)
    localRevision=$(md5sum "$out/index.html" | cut -d " " -f 1)
    substituteInPlace "$out/sw.js" --replace-fail \
      "\"index.html\",revision:\"$releaseRevision\"" "\"index.html\",revision:\"$localRevision\""
  '';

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
