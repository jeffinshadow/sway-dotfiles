#!/usr/bin/env bash
# bloquear.sh — bloqueia a tela. Onde há hyprlock e config dele (giratina) usa esse; senão, swaylock.
# Se o hyprlock cair, o swaylock assume: o Sway mantém a tela trancada nesse meio-tempo.
# Saída de emergência: Ctrl+Alt+F2, entrar e "pkill -x hyprlock" (aparece o swaylock).
# Volta só com a tela já trancada, porque o swayidle -w espera por isso antes de suspender.
pgrep -u "$UID" -x 'hyprlock|swaylock' >/dev/null && exit 0
if command -v hyprlock >/dev/null && [[ -r ~/.config/hypr/hyprlock.conf ]]; then
    setsid -f sh -c 'hyprlock || exec swaylock -f' >/dev/null 2>&1
    sleep 1
else
    exec swaylock -f
fi
