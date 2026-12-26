#!/usr/bin/env bash
#
# ajustes-instalar.sh — ajustes de hardware da máquina que rodam como root (units do sistema)
#
# Uso (root): tools/ajustes-instalar.sh [HOST]
#             tools/ajustes-instalar.sh --checar [HOST]   sem root: lista o que falta ou mudou (sai 1 se houver)
# Usa hosts/<HOST>/{cpu,gpu}/: os *.sh vão para /usr/local/bin; os *.service e *.timer, para
# /etc/systemd/system. Unit com [Install] é habilitada e iniciada (reiniciada, se algo da pasta mudou).
# Host sem essas pastas: nada é alterado. O install.sh chama o --checar e avisa quando há o que aplicar.
# RAIZ=/algum/lugar instala lá dentro e não mexe no systemd (pra testar sem root).
#
set -euo pipefail

DOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHECAR=false
[[ "${1:-}" == --checar ]] && { CHECAR=true; shift; }
HOST="${1:-$(cat /etc/hostname 2>/dev/null || uname -n)}"
RAIZ="${RAIZ:-}"
PASTAS=(cpu gpu)

# Destino de um arquivo da pasta (vazio: não é instalado)
destino() {
    case "$1" in
        *.sh)              echo "$RAIZ/usr/local/bin/${1##*/}" ;;
        *.service|*.timer) echo "$RAIZ/etc/systemd/system/${1##*/}" ;;
    esac
}
# Units da pasta que têm [Install] (as que se habilitam)
habilitaveis() {
    local f
    for f in "$DOT/hosts/$HOST/$1"/*.service "$DOT/hosts/$HOST/$1"/*.timer; do
        [[ -f $f ]] && grep -q '^\[Install\]' "$f" && echo "${f##*/}"
    done
    return 0
}

if $CHECAR; then
    pend=0
    for p in "${PASTAS[@]}"; do
        for f in "$DOT/hosts/$HOST/$p"/*; do
            [[ -f $f ]] || continue
            d="$(destino "$f")"; [[ -n $d ]] || continue
            if [[ ! -e $d ]]; then echo "falta: $d"; pend=1
            elif ! cmp -s "$f" "$d"; then echo "mudou: $d"; pend=1; fi
        done
        [[ -n $RAIZ ]] && continue
        while IFS= read -r u; do
            systemctl is-enabled -q "$u" 2>/dev/null || { echo "desabilitada: $u"; pend=1; }
        done < <(habilitaveis "$p")
    done
    exit $pend
fi

[[ $EUID -eq 0 || -n $RAIZ ]] || { echo "Rode como root (sudo)."; exit 1; }

mudou=()
for p in "${PASTAS[@]}"; do
    for f in "$DOT/hosts/$HOST/$p"/*; do
        [[ -f $f ]] || continue
        d="$(destino "$f")"; [[ -n $d ]] || continue
        cmp -s "$f" "$d" 2>/dev/null && continue
        modo=644; [[ $f == *.sh ]] && modo=755
        install -Dm"$modo" "$f" "$d"
        echo "instalado: $d"
        [[ " ${mudou[*]} " == *" $p "* ]] || mudou+=("$p")
    done
done
[[ -n $RAIZ ]] && exit 0

systemctl daemon-reload
for p in "${PASTAS[@]}"; do
    while IFS= read -r u; do
        systemctl enable -q "$u"
        if [[ " ${mudou[*]} " == *" $p "* ]]; then systemctl restart "$u"; else systemctl start "$u"; fi
        echo "ativa: $u"
    done < <(habilitaveis "$p")
done
echo "OK."
