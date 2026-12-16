#!/usr/bin/env bash
# Widgets da área de trabalho (Quickshell): ilha, logo e monitor em pé. Acha os sensores e sobe; se cair, volta.
# O que muda por máquina fica em widgets/maquina.env (posição da logo, saída da arte, ritmo) e widgets/Tema.qml (cor).
d="$HOME/.config/shadow-tema"        # pelo link: o caminho do repo pode ter espaço
set -a; . "$d/widgets/maquina.env"; set +a
papel_com_logo() { swaymsg -q "output $SAIDA_ARTE bg ~/.local/share/wallpapers/host.png fill" 2>/dev/null; }
command -v quickshell >/dev/null || { papel_com_logo; exit 0; }
for h in /sys/class/hwmon/hwmon*; do [[ $(<"$h/name") == coretemp ]] && export W_CPU_T="$h/temp1_input"; done
for g in /sys/class/drm/card*/device; do [[ -r $g/gpu_busy_percent ]] && { export W_GPU="$g/gpu_busy_percent"; W_GPU_T=$(echo "$g"/hwmon/hwmon*/temp1_input); export W_GPU_T; break; }; done
# GPU Intel não informa o uso: calcula pelo tempo em repouso (RC6). Sem nenhum dos dois, a linha some.
[[ -n "${W_GPU:-}" ]] || for r in /sys/class/drm/card*/gt/gt0/rc6_residency_ms /sys/class/drm/card*/power/rc6_residency_ms; do [[ -r $r ]] && { export W_RC6="$r"; break; }; done
mountpoint -q /mnt/jogos && export W_JOGOS=/mnt/jogos
[[ -e "$d/papel/giratina-retrato-recorte.png" ]] && export W_RETRATO=1
export W_PAPEL="$d/papel" W_JOGO="${XDG_RUNTIME_DIR:-/tmp}/modo-jogo"
for _ in 1 2 3 4 5; do
    quickshell -p "$d/widgets" && break
    sleep 2; swaymsg -t get_version >/dev/null 2>&1 || break     # o Sway fechou: não insiste
done
# Desistiu: volta o papel de parede com a logo
papel_com_logo
