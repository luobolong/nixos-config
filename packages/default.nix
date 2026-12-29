{ inputs, pkgs }:
{
  # Packages absent from nixpkgs: prefer upstream flakes, then package releases.
  audiomonitor =
    pkgs.audiomonitor
      or (inputs.audiomonitor.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs
        (oldAttrs: {
          # Upstream still calls a removed icon generator; install its shipped icon.
          postInstall =
            builtins.replaceStrings
              [ ''bash "$packageSource/packaging/create-icon.sh" $out/share/icons/hicolor/256x256/apps'' ]
              [
                ''install -Dm644 "$packageSource/resources/icons/appicon_256.png" "$out/share/icons/hicolor/256x256/apps/audiomonitor.png"''
              ]
              oldAttrs.postInstall;
        })
      );
  bili-danmaku-tui =
    pkgs.bili-danmaku-tui
      or inputs.bili-danmaku-tui.packages.${pkgs.stdenv.hostPlatform.system}.default;
  roxybrowser = pkgs.callPackage ./roxybrowser.nix { };
  typedown = inputs.typedown.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs {
    # NSH resolves local dependencies before checking their targets. The Linux
    # source omits this Windows/macOS extension, so skip its manifest entry too.
    postPatch = ''
      ${pkgs.lib.getExe pkgs.jq} 'del(.dependencies["typedown-secrets"] | select(.targets == ["windows", "macos"]))' \
        nsh.json > nsh.json.tmp
      mv nsh.json.tmp nsh.json
    '';
  };
  vasmax = pkgs.callPackage ./vasmax.nix { };
  xboard-plus = pkgs.callPackage ./xboard-plus/package.nix { };

  # Based on https://github.com/NixOS/nixpkgs/pull/567454, updated for 2.6.0.
  clash-verge-rev = pkgs.callPackage ./clash-verge-rev/package.nix { };
}
