#!/usr/bin/env bash
#
# install.sh — dotfiles "Shadow Materia" para Sway
#
# Uso: ./install.sh [--packages] [--yes] [--host NOME]
#   --packages   instala os pacotes de packages/pacman.txt e packages/aur.txt
#   --yes        não pergunta nada (pra rodar de outro script)
#   --host NOME  força o perfil de hosts/NOME (padrão: hostname da máquina)
#
# Configs viram symlinks pro repo (editar no repo = editar no sistema).
# O que já existir no $HOME vai pra ~/.dotfiles-backup-<data>/ antes.
#
set -euo pipefail

DOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOST="$(cat /etc/hostname 2>/dev/null || uname -n)"
DO_PACKAGES=false
YES=false
BACKUP="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"

BLUE='\033[0;34m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
log()  { echo -e "${BLUE}[*]${NC} $*"; }
ok()   { echo -e "${GREEN}[OK]${NC} $*"; }
warn() { echo -e "${YELLOW}[!]${NC} $*"; }
fail() { echo -e "${RED}[X]${NC} $*"; exit 1; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --packages) DO_PACKAGES=true ;;
        --yes|-y)   YES=true ;;
        --host)     HOST="${2:?--host precisa de um nome}"; shift ;;
        -h|--help)  sed -n '3,12p' "$0"; exit 0 ;;
        *)          fail "Opção desconhecida: $1" ;;
    esac
    shift
done

[[ $EUID -ne 0 ]] || fail "Rode como o seu usuário, não como root."

confirm() {
    $YES && return 0
    local r; read -rp "$1 [s/N] " r
    [[ "${r,,}" == "s" ]]
}

# Lista de pacotes sem comentários/linhas vazias
pkglist() { sed -e 's/#.*//' "$1" | tr -s ' \t' '\n' | sed '/^$/d'; }

# ------------------------------------------------------------------
# Pacotes (opcional)
# ------------------------------------------------------------------
if $DO_PACKAGES; then
    NOCONFIRM=()
    $YES && NOCONFIRM=(--noconfirm)
    log "Instalando pacotes oficiais..."
    mapfile -t PKGS < <(pkglist "$DOT/packages/pacman.txt")
    # Máquina com SwayFX: ele entra no lugar do sway (os dois conflitam)
    if { cat "$DOT/hosts/$HOST/"{packages,aur}.txt 2>/dev/null || true; } | pkglist - | grep -qx swayfx; then
        mapfile -t PKGS < <(printf '%s\n' "${PKGS[@]}" | grep -vx sway)
    fi
    # Extras da máquina (hosts/<hostname>/packages.txt), se houver
    if [[ -f "$DOT/hosts/$HOST/packages.txt" ]]; then
        mapfile -t -O "${#PKGS[@]}" PKGS < <(pkglist "$DOT/hosts/$HOST/packages.txt")
    fi
    sudo pacman -S --needed "${NOCONFIRM[@]}" "${PKGS[@]}"
    if command -v paru &>/dev/null; then
        log "Instalando pacotes do AUR..."
        mapfile -t AUR < <(pkglist "$DOT/packages/aur.txt")
        # AUR só da máquina (hosts/<hostname>/aur.txt), se houver
        if [[ -f "$DOT/hosts/$HOST/aur.txt" ]]; then
            mapfile -t -O "${#AUR[@]}" AUR < <(pkglist "$DOT/hosts/$HOST/aur.txt")
        fi
        # O swayfx conflita com o sway, e com --noconfirm a troca é recusada: fica pra rodada sem --yes
        if $YES && pacman -Qq sway 2>/dev/null | grep -qx sway && printf '%s\n' "${AUR[@]}" | grep -qx swayfx; then
            mapfile -t AUR < <(printf '%s\n' "${AUR[@]}" | grep -vx swayfx)
            warn "SwayFX: rode depois 'paru -S swayfx' e confirme a remoção do sway."
        fi
        paru -S --needed "${NOCONFIRM[@]}" "${AUR[@]}"
    else
        warn "paru não encontrado — pule ou instale à mão: $(pkglist "$DOT/packages/aur.txt" | xargs)"
    fi
