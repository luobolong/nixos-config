# shellcheck shell=bash
# Move floating windows by logical pixels and support directional focus from
# floating windows; keep Umbriel's native tiling actions otherwise.

operation="${1:-}"
direction="${2:-}"
amount="${3:-50}"

case "$operation" in
  focus | move) ;;
  *)
    echo "usage: umbriel-smart-direction <focus|move> <left|right|up|down> [pixels]" >&2
    exit 2
    ;;
esac

case "$direction" in
  left | right | up | down) ;;
  *)
    echo "usage: umbriel-smart-direction <focus|move> <left|right|up|down> [pixels]" >&2
    exit 2
    ;;
esac

if [[ ! "$amount" =~ ^[1-9][0-9]*$ ]]; then
  echo "pixels must be a positive integer" >&2
  exit 2
fi

if [[ "$operation" == "move" ]]; then
  focused_json="$(umbriel focused-window --json 2>/dev/null || true)"
  is_floating="false"
  window_id=""
  if [[ -n "$focused_json" ]]; then
    IFS=$'\t' read -r is_floating window_id < <(
      jq -r 'if type == "object" then [(.floating // false), (.id // "")] | @tsv else "false\t" end' <<<"$focused_json" 2>/dev/null || printf 'false\t\n'
    )
  fi

  if [[ "$is_floating" == "true" && -n "$window_id" ]]; then
    case "$direction" in
      left)
        dx="-$amount"
        dy=0
        ;;
      right)
        dx="$amount"
        dy=0
        ;;
      up)
        dx=0
        dy="-$amount"
        ;;
      down)
        dx=0
        dy="$amount"
        ;;
    esac
    exec umbriel msg window-move-by "$dx" "$dy" --window "$window_id" >/dev/null
  fi

  case "$direction" in
    left) exec umbriel msg column-move-left >/dev/null ;;
    right) exec umbriel msg column-move-right >/dev/null ;;
    up) exec umbriel msg window-move-up >/dev/null ;;
    down) exec umbriel msg window-move-down >/dev/null ;;
  esac
fi

# Focus: try Umbriel's native directional focus first (handles tiled layouts,
# stacking workspaces, and overview navigation in one IPC call).
if umbriel msg "window-focus-$direction" >/dev/null 2>&1; then
  exit 0
fi

focused_json="$(umbriel focused-window --json 2>/dev/null || true)"
if [[ -z "$focused_json" ]]; then
  exit 0
fi

is_floating="$(
  jq -r 'if type == "object" then (.floating // false) else false end' <<<"$focused_json" 2>/dev/null || echo false
)"
if [[ "$is_floating" != "true" ]]; then
  exit 0
fi

windows_json="$(umbriel windows --json 2>/dev/null || true)"
if [[ -z "$windows_json" ]]; then
  exit 0
fi

target_id="$(
  jq -r --argjson src "$focused_json" --arg dir "$direction" '
    def center: { x: (.x + (.w / 2)), y: (.y + (.h / 2)) };

    def pick_dir($s; $d):
      ($s | center) as $sc
      | map(
          select(.w > 0 and .h > 0)
          | (center) as $c
          | (if $d == "left" then $sc.x - $c.x
             elif $d == "right" then $c.x - $sc.x
             elif $d == "up" then $sc.y - $c.y
             else $c.y - $sc.y end) as $primary
          | select($primary > 0)
          | (if ($d == "left" or $d == "right")
             then (($c.y - $sc.y) | fabs)
             else (($c.x - $sc.x) | fabs) end) as $secondary
          | (if ($d == "left" or $d == "right")
             then ([($s.y + $s.h), (.y + .h)] | min) - ([$s.y, .y] | max)
             else ([($s.x + $s.w), (.x + .w)] | min) - ([$s.x, .x] | max) end) as $cross
          | {
              id,
              rank: (if $cross > 0 then 0 else 1 end),
              score: ($primary + (2 * $secondary))
            }
        )
      | sort_by(.rank, .score, .id)
      | .[0].id // null;

    def overlap_area($a; $b):
      (([($a.x + $a.w), ($b.x + $b.w)] | min) - ([$a.x, $b.x] | max)) as $ox
      | (([($a.y + $a.h), ($b.y + $b.h)] | min) - ([$a.y, $b.y] | max)) as $oy
      | if $ox > 0 and $oy > 0 then $ox * $oy else 0 end;

    def pick_under($s):
      ($s | center) as $sc
      | map(
          select(.w > 0 and .h > 0)
          | (center) as $c
          | {
              id,
              neg_area: -(overlap_area($s; .)),
              dist: ((($c.x - $sc.x) | fabs) + (($c.y - $sc.y) | fabs))
            }
        )
      | sort_by(.neg_area, .dist, .id)
      | .[0].id // null;

    def pick_wrap($d):
      map(
        select(.w > 0 and .h > 0)
        | (center) as $c
        | {
            id,
            key: (if $d == "right" then $c.x
                  elif $d == "left" then -$c.x
                  elif $d == "down" then $c.y
                  else -$c.y end)
          }
      )
      | sort_by(.key, .id)
      | .[0].id // null;

    if type != "array" then "" else
      (
        map(
          select(
            type == "object"
            and .id != $src.id
            and (.visible // false)
            and (.minimized | not)
            and (.tab_hidden | not)
            and (.w > 0 and .h > 0)
          )
        )
      ) as $all
      | (
        if ($src.scratchpad // "") != "" then
          ($all | map(select(.scratchpad == $src.scratchpad))) as $pad
          | if ($pad | length) > 0 then $pad
            else $all | map(select((.scratchpad // "") == "" and .output == $src.output))
            end
        elif ($src.pinned // false) then
          $all | map(select((.scratchpad // "") == "" and .output == $src.output))
        else
          $all | map(
            select(
              (.scratchpad // "") == ""
              and (.workspace == $src.workspace or ((.pinned // false) and .output == $src.output))
            )
          )
        end
      ) as $candidates
      | ($candidates | map(select(.floating))) as $floats
      | ($candidates | map(select(.floating | not))) as $tiled
      | (
          ($floats | pick_dir($src; $dir))
          // ($tiled | pick_dir($src; $dir))
          // ($tiled | pick_under($src))
          // ($floats | pick_wrap($dir))
          // ""
        )
    end
  ' <<<"$windows_json" 2>/dev/null || true
)"

if [[ -n "$target_id" ]]; then
  exec umbriel msg window-focus "$target_id" >/dev/null
fi
