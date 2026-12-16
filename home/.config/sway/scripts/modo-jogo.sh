#!/usr/bin/env bash
# modo-jogo.sh [alternar|ligar|desligar] — modo jogo:
#  - foco NÃO segue o mouse (o cursor que escorrega pro monitor vertical não rouba o jogo);
#  - não perturbe (alertas críticos continuam aparecendo);
#  - fecha o LLM local se estiver rodando (a VRAM e a RAM são dos jogos; o LLM só roda quando
#    chamado explicitamente e fora do jogo);
# Saíram em 15/12/2026, por custarem desempenho: o replay de 60 s (gravava a tela o jogo inteiro e
# nunca foi usado) e o escalonador LAVD. No Cyberpunk (apps/bench-sched, 1 rodada de cada) o LAVD deu
# 58,6 FPS de média contra 71,7 do EEVDF do kernel; só compensa com build pesado rodando junto, e aí
# dá pra ligar na mão: scxctl start --sched lavd --mode gaming (scxctl stop desliga).
# Super+g alterna na mão. O modo-jogo-auto.sh liga sozinho quando abre um jogo do
# Steam e desliga quando o último fecha (só se foi ele quem ligou).
set -euo pipefail
estado="${XDG_RUNTIME_DIR:-/tmp}/modo-jogo"        # existe = ligado; conteúdo: manual|auto
origem="${MODO_JOGO_ORIGEM:-manual}"

ligar() {
    [[ -e "$estado" ]] && return 0
    notify-send -a jogo -t 2000 -i input-gaming "Modo jogo ligado" \
        "Foco preso e não perturbe."
    echo "$origem" > "$estado"
    swaymsg -q focus_follows_mouse no
    # inibidor (não o DND): some se o SwayNC reiniciar, não mexe num DND manual e deixa passar crítico
    swaync-client -Ia modo-jogo >/dev/null 2>&1 || true
    llm="$HOME/.dotfiles/apps/llm/llm.sh"           # LLM local fora: VRAM/RAM pros jogos
    [[ -x "$llm" ]] && "$llm" estado 2>/dev/null | grep -q rodando && setsid -f "$llm" parar >/dev/null 2>&1
    return 0
}

desligar() {
    [[ -e "$estado" ]] || return 0
    rm -f "$estado"
    swaymsg -q focus_follows_mouse yes
    swaync-client -Ir modo-jogo >/dev/null 2>&1 || true
    notify-send -a jogo -t 2500 -i input-gaming "Modo jogo desligado" "Foco segue o mouse e notificações de volta."
}

case "${1:-alternar}" in
    ligar) ligar ;;
    desligar) desligar ;;
    alternar) if [[ -e "$estado" ]]; then desligar; else ligar; fi ;;
    *) echo "uso: $0 [alternar|ligar|desligar]" >&2; exit 2 ;;
esac
