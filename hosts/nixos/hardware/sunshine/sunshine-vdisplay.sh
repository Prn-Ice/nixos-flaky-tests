# shellcheck shell=bash
VIRTUAL_NAME="${VIRTUAL_NAME:-sunshine}"
VIRTUAL_OUTPUT="${VIRTUAL_OUTPUT:-Virtual-${VIRTUAL_NAME}}"

STATE_DIR="${XDG_RUNTIME_DIR:-/tmp}"
PID_FILE="$STATE_DIR/sunshine-vdisplay.pid"
DISABLED_FILE="$STATE_DIR/sunshine-disabled-outputs"

list_outputs() {
  kscreen-doctor -o 2>/dev/null | sed 's/\x1b\[[0-9;]*m//g' || true
}

dismiss_kscreen_osd() {
  systemctl --user stop plasma-kscreen-osd.service 2>/dev/null || true
  (
    sleep 1
    systemctl --user stop plasma-kscreen-osd.service 2>/dev/null || true
  ) </dev/null >/dev/null 2>&1 &
}

stop_vdisplay() {
  if [ -f "$DISABLED_FILE" ]; then
    while IFS= read -r out; do
      if [ -n "$out" ]; then
        kscreen-doctor "output.${out}.enable" || true
      fi
    done < "$DISABLED_FILE"
    rm -f "$DISABLED_FILE"
  fi

  if [ -f "$PID_FILE" ]; then
    pid="$(cat "$PID_FILE" 2>/dev/null || true)"
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
      kill "$pid" 2>/dev/null || true
      for _ in $(seq 1 20); do
        if ! kill -0 "$pid" 2>/dev/null; then
          break
        fi
        sleep 0.1
      done
      if kill -0 "$pid" 2>/dev/null; then
        kill -9 "$pid" 2>/dev/null || true
      fi
    fi
    rm -f "$PID_FILE"
  fi
}

start_vdisplay() {
  local mode="${1:-extend}"
  stop_vdisplay

  local width height fps_raw fps pass out_name=""
  width="${SUNSHINE_CLIENT_WIDTH:-1920}"
  height="${SUNSHINE_CLIENT_HEIGHT:-1080}"
  fps_raw="${SUNSHINE_CLIENT_FPS:-60}"
  fps="${fps_raw%%.*}"

  [[ "$width" =~ ^[0-9]+$ ]] || width=1920
  [[ "$height" =~ ^[0-9]+$ ]] || height=1080
  [[ "$fps" =~ ^[0-9]+$ ]] || fps=60

  pass="$(openssl rand -hex 16)"

  setsid krfb-virtualmonitor \
    --resolution "${width}x${height}" \
    --name "$VIRTUAL_NAME" \
    --scale 1 \
    --port 5999 \
    --password "$pass" \
    --desktopfile NONE \
    </dev/null >/dev/null 2>&1 &
  echo "$!" > "$PID_FILE"

  for _ in $(seq 1 25); do
    out_name="$(
      list_outputs | awk -v vout="$VIRTUAL_OUTPUT" -v vname="$VIRTUAL_NAME" '
        /^Output:[[:space:]]+[0-9]+[[:space:]]+/ {
          if ($3 == vout || index($3, vname) > 0) {
            print $3
            exit
          }
        }
      '
    )"
    if [ -n "$out_name" ]; then
      break
    fi
    sleep 0.2
  done

  if [ -z "$out_name" ]; then
    return 0
  fi

  if [ "$fps" -ne 60 ]; then
    local existing_mode mode_id
    existing_mode="$(
      list_outputs | awk -v vout="$out_name" -v w="$width" -v h="$height" -v target="$fps" '
        /^Output:[[:space:]]+[0-9]+[[:space:]]+/ {
          in_out = ($3 == vout)
          next
        }
        in_out && /^[[:space:]]*Modes:/ {
          for (i = 2; i <= NF; i++) {
            tok = $i
            sub(/^[0-9]+:/, "", tok)
            gsub(/[*!]/, "", tok)
            if (split(tok, parts, /[@x]/) == 3) {
              if (parts[1] == w && parts[2] == h) {
                diff = parts[3] - target
                if (diff < 0) diff = -diff
                if (diff < 1.0) {
                  print $i
                  exit
                }
              }
            }
          }
        }
      '
    )"
    if [ -n "$existing_mode" ]; then
      mode_id="${existing_mode%%:*}"
      kscreen-doctor "output.${out_name}.mode.${mode_id}" || true
    else
      kscreen-doctor "output.${out_name}.addCustomMode.${width}.${height}.$((fps * 1000)).full" || true
      kscreen-doctor "output.${out_name}.mode.${width}x${height}@${fps}" || true
    fi
  fi

  if [ "$mode" = "only" ]; then
    local enabled_phys
    enabled_phys="$(
      list_outputs | awk -v vout="$out_name" '
        /^Output:[[:space:]]+[0-9]+[[:space:]]+/ {
          if (cur != "" && enabled && cur != vout && cur !~ /^Virtual-/) {
            print cur
          }
          cur = $3
          enabled = 0
          next
        }
        /^[[:space:]]*enabled([[:space:]]|$)/ {
          enabled = 1
        }
        END {
          if (cur != "" && enabled && cur != vout && cur !~ /^Virtual-/) {
            print cur
          }
        }
      '
    )"

    if [ -n "$enabled_phys" ]; then
      printf '%s\n' "$enabled_phys" > "$DISABLED_FILE"
      kscreen-doctor "output.${out_name}.primary" || true
      while IFS= read -r phys; do
        if [ -n "$phys" ]; then
          kscreen-doctor "output.${phys}.disable" || true
        fi
      done <<< "$enabled_phys"
    fi
  fi

  dismiss_kscreen_osd
}

case "${1:-}" in
  start)
    start_vdisplay "${2:-extend}"
    ;;
  stop)
    stop_vdisplay
    ;;
  *)
    echo "Usage: sunshine-vdisplay {start [extend|only]|stop}" >&2
    exit 1
    ;;
esac
