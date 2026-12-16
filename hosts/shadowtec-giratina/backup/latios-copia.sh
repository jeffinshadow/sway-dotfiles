#!/usr/bin/env bash
# latios-copia.sh — traz uma cópia da latios pra ~/backups/latios (daí ela sobe pro Drive com o resto).
# O timer tenta de hora em hora e faz no máximo uma por dia: o notebook só aparece quando está em casa.
set -uo pipefail
umask 077
d="$HOME/backups/latios"; u="$d/.ultima"; mkdir -p "$d"
[[ "${1:-}" != --ja && "$(cut -c1-10 "$u" 2>/dev/null)" == "$(date +%F)" ]] && exit 0
s=(ssh -o BatchMode=yes -o ConnectTimeout=6)
"${s[@]}" latios true 2>/dev/null || { echo "$(date '+%F %T') latios fora da rede (ou sem acesso pela chave)"; exit 0; }
# só os que existem lá
mapfile -t itens < <("${s[@]}" latios 'cd && for i in Documentos Imagens Vídeos Claudio .ssh .gnupg .config .claude .zsh_history .local/share/keyrings; do [ -e "$i" ] && echo "$i"; done')
(( ${#itens[@]} )) || { echo "$(date '+%F %T') latios: nada a copiar?"; exit 1; }
rsync -aR --delete --partial -e "${s[*]}" \
    --exclude={node_modules,.venv,__pycache__,.next,.cache,Cache,cache2,'Code Cache',GPUCache,'Service Worker',IndexedDB,.credentials.json} \
    "${itens[@]/#/latios:./}" "$d/"; r=$?
# 24: arquivo sumiu durante a cópia (normal com o navegador aberto)
if (( r == 0 || r == 24 )); then date '+%F %T' > "$u"; echo "$(date '+%F %T') latios: cópia ok ($(du -sh "$d" | cut -f1))"
else echo "$(date '+%F %T') latios: rsync falhou ($r)"; exit 1; fi
