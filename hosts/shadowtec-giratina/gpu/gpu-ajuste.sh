#!/bin/sh
# gpu-ajuste.sh — memória da RX 9050 em 1250 MHz (original: 1125) e undervolt de -50 mV.
# Roda como root pelo gpu-undervolt.timer (30 s depois do boot e a cada minuto): o LACT às vezes
# redefine a placa. Se os dois valores já estão certos, não faz nada.
# O driver às vezes recusa a aplicação ("Failed to upload overdrive table"): tenta de novo e, se
# não der, volta ao original pra próxima rodada do timer não achar que está aplicado.
# Desfazer: sudo systemctl disable --now gpu-undervolt.timer
#           sudo sh -c 'f=/sys/bus/pci/devices/0000:09:00.0/pp_od_clk_voltage; echo r >$f; echo c >$f'
MEM=1250
MV=-50
f="${1:-/sys/bus/pci/devices/0000:09:00.0/pp_od_clk_voltage}"
grep -q "^1: ${MEM}MHz" "$f" && grep -q "^${MV}mV" "$f" && exit 0
for _ in 1 2 3 4 5; do
    if echo "m 1 $MEM" >"$f" && echo "vo $MV" >"$f" && echo c >"$f"; then
        echo "aplicado: memória ${MEM} MHz, ${MV} mV"
        exit 0
    fi
    sleep 2
done
echo "o driver recusou 5 vezes; voltando ao original" >&2
echo r >"$f"; echo c >"$f"
exit 1
