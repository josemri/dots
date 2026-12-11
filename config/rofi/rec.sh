#!/bin/bash

# ========================================
# CONFIG
# ========================================
PIDFILE="$HOME/.cache/ffmpeg_rec.pid"
OUTDIR="$HOME"
mkdir -p "$OUTDIR"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

# ========================================
# PID MANAGEMENT
# ========================================
get_pid() { [[ -f "$PIDFILE" ]] && cat "$PIDFILE"; }

is_recording() {
    pid=$(get_pid)
    [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null
}

is_paused() {
    pid=$(get_pid)
    [[ -z "$pid" ]] && return 1
    state=$(awk '/State:/ {print $2}' /proc/$pid/status 2>/dev/null)
    [[ "$state" == "T" ]]
}

toggle_pause() {
    pid=$(get_pid)
    [[ -z "$pid" ]] && return

    if is_paused; then
        kill -SIGCONT "$pid"
    else
        kill -SIGSTOP "$pid"
    fi
}

stop_recording() {
    pid=$(get_pid)
    [[ -z "$pid" ]] && return
    if is_paused; then
        kill -SIGCONT "$pid"
        sleep 0.2
    fi
    kill -SIGINT "$pid" 2>/dev/null
    sleep 1
    kill -0 "$pid" 2>/dev/null && kill -TERM "$pid"
    sleep 1
    kill -0 "$pid" 2>/dev/null && kill -KILL "$pid"
    rm -f "$PIDFILE"
}


cleanup_if_dead() {
    pid=$(get_pid)
    [[ -n "$pid" && ! -d "/proc/$pid" ]] && rm -f "$PIDFILE"
}
cleanup_if_dead

# ========================================
# VIDEO SOURCES
# ========================================
monitor_args() {
    local monitor="$1"
    local geometry width height x y
    geometry=$(xrandr --query | awk -v mon="$monitor" '$1==mon && $2=="connected" {s=($3=="primary"?$4:$3); print s; exit}')
    [[ -n "$geometry" ]] || { rofi -e "No se pudo obtener la geometría de $monitor"; return 1; }

    IFS='x+' read -r width height x y <<<"$geometry"
    if [[ -z "$width" || -z "$height" || -z "$x" || -z "$y" ]]; then
        rofi -e "Geometría inválida para $monitor: $geometry"
        return 1
    fi

    printf '%s\n' "-video_size ${width}x${height} -framerate 30 -f x11grab -i :0.0+${x},${y}"
}

window_args() {
    local wid
    wid=$(xwininfo | awk '/Window id:/{print $4; exit}')
    [[ -n "$wid" ]] || { rofi -e "No seleccionaste ninguna ventana"; return 1; }
    printf '%s\n' "-f x11grab -framerate 30 -window_id $wid -i :0.0"
}

# ========================================
# FFMPEG LAUNCH
# ========================================
run_ffmpeg() {
    local args="$1"
    local name="$2"
    local outfile="$OUTDIR/${name}_${TIMESTAMP}.mp4"
    local -a cmd

    # shellcheck disable=SC2206
    cmd=(ffmpeg -y -nostdin $args -vf "scale=trunc(iw/2)*2:trunc(ih/2)*2" -c:v libx264 -preset ultrafast -pix_fmt yuv420p -movflags +faststart "$outfile")
    nohup "${cmd[@]}" >/dev/null 2>&1 &

    pid=$!
    sleep 0.5
    if kill -0 "$pid" 2>/dev/null; then
        echo "$pid" > "$PIDFILE"
    else
        rm -f "$PIDFILE"
        rofi -e "No se pudo iniciar la grabación"
        return 1
    fi
}

# ===============================
#   SI YA ESTÁ GRABANDO
# ===============================
if is_recording; then
    if is_paused; then
        options="▶ Continue\n⏹ Stop"
    else
        options="⏸ Pause\n⏹ Stop"
    fi

    choice=$(echo -e "$options" | rofi -dmenu -p "Recording...")

    case "$choice" in
        "⏸ Pause") toggle_pause ;;
        "▶ Continue") toggle_pause ;;
        "⏹ Stop") stop_recording ;;
    esac
    exit 0
fi

# ========================================
# MAIN
# ========================================
source_choice=$( (xrandr --listmonitors | tail -n +2 | awk '{print $4}'; echo "camera"; echo "select window") | rofi -dmenu -p "[rec]")
[[ -n "$source_choice" ]] || exit 0

if [[ "$source_choice" == "select window" ]]; then
    video_args=$(window_args) || exit 1
    source_name="window"
elif [[ "$source_choice" == "camera" ]]; then
    nohup ffplay -window_title "FFplayWindow" /dev/video0 >/dev/null 2>&1 &
    exit 0
else
    video_args=$(monitor_args "$source_choice") || exit 1
    source_name="$source_choice"
fi

run_ffmpeg "$video_args" "$source_name"

