#!/bin/bash

if ! bluetoothctl show | grep -q "Powered: yes"; then
    printf 'bth:[off]\n\n#ffffff\n'
    exit
fi

mapfile -t devs < <(bluetoothctl devices Connected | awk '{print $2}')
if ((${#devs[@]} == 0)); then
    printf 'bth:[none]\n\n#ffffff\n'
    exit
fi

out=""
for mac in "${devs[@]}"; do
    info=$(bluetoothctl info "$mac")
    name=$(sed -n 's/^[[:space:]]*Name: //p' <<<"$info")
    p=$(sed -n 's/.*Battery Percentage: 0x[0-9a-fA-F]* (\([0-9]*\)).*/\1/p' <<<"$info")

    bat=
    [[ $mac == F8:4E:17:D1:FC:CC ]] && bat=$(~/.config/i3blocks/scripts/wfbat 2>/dev/null)
    [[ $mac != F8:4E:17:D1:FC:CC && -n $p ]] && bat=${p}%

    out+="${out:+ | }${name:-$mac}${bat:+ $bat}"
done

printf 'bth:[%s]\n\n#ffffff\n' "$out"
