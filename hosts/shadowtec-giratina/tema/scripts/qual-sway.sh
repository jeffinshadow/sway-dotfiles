#!/bin/sh
# Imprime 1 se quem está rodando é o SwayFX, 0 se é o Sway comum (escolhe o fx-N.conf).
# Com o pacote trocado e a sessão antiga ainda aberta, o binário novo não é o que roda: compara as datas.
# Não usa swaymsg: o Sway chama isto enquanto lê a config e ficaria esperando por si mesmo.
sway --version 2>/dev/null | grep -q swayfx || { echo 0; exit; }
pid="${SWAYSOCK%.sock}"; pid="${pid##*.}"
idade=$(ps -o etimes= -p "${pid:-0}" 2>/dev/null | tr -d ' ')
bin=$(stat -Lc %Z "$(command -v sway)")
if [ -n "$idade" ] && [ $(( $(date +%s) - idade + 2 )) -lt "$bin" ]; then echo 0; else echo 1; fi
