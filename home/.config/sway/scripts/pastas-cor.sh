#!/usr/bin/env bash
# pastas-cor.sh — pastas do Papirus na cor da máquina, sem sudo. Imprime o nome do tema de ícones a usar.
# Com PASTAS no shadow-tema/cores.sh, monta ~/.local/share/icons/Papirus-Maquina só com as pastas e
# herda o resto do Papirus-Dark. Refaz sozinho se a cor ou o pacote mudar. Chamado pelo gtk-settings.sh.
set -euo pipefail
PASTAS=""; PASTAS_TOM=""
# shellcheck disable=SC1090
[[ -r ~/.config/shadow-tema/cores.sh ]] && . ~/.config/shadow-tema/cores.sh
base=/usr/share/icons/Papirus; dst="$HOME/.local/share/icons/Papirus-Maquina"
[[ -n "$PASTAS" && -e "$base/64x64/places/folder-$PASTAS.svg" ]] || { echo Papirus-Dark; exit 0; }
marca="$PASTAS $PASTAS_TOM $(stat -c %Y "$base/index.theme") $(stat -c %Y "$(readlink -f "$0")")"
[[ "$(cat "$dst/.marca" 2>/dev/null)" == "$marca" ]] && { echo Papirus-Maquina; exit 0; }

mkdir -p "${dst%/*}"; tmp="$(mktemp -d "${dst%/*}/.pastas.XXXXXX")"; trap 'rm -rf "$tmp"' EXIT; chmod 755 "$tmp"
read -r frente fundo <<<"$PASTAS_TOM" || true
pinta=(); [[ "$PASTAS" == red && -n "$fundo" ]] && pinta=(-e "s/#e25252/$frente/Ig" -e "s/#bf4b4b/$fundo/Ig")
# Todo nome que hoje cai numa pasta azul (folder, user-home, inode-directory...) passa a cair na da cor
declare -A cai=()
for f in "$base"/64x64/places/*.svg; do
    n="${f##*/}"; alvo="$n"
    [[ "$n" == *-blue[-.]* ]] && continue
    while [[ -L "$base/64x64/places/$alvo" && "$alvo" != *-blue[-.]* ]]; do alvo="$(readlink "$base/64x64/places/$alvo")"; done
    [[ "$alvo" == *-blue[-.]* ]] && cai[$n]="${alvo/-blue/-$PASTAS}"
done
dirs=()
for t in 16x16 22x22 24x24 32x32 48x48 64x64; do
    mkdir -p "$tmp/$t/places"; dirs+=("$t/places")
    for n in "${!cai[@]}"; do
        if [[ $t == 16x16 ]]; then   # 16 px no escuro já é monocromático: só copia
            f="/usr/share/icons/Papirus-Dark/16x16/places/$n"; [[ -e "$f" ]] && cp -L "$f" "$tmp/$t/places/$n"; continue
        fi
        f="$base/$t/places/${cai[$n]}"; [[ -e "$f" ]] || continue
        if ((${#pinta[@]})); then sed "${pinta[@]}" "$f" > "$tmp/$t/places/$n"; else cp -L "$f" "$tmp/$t/places/$n"; fi
    done
done
{
    echo "[Icon Theme]"; echo "Name=Papirus-Maquina"; echo "Comment=Papirus-Dark com as pastas na cor da máquina (gerado pelo pastas-cor.sh)"
    echo "Inherits=Papirus-Dark,breeze-dark,hicolor"; echo "Example=folder"; echo "FollowsColorScheme=true"
    (IFS=,; echo "Directories=${dirs[*]}")
    for d in "${dirs[@]}"; do
        t="${d%%x*}"; printf '\n[%s]\nContext=Places\nSize=%s\n' "$d" "$t"
        if [[ $t == 64 ]]; then printf 'Type=Scalable\nMinSize=64\nMaxSize=512\n'; else echo "Type=Fixed"; fi
    done
} > "$tmp/index.theme"
echo "$marca" > "$tmp/.marca"
rm -rf "$dst"; mv "$tmp" "$dst"; trap - EXIT
echo Papirus-Maquina
