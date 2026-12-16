#!/usr/bin/env bash
# backup-aviso.sh — aviso na tela quando o backup do Drive falha.
# Chamado pelo OnFailure= do backup-drive.service, que dispara em CADA tentativa: login vencido avisa
# logo (não se resolve sozinho); o resto, só quando as tentativas acabam (start-limit-hit, que o
# systemd passa em MONITOR_SERVICE_RESULT). Um aviso novo substitui o anterior. O aviso é crítico: fica na tela até ser fechado
# e passa pelo modo jogo. O backup atrasado roda no boot, antes do login: por isso espera o SwayNC
# subir (sem chamar o D-Bus à toa, que tentaria ativá-lo sem sessão gráfica).
# Testar: BACKUP_LOG=<arquivo> BACKUP_TITULO=Teste backup-aviso.sh
set -uo pipefail
log="${BACKUP_LOG:-$HOME/backups/backup-drive.log}"
titulo="${BACKUP_TITULO:-Backup do Drive falhou}"

ultimo=$(grep -a 'fim: ok' "$log" 2>/dev/null | tail -1 | cut -d' ' -f1)
if [[ -n "$ultimo" ]]; then
    dias=$(( ( $(date -d "$(date +%F)" +%s) - $(date -d "$ultimo" +%s) + 43200 ) / 86400 ))
    quando="Último backup bom: $(date -d "$ultimo" +%d/%m/%Y) (há $dias dia(s))."
else
    quando="Nenhum backup bom registrado no log."
fi

# só a última execução: do último "início" até o fim do arquivo
trecho=$(tac "$log" 2>/dev/null | sed '/ início$/q')
definitivo=nao
case "$trecho" in
    *invalid_grant*)
        definitivo=sim
        causa="O login do Google venceu. No terminal:
rclone config reconnect gdrive:
systemctl --user reset-failed backup-drive.service
systemctl --user start backup-drive.service" ;;
    *"no such host"*|*"network is unreachable"*|*"i/o timeout"*|*"connection refused"*)
        causa="Parece falta de internet. Ele tenta de novo amanhã, às 05:15." ;;
    *)
        causa="Veja o motivo no fim de ~/backups/backup-drive.log." ;;
esac

if [[ $definitivo == nao && "${MONITOR_SERVICE_RESULT:-start-limit-hit}" != start-limit-hit ]]; then
    echo "falha numa tentativa; aviso só se as próximas falharem também"
    exit 0
fi

idf="${XDG_RUNTIME_DIR:-/tmp}/backup-aviso.id"; troca=()
[[ -s "$idf" ]] && troca=(-r "$(<"$idf")")
until busctl --user --acquired --no-legend list 2>/dev/null | grep -q '^org.freedesktop.Notifications ' \
    && id=$(notify-send -p "${troca[@]}" -a backup -u critical -t 0 -i dialog-error "$titulo" "$quando"$'\n'"$causa"); do
    sleep 15
done
echo "$id" >"$idf"
