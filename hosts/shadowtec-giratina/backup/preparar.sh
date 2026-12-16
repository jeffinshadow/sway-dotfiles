#!/usr/bin/env bash
# preparar.sh — antes do backup do Drive, junta em ~/backups o que não é arquivo da home:
#   docker/   bancos de homologação (dump se o container está de pé; cópia do volume se está parado)
#   sistema/  lista de pacotes e o que dá pra ler de /etc sem root
# Nada aqui derruba o backup: o que falhar vira aviso no log.
set -uo pipefail
umask 077
d="$HOME/backups"; mkdir -p "$d/docker" "$d/sistema"
aviso() { printf '%s AVISO: %s\n' "$(date '+%F %T')" "$*"; }

while read -r nome estado; do
    vol=$(docker inspect "$nome" --format '{{range .Mounts}}{{if eq .Destination "/var/lib/postgresql/data"}}{{.Name}}{{end}}{{end}}' 2>/dev/null)
    [[ -n "$vol" ]] || continue
    if [[ "$estado" == running ]]; then
        sai="$d/docker/$vol.sql"
        docker exec "$nome" sh -c 'pg_dumpall -U "${POSTGRES_USER:-postgres}"' > "$sai.novo" </dev/null
    else                                # parado: os arquivos do volume estão consistentes
        sai="$d/docker/$vol.tar"
        docker run --rm --network none -v "$vol:/v:ro" alpine:3 tar c -C /v . > "$sai.novo" </dev/null
    fi
    if [[ $? == 0 && -s "$sai.novo" ]]; then mv "$sai.novo" "$sai"; else rm -f "$sai.novo"; aviso "banco $vol não copiado"; fi
done < <(docker ps -a --format '{{.Names}} {{.State}}' 2>/dev/null)

pacman -Qqe > "$d/sistema/pacotes.txt"; pacman -Qqm > "$d/sistema/pacotes-aur.txt"
{ find /etc -xdev -type f -readable -print0 2>/dev/null || true; } | tar c --null -T - -P 2>/dev/null > "$d/sistema/etc.tar" || aviso "/etc incompleto"
u="$d/latios/.ultima"; [[ -s "$u" ]] && echo "latios: última cópia em $(cat "$u")" || aviso "latios: nenhuma cópia ainda"
exit 0
