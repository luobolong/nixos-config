# shellcheck shell=bash
# Persist and toggle window gaps and rounded corners independently per compositor:
# - Umbriel: writable `gaps.toml` include + config reload
# - niri: writable `gaps.kdl` include + config reload
# - Mango: writable `gaps.conf` include + `mmsg dispatch reload_config`

tmp_file=""
cleanup() {
  if [[ -n "$tmp_file" ]]; then
    rm -f "$tmp_file"
  fi
}
trap cleanup EXIT

toggle_umbriel() {
  local config_dir gaps_file focused_layout
  config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/umbriel"
  gaps_file="$config_dir/gaps.toml"
  mkdir -p "$config_dir"
  tmp_file="$(mktemp "$config_dir/.gaps.toml.XXXXXX")"

  focused_layout="$(
    umbriel workspaces --json 2>/dev/null \
      | jq -r '(map(select(.focused and .layout_override)) | first | .layout) // empty' \
      || true
  )"

  if [[ -f "$gaps_file" ]] \
    && grep -qE '^[[:space:]]*gap[[:space:]]*=[[:space:]]*0([[:space:]]|$)' "$gaps_file" \
    && grep -qE '^[[:space:]]*corner_radius[[:space:]]*=[[:space:]]*0([[:space:]]|$)' "$gaps_file"; then
    : >"$tmp_file"
  else
    cat >"$tmp_file" <<'EOF'
[appearance]
corner_radius = 0

[layout]
gap = 0
EOF
  fi

  chmod 644 "$tmp_file"
  mv -f "$tmp_file" "$gaps_file"
  tmp_file=""
  umbriel config unset layout.gap >/dev/null 2>&1 || true
  umbriel config unset appearance.corner_radius >/dev/null 2>&1 || true
  umbriel msg config-reload >/dev/null 2>&1 || true
  # Changing layout.gap causes Umbriel 1.1.0 to drop runtime workspace-set-layout
  # overrides on reload; restore the focused workspace's overridden layout.
  case "$focused_layout" in
    scrolling | dwindle | master | stacking)
      umbriel msg workspace-set-layout "$focused_layout" >/dev/null 2>&1 || true
      ;;
  esac
}

toggle_niri() {
  local config_dir gaps_file
  config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/niri"
  gaps_file="$config_dir/gaps.kdl"
  mkdir -p "$config_dir"
  tmp_file="$(mktemp "$config_dir/.gaps.kdl.XXXXXX")"

  if [[ -f "$gaps_file" ]] \
    && grep -qE '^[[:space:]]*gaps[[:space:]]+0([[:space:];]|$)' "$gaps_file" \
    && grep -qE '^[[:space:]]*geometry-corner-radius[[:space:]]+0([[:space:];]|$)' "$gaps_file"; then
    : >"$tmp_file"
  else
    cat >"$tmp_file" <<'EOF'
layout {
    gaps 0
}

window-rule {
    geometry-corner-radius 0
}
EOF
  fi

  chmod 644 "$tmp_file"
  mv -f "$tmp_file" "$gaps_file"
  tmp_file=""
  niri msg action load-config-file >/dev/null 2>&1 || true
}

toggle_mango() {
  local config_dir gaps_file
  config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/mango"
  gaps_file="$config_dir/gaps.conf"
  mkdir -p "$config_dir"
  tmp_file="$(mktemp "$config_dir/.gaps.conf.XXXXXX")"

  if [[ -f "$gaps_file" ]] \
    && grep -qE '^[[:space:]]*gap_inner_horizontal[[:space:]]*=[[:space:]]*0([[:space:]]|$)' "$gaps_file" \
    && grep -qE '^[[:space:]]*border_radius[[:space:]]*=[[:space:]]*0([[:space:]]|$)' "$gaps_file"; then
    : >"$tmp_file"
  else
    cat >"$tmp_file" <<'EOF'
gap_inner_horizontal=0
gap_inner_vertical=0
gap_outer_horizontal=0
gap_outer_vertical=0
border_radius=0
EOF
  fi

  chmod 644 "$tmp_file"
  mv -f "$tmp_file" "$gaps_file"
  tmp_file=""
  mmsg dispatch reload_config >/dev/null 2>&1 || true
}

if [[ -n "${UMBRIEL_SOCKET:-}" ]]; then
  toggle_umbriel
elif [[ -n "${NIRI_SOCKET:-}" ]]; then
  toggle_niri
elif [[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ]]; then
  toggle_mango
else
  echo "toggle-gaps: no supported Umbriel, niri, or Mango session detected" >&2
  exit 1
fi
