#!/usr/bin/env bash
# microfone.sh alternar | barra — mudo do microfone padrão (Super+Shift+m ou a tecla do teclado).
#   barra: módulo custom/mic da waybar; só aparece quando está mudo.
# O Meet e o Teams não sabem deste mudo: por isso o aviso na barra.
set -u
case "${1:-alternar}" in
    alternar) swayosd-client --input-volume mute-toggle; sleep 0.15; pkill -RTMIN+13 -x waybar ;;
    barra)    wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null | grep -q MUTED || exit 0
              echo '{"text":"󰍭","class":"mudo","tooltip":"Microfone mudo (clique ou Super+Shift+m: liga)"}' ;;
    *) echo "uso: $0 alternar | barra" >&2; exit 2 ;;
esac
