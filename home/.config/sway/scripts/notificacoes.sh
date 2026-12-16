#!/usr/bin/env bash
# notificacoes.sh — sobe o SwayNC no login, sempre pelo systemd. Com "exec swaync" ele disputava com a
# ativação do D-Bus (o primeiro aviso chama o swaync.service) e o serviço ficava marcado como falho.
set -u
systemctl --user import-environment DISPLAY WAYLAND_DISPLAY SWAYSOCK XDG_CURRENT_DESKTOP
systemctl --user reset-failed swaync.service 2>/dev/null
systemctl --user restart swaync.service || exec swaync      # sem o serviço: do jeito antigo
