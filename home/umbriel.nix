{
  config,
  lib,
  pkgs,
  ...
}:
let
  effectsDir = "${pkgs.umbriel}/share/umbriel/effects";
  # Derive soul/umbriel-keybinds's group metadata comment directly from the
  # numbered section headers inside [keybinds] so card groups stay in sync.
  umbrielConfig = pkgs.runCommand "umbriel-config.toml" { } ''
    ${pkgs.python3}/bin/python3 - ${./umbriel.toml} "$out" <<'PY'
    import json
    from pathlib import Path
    import re
    import sys

    text = Path(sys.argv[1]).read_text(encoding="utf-8")
    in_keybinds = False
    current_group = None
    groups = []
    assignments = {}

    for line in text.splitlines():
        stripped = line.strip()
        if stripped.startswith("[") and not stripped.startswith("[["):
            in_keybinds = stripped == "[keybinds]"
            continue
        if not in_keybinds:
            continue
        header = re.match(r"^#\s*\d+[a-z]?\.\s*(.+?)\s*$", stripped)
        if header:
            current_group = header.group(1)
            continue
        bind = re.match(r'^"([^"]+)"\s*=', stripped)
        if bind and current_group:
            if current_group not in groups:
                groups.append(current_group)
            assignments[bind.group(1)] = current_group

    marker = "# Umbriel Config GUI keybind groups: " + json.dumps(
        {"groups": groups, "assignments": assignments},
        ensure_ascii=False,
        separators=(",", ":"),
    )
    Path(sys.argv[2]).write_text(text.rstrip("\n") + "\n\n" + marker + "\n", encoding="utf-8")
    PY
  '';
  stackingFocus = pkgs.writeShellApplication {
    name = "umbriel-stacking-focus";
    runtimeInputs = [
      pkgs.python3
      pkgs.umbriel
    ];
    text = ''
      exec python3 ${./scripts/umbriel-stacking-focus.py}
    '';
  };
  smartDirection = pkgs.writeShellApplication {
    name = "umbriel-smart-direction";
    runtimeInputs = [
      pkgs.jq
      pkgs.umbriel
    ];
    text = builtins.readFile ./scripts/umbriel-smart-direction.sh;
  };
in
{
  home.packages = [ smartDirection ];

  # Replace any existing copy directly so stale .hm-backup files cannot block
  # rebuilds while runtime includes stay writable.
  xdg.configFile."umbriel/config.toml" = {
    source = umbrielConfig;
    force = true;
  };

  # Register bundled GLSL shaders and runtime effect pools without enabling any
  # effect globally by default, so idle GPU usage and direct scanout stay intact.
  xdg.configFile."umbriel/effects.toml" = {
    force = true;
    text = ''
      [include]
      files = [
        "${effectsDir}/border/pulse/effect.toml",
        "${effectsDir}/border/audio/effect.toml",
        "${effectsDir}/cursor/glow/effect.toml",
        "${effectsDir}/cursor/trail/effect.toml",
        "${effectsDir}/cursor/trail-path/effect.toml",
        "${effectsDir}/window/scanlines/effect.toml",
        "${effectsDir}/screen/vignette/effect.toml",
      ]

      [effects.pool.borders]
      kind = "border"
      choose = ["pulse", "audio"]
      selection = "round_robin"

      [effects.pool.cursors]
      kind = "cursor"
      choose = ["glow", "trail", "trail-path"]
      selection = "round_robin"
    '';
  };

  # Pre-create writable includes for Noctalia's theme template, output settings,
  # and persisted gap/corner-radius overrides so Umbriel watches them on first login.
  home.activation.ensureUmbrielRuntimeIncludes = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    $DRY_RUN_CMD mkdir -p ${config.xdg.configHome}/umbriel
    for file in noctalia.toml outputs.toml gaps.toml; do
      if [[ ! -f ${config.xdg.configHome}/umbriel/$file ]]; then
        $DRY_RUN_CMD touch ${config.xdg.configHome}/umbriel/$file
      fi
    done
  '';

  # Switch pointer focus to click-to-focus ("off") while the focused workspace
  # uses stacking, restoring umbriel.toml's sloppy focus on tiling layouts.
  systemd.user.services.umbriel-stacking-focus = {
    Unit = {
      Description = "Use click-to-focus in Umbriel stacking workspaces";
      After = [ "umbriel-session.target" ];
      PartOf = [ "umbriel-session.target" ];
      ConditionEnvironment = "UMBRIEL_SOCKET";
    };
    Service = {
      ExecStart = lib.getExe stackingFocus;
      KillMode = "mixed";
      Restart = "on-failure";
      RestartSec = "1s";
    };
    Install = {
      WantedBy = [ "umbriel-session.target" ];
    };
  };
}
