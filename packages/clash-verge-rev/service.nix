{
  lib,
  rustPlatform,
  fetchFromGitHub,
  meta,
  mihomo,
  procps,
  replaceVars,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "clash-verge-service-ipc";
  version = "2.8.2";

  src = fetchFromGitHub {
    owner = "clash-verge-rev";
    repo = "clash-verge-service-ipc";
    tag = "v${finalAttrs.version}";
    hash = "sha256-lWMwjRV0MbkcHgmoSVtBfzDldVJ50ClvSUfu9G8HeRg=";
  };

  patches = [
    ./patch-execution-lock.patch
    # Use the mihomo selected at package build time instead of the core copy
    # that upstream expects a privileged installer to stage under /var/lib.
    (replaceVars ./patch-packaged-core.patch {
      mihomo = lib.getExe mihomo;
    })
    # Let systemd's RuntimeDirectory and Group own the IPC socket access policy.
    ./patch-systemd-runtime-dir.patch
  ];

  cargoHash = "sha256-37TvoT/Dko5D6ol+5bB4dtTkpzn43zZR9P9BcGAdI3A=";

  buildFeatures = [
    "standalone"
  ];

  nativeCheckInputs = [
    procps
  ];
  preCheck = ''
    substituteInPlace tests/test_reliability.rs --replace-fail "/bin/sleep" "$(command -v sleep)"
    cargo build --features=standalone,test
  '';
  checkFeatures = [
    "standalone"
    "test"
    "client"
  ];
  # The Nix sandbox returns EOPNOTSUPP when this test reads POSIX ACLs on /tmp.
  checkFlags = [
    "--skip=core::runtime_generation::source::tests::another_users_public_bundle_asset_is_allowed_but_a_private_hardlink_is_not"
  ];
  inherit meta;
})
