{
  config,
  inputs,
  lib,
  pkgs,
  hostname,
  username,
  ...
}:
let
  # The declarative login password for both ben and root is q. Replace this
  # hash as soon as possible after installation.
  loginPasswordHash = "$6$R1okLc57kK.c4j7/$t7Vr4cPUATqr1LthGUK8rX1MePp8yKUPltzSzLNbWT7OaN153SYID5hrvb3hse.Mgh6g54v1PFYheRHPx/l8W1";
  xiloCli = inputs.xilo.packages.${pkgs.stdenv.hostPlatform.system}.xilo-cli;
  xiloPostBuildHook = pkgs.writeShellApplication {
    name = "xilo-post-build-hook";
    runtimeInputs = [
      pkgs.curl
      xiloCli
    ];
    text = ''
      [ -n "''${OUT_PATHS:-}" ] || exit 0

      envFile=""
      for candidate in ${config.sops.secrets.xilo_hook_env.path} /etc/xilo/hook.env; do
        if [ -r "$candidate" ]; then
          envFile="$candidate"
          break
        fi
      done
      [ -n "$envFile" ] || exit 0

      set -a
      # shellcheck source=/dev/null
      if ! . "$envFile" 2>/dev/null; then
        exit 0
      fi
      set +a

      XILO_URL="''${XILO_URL:-http://192.168.0.8:8080}"
      XILO_CACHE="''${XILO_CACHE:-admin/nixos}"
      XILO_CACHE_DIR="''${XILO_CACHE_DIR:-/var/cache/xilo}"
      export XILO_URL XILO_CACHE XILO_CACHE_DIR
      [ -n "''${XILO_TOKEN:-}" ] || exit 0

      # Skip quietly when Xilo is unreachable so offline builds always succeed.
      curl -fsS --connect-timeout 1 --max-time 2 "''${XILO_URL%/}/healthz" >/dev/null 2>&1 || exit 0

      read -r -a outPaths <<< "$OUT_PATHS"
      [ "''${#outPaths[@]}" -gt 0 ] || exit 0

      mkdir -p "$XILO_CACHE_DIR" 2>/dev/null || true
      printf '%s\n' "''${outPaths[@]}" | xilo push "$XILO_CACHE" - --quiet --detach >>"$XILO_CACHE_DIR/push.log" 2>&1 || true
    '';
  };

in
{
  networking = {
    hostName = hostname;
    networkmanager.enable = true;
    firewall.enable = false;
  };

  time.timeZone = "Asia/Taipei";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };
  console.keyMap = "us";

  users = {
    # Force declarative password synchronization so this configuration remains
    # the single source of truth for account passwords.
    mutableUsers = false;
    users = {
      root.hashedPassword = loginPasswordHash;
      ${username} = {
        isNormalUser = true;
        description = username;
        hashedPassword = loginPasswordHash;
        extraGroups = [
          "networkmanager"
          "wheel"
          "video"
          "audio"
          "input"
          "dialout"
        ];
        shell = pkgs.zsh;
      };
    };
  };
  programs.zsh.enable = true;
  programs.nix-ld.enable = true;
  security.sudo.wheelNeedsPassword = true;

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      extra-substituters = [
        "http://192.168.0.8:8080/c/admin/pinned?priority=25"
        "http://192.168.0.8:8080/c/admin/nixos?priority=30"
      ];
      extra-trusted-public-keys = [
        "192.168.0.8/admin/pinned-1:vPENJZWG+c5Mt8E43ChJ23XGEZHHrMR+GcdxtjquAJg="
        "192.168.0.8/admin/nixos-1:9Uq9hwRwDy3Zc2d1K0Oc7o5aTle2FVHBV8Dhw32m2s0="
      ];
      connect-timeout = 3;
      fallback = true;
      post-build-hook = lib.getExe xiloPostBuildHook;
      warn-dirty = false;
    };
    gc.automatic = false;
    optimise = {
      automatic = true;
      dates = [ "weekly" ];
    };
  };

  nixpkgs = {
    config.allowUnfree = true;
    overlays = [
      (final: prev: {
        # QQ's bundled librtmp.so still links libhogweed.so.6 and libnettle.so.8.
        qq = prev.qq.overrideAttrs (oldAttrs: {
          buildInputs = oldAttrs.buildInputs ++ [ final.nettle_3 ];
        });

        # Cargo 1.100 changed OUT_DIR. Point Magpie at the patched nvtop
        # sources already prepared by nixpkgs so it can build offline.
        mission-center = prev.mission-center.overrideAttrs (oldAttrs: {
          postPatch = oldAttrs.postPatch + ''
            substituteInPlace "$SRC_NVTOP_DIR/nvtop.json" \
              --replace-fail "nvtop-src" "$DEST_NVTOP_DIR"
          '';
        });
      })
      # localsend 1.18.0 links libz.so.1, but nixpkgs leaves zlib out of the
      # launcher's LD_LIBRARY_PATH, so startup fails with "libz.so.1: cannot
      # open shared object file". Wrap zlib in instead of rebuilding the Flutter
      # app. Drop this once nixpkgs adds the dependency.
      (final: prev: {
        localsend = prev.symlinkJoin {
          name = "localsend-zlib";
          paths = [ prev.localsend ];
          nativeBuildInputs = [ prev.makeWrapper ];
          postBuild = ''
            wrapProgram "$out/bin/localsend_app" \
              --prefix LD_LIBRARY_PATH : ${prev.lib.makeLibraryPath [ prev.zlib ]}
          '';
        };
      })
    ];
  };

  boot = {
    # Follow the latest Linux kernel series provided by nixos-unstable.
    kernelPackages = pkgs.linuxPackages_latest;

    tmp.cleanOnBoot = true;
  };

  services.fstrim.enable = true;
  services.openssh.enable = true;

  sops.secrets.xilo_hook_env = {
    sopsFile = ../secrets/xilo.yaml;
    format = "yaml";
    key = "xilo_hook_env";
    owner = "root";
    mode = "0400";
  };

  environment.systemPackages = with pkgs; [
    bubblewrap
    git
    curl
    wget
    btrfs-assistant
    btrfs-progs
    sbctl
    efibootmgr
    vim
    xiloCli
  ];

  system.stateVersion = "25.11";
}
