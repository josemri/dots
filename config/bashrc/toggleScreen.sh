#!/bin/bash

# Toggle de la pantalla secundaria (DP-1 / ScreenPad) del UX481FL.
# Si DP-1 esta activo, lo apaga; si no, lo enciende (si está disponible).
set -euo pipefail

SCREENPAD=/sys/class/leds/asus::screenpad/brightness

set_screenpad() {
    local value=$1
    if [[ -w $SCREENPAD ]]; then
        printf '%s\n' "$value" > "$SCREENPAD"
    elif command -v sudo >/dev/null 2>&1 && sudo -n test -w "$SCREENPAD" 2>/dev/null; then
        printf '%s\n' "$value" | sudo tee "$SCREENPAD" >/dev/null
    else
        echo "toggleScreen: sin permiso para escribir $SCREENPAD (se omite brillo screenpad)" >&2
        return 0
    fi
}

if xrandr --listactivemonitors 2>/dev/null | grep -q '\bDP-1\b'; then
    xrandr --output DP-1 --off
    set_screenpad 0
else
    set_screenpad 255
    sleep 0.1
    xrandr --output DP-1 --auto --below eDP-1
fi

nitrogen --restore >/dev/null 2>&1 || true