fi
# ------------------------------------------------------------------
# Symlinks
# ------------------------------------------------------------------
backup() {
    local dst="$1"
    mkdir -p "$BACKUP/$(dirname "${dst#"$HOME"/}")"
    mv "$dst" "$BACKUP/${dst#"$HOME"/}"
}

link() {
    local src="$1" dst="$2"
    if [[ -L "$dst" && "$(readlink "$dst")" == "$src" ]]; then
        return 0
    fi
    if [[ -e "$dst" || -L "$dst" ]]; then
        backup "$dst"
    fi
    mkdir -p "$(dirname "$dst")"
    ln -s "$src" "$dst"
}

# hosts/<máquina>/home/ espelha o $HOME e vence home/: a versão da máquina entra no lugar da geral
PROPRIOS="$DOT/hosts/$HOST/home"

log "Ligando configs em $HOME..."
count=0
while IFS= read -r -d '' f; do
    rel="${f#./}"
    case "$rel" in
        *.in) continue ;;          # templates: tratados abaixo
        .config/swaylock/config) continue ;;  # pode ganhar linhas da máquina: abaixo
    esac
    if [[ -e "$PROPRIOS/$rel" ]]; then continue; fi
    link "$DOT/home/$rel" "$HOME/$rel"
    count=$((count + 1))
done < <(cd "$DOT/home" && find . \( -type f -o -type l \) -print0)
if [[ -d "$PROPRIOS" ]]; then
    while IFS= read -r -d '' f; do
        link "$PROPRIOS/${f#./}" "$HOME/${f#./}"
        count=$((count + 1))
    done < <(cd "$PROPRIOS" && find . -type f -print0)
fi
ok "$count arquivos ligados."

# Links órfãos: arquivos que saíram do repo deixam symlinks quebrados
# apontando pra ele. Só remove links quebrados que apontam pro $DOT.
orfaos=0
while IFS= read -r -d '' l; do
    rm -f "$l"; orfaos=$((orfaos + 1))
done < <(find "$HOME" -maxdepth 1 -xtype l -lname "$DOT/*" -print0 2>/dev/null
         find "$HOME/.config" "$HOME/.local" -xtype l -lname "$DOT/*" -print0 2>/dev/null)
((orfaos)) && ok "$orfaos links órfãos removidos."

# Templates (*.in): precisam do caminho real do $HOME, então são copiados
while IFS= read -r -d '' f; do
    rel="${f#./}"; dst="$HOME/${rel%.in}"
    tmp="$(mktemp)"
    sed "s|@HOME@|$HOME|g" "$DOT/home/$rel" > "$tmp"
    if [[ -e "$dst" || -L "$dst" ]]; then
        if [[ ! -L "$dst" ]] && cmp -s "$tmp" "$dst"; then rm -f "$tmp"; continue; fi
        backup "$dst"
    fi
    mkdir -p "$(dirname "$dst")"
    mv "$tmp" "$dst"
done < <(cd "$DOT/home" && find . -type f -name '*.in' -print0)

# ------------------------------------------------------------------
# Perfil da máquina (hosts/<hostname>)
# ------------------------------------------------------------------
HOSTDIR="$DOT/hosts/$HOST"
if [[ ! -d "$HOSTDIR" ]]; then
    warn "Sem perfil em hosts/$HOST — usando hosts/default."
    HOSTDIR="$DOT/hosts/default"
fi
link "$HOSTDIR/sway.conf" "$HOME/.config/sway/config.d/90-host.conf"
link "$HOSTDIR/ghostty"   "$HOME/.config/ghostty/host"
# Waybar geral: tamanhos e módulos da máquina (opcionais; quem tem waybar própria em hosts/<máquina>/home não usa)
if [[ -f "$HOSTDIR/waybar.css" ]]; then link "$HOSTDIR/waybar.css" "$HOME/.config/waybar/host.css"
else link "$DOT/hosts/default/waybar.css" "$HOME/.config/waybar/host.css"; fi
if [[ -f "$HOSTDIR/waybar.jsonc" ]]; then link "$HOSTDIR/waybar.jsonc" "$HOME/.config/waybar/host.jsonc"
else link "$DOT/hosts/default/waybar.jsonc" "$HOME/.config/waybar/host.jsonc"; fi
# Tema da máquina (opcional): widgets, ícones, scripts e cores num endereço fixo
if [[ -d "$HOSTDIR/tema" ]]; then
    link "$HOSTDIR/tema" "$HOME/.config/shadow-tema"
