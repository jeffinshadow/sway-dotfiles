#!/usr/bin/env bash
# com-sessao.sh <comando...> — roda o comando e o encerra quando este Sway fecha.
# Para o que não percebe sozinho que o Sway fechou: sobrava da sessão antiga segurando a trava (ou a
# porta), e o da sessão nova não subia. Usado no autostart.
set -uo pipefail
"$@" & cmd=$!
trap 'kill "$cmd" "$vigia" 2>/dev/null' EXIT
trap 'exit 143' TERM INT HUP
# O subscribe só volta quando a conexão cai; se o Sway ainda responde, assina de novo.
while swaymsg -t get_version >/dev/null 2>&1; do
    swaymsg -t subscribe -m '["shutdown"]' >/dev/null 2>&1
    sleep 0.3
done & vigia=$!
wait -n "$cmd" "$vigia"
