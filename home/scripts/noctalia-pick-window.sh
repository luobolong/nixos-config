# shellcheck shell=bash
# Noctalia 5.8's screenshot-window only captures the focused window.
# Pass the picked image and the binding's output options to its editor instead.

workdir="$(mktemp -d "${XDG_RUNTIME_DIR:?}/noctalia-pick.XXXXXXXX")"
image="$workdir/window.png"
freeze_pid=""
niri_frozen=false
unfreeze() {
  if [[ "$niri_frozen" == true ]]; then
    niri msg action do-screen-transition --delay-ms 0 || true
    niri_frozen=false
  fi
  if [[ -n "$freeze_pid" ]]; then
    kill "$freeze_pid" 2>/dev/null || true
    wait "$freeze_pid" 2>/dev/null || true
    freeze_pid=""
  fi
}
cleanup() {
  unfreeze
  rm -f "$image" "$workdir/stream"
  rmdir "$workdir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

# Clip scrolling windows to the part visible on their own output.
window_boxes() {
  local outputs
  if [[ -n "${UMBRIEL_SOCKET:-}" ]]; then
    outputs="$(umbriel outputs --json)"
    umbriel windows --json | jq -c --argjson outputs "$outputs" '
      .[] | select(.visible and (.minimized or .tab_hidden | not)) as $w
      | $outputs[] | select(.enabled and .name == $w.output)
      | [$w.x, $w.y, $w.w, $w.h, .position.x, .position.y, .logical_size.width, .logical_size.height]'
  elif [[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ]]; then
    outputs="$(mmsg get all-monitors)"
    mmsg get all-clients | jq -c --argjson outputs "$outputs" '
      .clients[] | select(.is_visible and (.is_minimized or .is_swallowedby | not))
      | select((.is_group | not) or .is_group_focus) as $w
      | $outputs.monitors[] | select(.name == $w.monitor)
      | [$w.x, $w.y, $w.width, $w.height, .x, .y, .width, .height]'
  else
    outputs="$(hyprctl monitors -j)"
    hyprctl clients -j | jq -c --argjson outputs "$outputs" '
      .[] | select(.mapped and (.hidden | not)) as $w
      | $outputs[] | select(.id == $w.monitor)
      | select($w.pinned or $w.workspace.id ==
          (if .specialWorkspace.name == "" then .activeWorkspace else .specialWorkspace end).id)
      | (if .transform % 2 == 1 then [.height, .width] else [.width, .height] end) as $size
      | [$w.at[], $w.size[], .x, .y, ($size[] / .scale | round)]'
  fi | jq -r '
    . as [$x,$y,$w,$h,$ox,$oy,$ow,$oh]
    | ([$x,$ox] | max) as $left | ([$y,$oy] | max) as $top
    | ([$x+$w,$ox+$ow] | min) - $left as $width
    | ([$y+$h,$oy+$oh] | min) - $top as $height
    | select($width > 0 and $height > 0)
    | "\($left),\($top) \($width)x\($height)"'
}

if [[ -n "${NIRI_SOCKET:-}" ]]; then
  # niri omits tiled screen coordinates. Its picker returns null on cancel.
  # A layer-shell freezer would intercept the click. Freeze the desktop
  # preview via niri, which renders the picked window itself at click time.
  if [[ "${1:-}" == --freeze-screen ]]; then
    niri_frozen=true
    niri msg action do-screen-transition --delay-ms 60000
  fi
  picked="$(niri msg --json pick-window)"
  unfreeze
  id="$(jq -er '.id // empty' <<< "$picked")" || exit 0
  # niri encodes asynchronously. Read to EOF rather than racing a partial PNG.
  mkfifo "$workdir/stream"
  niri msg action screenshot-window --id "$id" --path "$workdir/stream"
  timeout 10 cat "$workdir/stream" > "$image"
else
  boxes="$(window_boxes)"
  [[ -n "$boxes" ]] || exit 0
  if [[ "${1:-}" == --freeze-screen ]]; then
    coproc OVERLAY { exec wayfreeze --hide-cursor --after-freeze-cmd 'echo ready'; }
    freeze_pid=$OVERLAY_PID
    read -r -t 5 -u "${OVERLAY[0]}" ready && [[ "$ready" == ready ]] || exit 1
  fi
  geometry="$(slurp -r <<< "$boxes")" || exit 0
  [[ -n "$geometry" ]] || exit 0
  grim -g "$geometry" "$image"
  unfreeze
fi

# Noctalia loads the image before replying, so cleanup can run immediately.
# The path consumes all remaining arguments in Noctalia 5.8.
noctalia msg annotate "$@" "$image"
