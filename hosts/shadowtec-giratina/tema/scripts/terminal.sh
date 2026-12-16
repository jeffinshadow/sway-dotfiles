#!/bin/sh
# Terminal: janela nova na instância já carregada (~90 ms, contra ~960 ms de um processo novo).
#   --fundo  sobe essa instância, sem janela (autostart)
if [ "${1:-}" = --fundo ]; then
    exec ghostty --gtk-single-instance=true --quit-after-last-window-closed=false --initial-window=false
fi
ghostty +new-window 2>/dev/null || exec ghostty
