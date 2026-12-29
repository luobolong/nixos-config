{
  applyPatches,
  fetchFromGitHub,
  lib,
  php84,
}:
let
  # The gitlink points to the Plus fork, despite the URL in .gitmodules.
  admin = fetchFromGitHub {
    owner = "jungann2";
    repo = "Xboard-Plus-dist";
    rev = "51829731245de0b4b90f4fd9813b8d1a9b1ac4b8";
    hash = "sha256-vPWo/Dtb7imWtI1ImmmNOtJfFE0hjFr6cOdw13s8oVo=";
  };
in
php84.buildComposerProject2 {
  pname = "xboard-plus";
  version = "2026.03.22";
  src = applyPatches {
    src = fetchFromGitHub {
      owner = "jungann2";
      repo = "Xboard-Plus";
      rev = "6856dd7354142a46150c6071f27291ca46a0d8c1";
      hash = "sha256-CJcDOn2wijynCVga6I/YzrzB8kv0uccrMDFRrooCcMk=";
    };
    # Composer blocks the upstream Octane 2.11.0 pin on security advisories.
    postPatch = ''
      substituteInPlace composer.json --replace-fail '"laravel/octane": "2.11.*"' '"laravel/octane": "^2.11"'
    '';
  };
  composerLock = ./composer.lock;
  vendorHash = "sha256-if9DC9dtD1Srk19ze9ZtZE3D+lAXn1EZydmoinIEspw=";

  # Allow the non-interactive installer to use the NixOS Redis socket.
  postPatch = ''
    substituteInPlace app/Console/Commands/XboardInstall.php \
      --replace-fail "if (\$isDocker == 'true' &&" "if (getenv('REDIS_SOCKET') || \$isDocker == 'true' &&" \
      --replace-fail "'/data/redis.sock'" "getenv('REDIS_SOCKET') ?: '/data/redis.sock'"
    # Both client API versions expose the same two methods. Only V1 ships a controller.
    substituteInPlace app/Http/Routes/V2/ClientRoute.php \
      --replace-fail 'Controllers\V2\Client\AppController' 'Controllers\V1\Client\AppController'
  '';

  postInstall = ''
    cp -r ${admin}/. "$out/share/php/xboard-plus/public/assets/admin/"
  '';

  passthru.php = php84.withExtensions (
    { enabled, all }:
    enabled
    ++ [
      all.redis
      all.swoole
    ]
  );

  meta = {
    description = "Laravel administration panel for proxy nodes and subscriptions";
    homepage = "https://github.com/jungann2/Xboard-Plus";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
}
