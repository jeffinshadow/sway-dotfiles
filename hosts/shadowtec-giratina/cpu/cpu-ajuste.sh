#!/bin/sh
# cpu-ajuste.sh [ligar|desligar] — Xeon E5-2680 v4: uncore (cache L3 e controlador de memória) fixo em 2,7 GHz.
# Roda como root pelo cpu-ajuste.service, no boot. "desligar" volta ao original (1,2 a 2,7 GHz).
# Desfazer de vez: sudo systemctl disable --now cpu-ajuste.service
set -e
uncore="${CPU_SYS:-/sys/devices/system/cpu}/intel_uncore_frequency/package_00_die_00"
case "${1:-ligar}" in
    ligar) min=$(cat "$uncore/initial_max_freq_khz") ;;
    desligar) min=$(cat "$uncore/initial_min_freq_khz") ;;
    *) echo "uso: $0 [ligar|desligar]" >&2; exit 2 ;;
esac
echo "$min" >"$uncore/min_freq_khz"
echo "uncore mínimo: $(cat "$uncore/min_freq_khz") kHz"