elif [[ -L "$HOME/.config/shadow-tema" ]]; then
    rm "$HOME/.config/shadow-tema"
fi
# Ajustes do fastfetch na máquina (opcional; argumentos de linha de comando)
if [[ -f "$HOSTDIR/fastfetch.args" ]]; then
    link "$HOSTDIR/fastfetch.args" "$HOME/.config/fastfetch/host.args"
elif [[ -L "$HOME/.config/fastfetch/host.args" ]]; then
    rm "$HOME/.config/fastfetch/host.args"
fi
# Variáveis de sessão da máquina (opcional; vale no próximo login)
if [[ -f "$HOSTDIR/environment.conf" ]]; then
    link "$HOSTDIR/environment.conf" "$HOME/.config/environment.d/90-host.conf"
elif [[ -L "$HOME/.config/environment.d/90-host.conf" ]]; then
    rm "$HOME/.config/environment.d/90-host.conf"
fi
# Papel de parede da máquina (sway + swaylock); sem um, fica o principal
if [[ -f "$HOSTDIR/wallpaper.png" ]]; then
    link "$HOSTDIR/wallpaper.png" "$HOME/.local/share/wallpapers/host.png"
else
    link "$DOT/home/.local/share/wallpapers/shadow-principal.png" "$HOME/.local/share/wallpapers/host.png"
fi
# Papel de parede pra monitor em retrato (opcional; a config do sway da
# máquina diz em qual saída ele vai)
if [[ -f "$HOSTDIR/wallpaper-retrato.png" ]]; then
    link "$HOSTDIR/wallpaper-retrato.png" "$HOME/.local/share/wallpapers/host-retrato.png"
elif [[ -L "$HOME/.local/share/wallpapers/host-retrato.png" ]]; then
    rm "$HOME/.local/share/wallpapers/host-retrato.png"
fi
# swaylock: não lê include, então quando a máquina tem linhas próprias
# (hosts/<host>/swaylock.conf, ex.: imagem por monitor) o config vira um
# arquivo gerado (base + máquina); sem elas, é o symlink de sempre.
lockcfg="$HOME/.config/swaylock/config"
if [[ -f "$HOSTDIR/swaylock.conf" ]]; then
    tmp="$(mktemp)"
    { cat "$DOT/home/.config/swaylock/config"
      echo; echo "# --- hosts/$(basename "$HOSTDIR")/swaylock.conf (gerado pelo install.sh) ---"
      cat "$HOSTDIR/swaylock.conf"; } > "$tmp"
    if [[ -f "$lockcfg" && ! -L "$lockcfg" ]] && cmp -s "$tmp" "$lockcfg"; then
        rm -f "$tmp"
    else
        [[ -L "$lockcfg" ]] && rm -f "$lockcfg"
        [[ -e "$lockcfg" ]] && backup "$lockcfg"
        mkdir -p "$(dirname "$lockcfg")"; mv "$tmp" "$lockcfg"
    fi
else
    link "$DOT/home/.config/swaylock/config" "$lockcfg"
fi
ok "Perfil de máquina: $(basename "$HOSTDIR")"

# Ajustes de hardware que rodam como root (hosts/<máquina>/{cpu,gpu}: scripts em /usr/local/bin e
# units do sistema). O install.sh não usa sudo sozinho (roda também pelo gancho do git): só confere
# e avisa; quem aplica é o tools/ajustes-instalar.sh. Fora do --yes, oferece aplicar na hora.
if [[ -d "$HOSTDIR/cpu" || -d "$HOSTDIR/gpu" ]]; then
    ajustes=("$DOT/tools/ajustes-instalar.sh" "$(basename "$HOSTDIR")")
    if pend="$("$DOT/tools/ajustes-instalar.sh" --checar "$(basename "$HOSTDIR")")"; then
        ok "Ajustes de hardware (cpu/gpu): em dia."
    else
        warn "Ajustes de hardware (cpu/gpu) por aplicar:"
        sed 's/^/      /' <<<"$pend"
        if ! $YES && confirm "Aplicar agora (pede a senha do sudo)?"; then
            sudo "${ajustes[@]}"
        else
            warn "Aplique com: sudo ${ajustes[*]}"
        fi
    fi
fi

