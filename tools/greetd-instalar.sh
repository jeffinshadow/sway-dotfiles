#!/usr/bin/env bash
#
# greetd-instalar.sh — tela de login gráfica (greetd + sway + ReGreet)
#
# Uso (root): tools/greetd-instalar.sh [HOST]
# Usa hosts/<HOST>/greetd/{sway.conf,regreet.toml} e os wallpapers do host.
# Host sem pasta greetd/ continua com o tuigreet (nada é alterado).
# Precisa do pacote greetd-regreet.
#
set -euo pipefail

DOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOST="${1:-$(cat /etc/hostname 2>/dev/null || uname -n)}"
SRC="$DOT/hosts/$HOST/greetd"

[[ $EUID -eq 0 ]] || { echo "Rode como root (sudo)."; exit 1; }
[[ -d $SRC ]] || { echo "Sem $SRC: mantendo o greeter atual."; exit 0; }
command -v regreet >/dev/null || { echo "Falta o pacote greetd-regreet."; exit 1; }

install -Dm644 "$SRC/sway.conf"    /etc/greetd/sway.conf
install -Dm644 "$SRC/regreet.toml" /etc/greetd/regreet.toml

# O greeter não lê o $HOME do usuário (700): wallpapers copiados pra fora
install -d /usr/local/share/greetd
for f in wallpaper.png wallpaper-retrato.png; do
    [[ -f $DOT/hosts/$HOST/$f ]] && install -m644 "$DOT/hosts/$HOST/$f" /usr/local/share/greetd/$f
done

# Estado (último usuário/sessão) e log do ReGreet
install -d -o greeter -g greeter /var/lib/regreet /var/log/regreet

[[ -f /etc/greetd/config.toml ]] && cp -n /etc/greetd/config.toml /etc/greetd/config.toml.tuigreet
cat > /etc/greetd/config.toml <<'TOML'
[terminal]
vt = 1

[default_session]
command = "sway --config /etc/greetd/sway.conf"
user = "greeter"
TOML

echo "OK. Vale no próximo login (ou: systemctl restart greetd — derruba a sessão gráfica)."
echo "Voltar ao tuigreet: cp /etc/greetd/config.toml.tuigreet /etc/greetd/config.toml"
