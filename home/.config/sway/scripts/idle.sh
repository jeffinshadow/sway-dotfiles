#!/usr/bin/env bash
# idle.sh sessao | iniciar | pausar <motivo> | retomar <motivo> | estado — dono único do swayidle principal
# (bloqueio aos 5 min, tela apagada aos 5,5). Vários motivos podem pausar ao mesmo tempo (cafeina do
# painel, tv do modo TV): só volta quando nenhum sobra. Antes, sair do modo TV religava o swayidle
# mesmo com a cafeína ligada. A suspensão automática (latios) fica no arquivo do host, à parte, e o
# bloqueio ANTES de suspender é outro swayidle (50-autostart.conf): a cafeína não pode desligar esse.
# "sessao" (só no login) esquece cafeína, modo TV e modo jogo da sessão anterior: /run sobrevive ao logout.
set -uo pipefail
run="${XDG_RUNTIME_DIR:-/tmp}"; dir="$run/idle-pausa"; pid="$run/swayidle.pid"
trava="$HOME/.config/sway/scripts/bloquear.sh"
mkdir -p "$dir"
rodando() { [[ -s "$pid" ]] && kill -0 "$(cat "$pid")" 2>/dev/null; }
iniciar() {
    [[ -n "$(ls -A "$dir")" ]] && return 0          # algum motivo ainda pausa
    rodando && return 0
    pgrep -f "^swayidle -w timeout 300 " >/dev/null && return 0
    setsid swayidle -w \
        timeout 300 "$trava" \
        timeout 330 'swaymsg "output * power off"' resume 'swaymsg "output * power on"' >/dev/null 2>&1 &
    echo $! > "$pid"
}
parar() {
    if rodando; then kill "$(cat "$pid")"
    else pkill -f "^swayidle -w timeout 300 " ; fi   # um iniciado sem pidfile (sessão antiga)
    rm -f "$pid"
}
case "${1:-}" in
    sessao)  rm -f "$dir"/* "$run/modo-tv" "$run/modo-jogo"; iniciar ;;
    iniciar) iniciar ;;
    pausar)  touch "$dir/${2:?motivo}"; parar ;;
    retomar) rm -f "$dir/${2:?motivo}"; iniciar ;;
    estado)  if rodando; then echo ativo; else echo "pausado: $(ls "$dir" | tr '\n' ' ')"; fi ;;
    *) echo "uso: $0 sessao | iniciar | pausar <motivo> | retomar <motivo> | estado" >&2; exit 2 ;;
esac