# ------------------------------------------------------------------
# Gancho do git: todo 'git pull' que trouxer mudanças roda o install.sh
# de novo (--yes), então arquivos novos ganham link sozinhos.
# ------------------------------------------------------------------
if [[ -d "$DOT/.git/hooks" ]]; then
    cat > "$DOT/.git/hooks/post-merge" <<HOOK
#!/bin/sh
# Gerado pelo install.sh — liga arquivos novos depois de 'git pull'
exec "$DOT/install.sh" --yes --host "$HOST"
HOOK
    chmod +x "$DOT/.git/hooks/post-merge"
fi

# ------------------------------------------------------------------
# Temas Shadow Materia nos apps que guardam a escolha no próprio config
# (o arquivo do tema vem pelos symlinks; aqui só se liga ele)
# ------------------------------------------------------------------
# btop reescreve o btop.conf ao sair: por isso não é symlink, só a linha
btopconf="$HOME/.config/btop/btop.conf"
if [[ -f "$btopconf" ]]; then
    sed -i 's/^color_theme = .*/color_theme = "shadow-materia"/' "$btopconf"
else
    mkdir -p "$(dirname "$btopconf")"
    echo 'color_theme = "shadow-materia"' > "$btopconf"
fi
# Terminal com vidro: o btop não pinta o fundo
[[ -d "$HOSTDIR/tema" ]] && sed -i 's/^theme_background = .*/theme_background = false/' "$btopconf"
ok "btop: tema shadow-materia."

# Firefox: o nome da pasta do perfil muda por máquina, então liga
# user.js + chrome/userChrome.css + chrome/userContent.css em todo perfil
# que já foi aberto (tem prefs.js). Vale ao reabrir o Firefox.
nff=0
for prof in "$HOME"/.config/mozilla/firefox/*/ "$HOME"/.mozilla/firefox/*/; do
    [[ -f "$prof/prefs.js" ]] || continue
    link "$DOT/apps/firefox/user.js" "${prof%/}/user.js"
    for css in userChrome.css userContent.css; do   # a versão da máquina, se houver, vence
        src="$HOSTDIR/firefox/chrome/$css"; [[ -f "$src" ]] || src="$DOT/apps/firefox/chrome/$css"
        link "$src" "${prof%/}/chrome/$css"
    done
    nff=$((nff + 1))
done
((nff)) && ok "Firefox: tema shadow-materia em $nff perfil(s)."

# Vesktop (Discord): o Vencord junta o que estiver salvo com os padrões
if command -v vesktop &>/dev/null && command -v jq &>/dev/null; then
    vset="$HOME/.config/vesktop/settings/settings.json"
    mkdir -p "$(dirname "$vset")"
    [[ -s "$vset" ]] || echo '{}' > "$vset"
    tmp="$(mktemp)"
    jq '.enabledThemes = ((.enabledThemes // []) + ["shadow-materia.css"] | unique)' "$vset" > "$tmp" \
        && mv "$tmp" "$vset" && ok "Vesktop: tema shadow-materia."
fi

# ------------------------------------------------------------------
# Extras (cada um só roda se a ferramenta existir)
# ------------------------------------------------------------------
command -v fc-cache &>/dev/null && fc-cache -f >/dev/null && ok "Cache de fontes atualizado."

if command -v xdg-user-dirs-update &>/dev/null; then
    xdg-user-dirs-update && ok "Pastas do usuário (Imagens, Documentos...) criadas."
fi

# Agente SSH do gnome-keyring
if systemctl --user show-environment &>/dev/null; then
    systemctl --user enable gcr-ssh-agent.socket &>/dev/null \
        && ok "gcr-ssh-agent.socket habilitado." \
        || warn "Não consegui habilitar gcr-ssh-agent.socket (gcr instalado?)."
else
    warn "Sem sessão systemd --user: habilite depois com 'systemctl --user enable gcr-ssh-agent.socket'."
fi

# zsh como shell padrão
if command -v zsh &>/dev/null && [[ "$(getent passwd "$USER" | cut -d: -f7)" != */zsh ]]; then
    if ! $YES && confirm "Trocar o shell padrão para zsh?"; then
        chsh -s "$(command -v zsh)"
    fi
fi

[[ -d "$BACKUP" ]] && warn "Arquivos antigos salvos em: $BACKUP"
ok "Dotfiles instalados. Faça logout/login (ou \$mod+Shift+c no sway)."
