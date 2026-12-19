#!/bin/sh
# gpu-ajuste.sh — undervolt de -50 mV na RX 9050. Os clocks ficam no original (o overclock da
# memória para 1250 MHz saiu: o Euro Truck deixou de rodar liso com ele).
# Roda como root pelo gpu-undervolt.timer (30 s depois do boot e a cada minuto): o LACT às vezes
# redefine a placa. Se o valor já está certo, não faz nada.
# O driver às vezes recusa a aplicação ("Failed to upload overdrive table"): tenta de novo e, se
# não der, volta ao original pra próxima rodada do timer não achar que está aplicado.
# Desfazer: sudo systemctl disable --now gpu-undervolt.timer
#           sudo sh -c 'f=/sys/bus/pci/devices/0000:09:00.0/pp_od_clk_voltage; echo r >$f; echo c >$f'
MV=-50
f="${1:-/sys/bus/pci/devices/0000:09:00.0/pp_od_clk_voltage}"
grep -q "^${MV}mV" "$f" && exit 0
for _ in 1 2 3 4 5; do
    if echo "vo $MV" >"$f" && echo c >"$f"; then
        echo "aplicado: ${MV} mV"
        exit 0
    fi
    sleep 2
done
echo "o driver recusou 5 vezes; voltando ao original" >&2
echo r >"$f"; echo c >"$f"
exit 1
