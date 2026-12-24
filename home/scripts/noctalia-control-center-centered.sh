# shellcheck shell=bash
# Toggle Noctalia Control Center centered when invoked by shortcut while keeping
# `control_center_position = "auto"` so clicking bar widgets still opens it next
# to the clicked widget.

exec 9>"${XDG_RUNTIME_DIR:-/tmp}/noctalia-control-center-centered.lock"
flock 9

active_panel="$(
  noctalia msg status 2>/dev/null \
    | jq -r 'if .panelOpen then .activePanelId // "" else "" end' \
    || true
)"
if [[ "$active_panel" == "control-center" ]]; then
  exec noctalia msg panel-close control-center
fi

prev_pos="$(
  noctalia msg config-get shell.panel.control_center_position 2>/dev/null \
    | tr -d "'\"" \
    || true
)"
if [[ -z "$prev_pos" || "$prev_pos" == "center" ]]; then
  prev_pos="auto"
fi

restore() {
  noctalia msg config-set shell.panel.control_center_position "'${prev_pos}'" >/dev/null 2>&1 || true
}
trap restore EXIT

noctalia msg config-set shell.panel.control_center_position "'center'" >/dev/null
noctalia msg panel-open control-center >/dev/null
