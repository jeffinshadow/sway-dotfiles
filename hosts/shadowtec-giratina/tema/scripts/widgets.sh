#!/usr/bin/env bash
# Widgets da área de trabalho (Quickshell): ilha, logo e monitor em pé. Acha os sensores e sobe; se cair, volta.
d="$(dirname "$(dirname "$(readlink -f "$0")")")"
command -v quickshell >/dev/null || { swaymsg -q "output DP-1 bg ~/.local/share/wallpapers/host.png fill"; exit 0; }
for h in /sys/class/hwmon/hwmon*; do [[ $(<"$h/name") == coretemp ]] && export W_CPU_T="$h/temp1_input"; done
for g in /sys/class/drm/card*/device; do [[ -r $g/gpu_busy_percent ]] && { export W_GPU="$g/gpu_busy_percent"; W_GPU_T=$(echo "$g"/hwmon/hwmon*/temp1_input); export W_GPU_T; break; }; done
mountpoint -q /mnt/jogos && export W_JOGOS=/mnt/jogos
export W_PAPEL="$d/papel" W_JOGO="${XDG_RUNTIME_DIR:-/tmp}/modo-jogo"
for _ in 1 2 3 4 5; do
    quickshell -p "$d/widgets" && break
    sleep 2; swaymsg -t get_version >/dev/null 2>&1 || break     # o Sway fechou: não insiste
done
# Desistiu: volta o papel de parede com a logo
swaymsg -q "output DP-1 bg ~/.local/share/wallpapers/host.png fill" 2>/dev/null
