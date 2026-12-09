#!/bin/sh
# Mantém uma saída como "primária" no XWayland: x11-primario.sh DP-1
#
# O sway não tem monitor principal e o XWayland nasce sem primário; os jogos
# (Proton/Wine) pegam então o primeiro da lista. O primário se perde sempre
# que o XWayland renasce ou a saída some e volta (monitor desligado), então
# não basta um xrandr na subida: reaplica a cada evento de saída do sway.
# Precisa de "xwayland force" na config, senão o XWayland morre 10 s depois
# do último cliente X e volta zerado.
saida="${1:?uso: x11-primario.sh SAIDA}"

aplicar() {
    # Na subida o XWayland pode ainda não estar aceitando conexões.
    for _ in 1 2 3 4 5; do
        xrandr --output "$saida" --primary 2>/dev/null && return
        sleep 1
    done
}

aplicar
swaymsg -t subscribe -m '["output"]' | while read -r _; do
    sleep 1
    aplicar
done
