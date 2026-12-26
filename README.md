# Shadow Materia — Sway

Dotfiles do Sway com a paleta **Shadow Materia**: o mesmo visual do rice KDE
([chinesedemocracy-dotfiles](https://github.com/jeffinshadow/chinesedemocracy-dotfiles))
e do GTK antigo do i3, num ambiente Wayland com apps GTK.

Servem pra qualquer máquina. O que muda entre elas fica em `hosts/<hostname>/`.

| Máquina | Perfil |
|---|---|
| `shadowtec-latios` | Visual próprio em SwayFX (azul). Latitude 7280: escala 1.0 com texto 1.1× (igual à giratina), waybar maior, kanshi, tampa, suspensão |
| `shadowtec-giratina` | Visual próprio em SwayFX (vermelho, ver "Visual por máquina"). Desktop/servidor 24/7: monitor 32" 1440p a 144 Hz (atrás de um KVM), subpixel RGB, ghostty 10, sem suspensão, mouse flat |
| qualquer outra | `hosts/default` |

## Instalação

```bash
git clone https://github.com/jeffinshadow/sway-dotfiles ~/.dotfiles
cd ~/.dotfiles
./install.sh --packages     # instala pacotes + liga as configs
./install.sh                # só liga as configs
./install.sh --host NOME    # força um perfil de hosts/
```

As configs viram **symlinks** pro repo: editou aqui, mudou no sistema.
Tudo o que já existia vai pra `~/.dotfiles-backup-<data>/`.
Rodar de novo é seguro.

## Componentes

| Papel | Escolha |
|---|---|
| Compositor | Sway (puro) |
| Barra | Waybar: fundo transparente, só as pílulas `#1A1A1C` (raio 8) sobre o papel de parede; encostada no topo; relógio à direita; pílula "sistema" com CPU/memória/GPU/discos no tooltip (fica âmbar/vermelho em alerta) |
| Lançador | Rofi 2 (Wayland nativo), centralizado |
| Terminal | Ghostty: GTK4, imagens (protocolo kitty), Nerd Font |
| Arquivos | Nautilus |
| Notificações, painel rápido / OSD | swaync (Super+,) / swayosd |
| Bloqueio | swaylock + swayidle |
| Login | greetd + tuigreet (configurado pelo deploy da máquina). Na giratina, ReGreet gráfico sobre um sway mínimo: `sudo tools/greetd-instalar.sh` aplica `hosts/<host>/greetd/`; host sem essa pasta fica no tuigreet |
| Ajustes de hardware | `hosts/<host>/{cpu,gpu}/` (na giratina: uncore do Xeon e undervolt da RX 9050): scripts em `/usr/local/bin` e units do sistema. O `install.sh` confere e avisa quando há o que aplicar; quem aplica é `sudo tools/ajustes-instalar.sh` |
| Tema GTK3 | adw-gtk3-dark + paleta em `gtk-3.0/gtk.css` |
| Tema GTK4 | libadwaita + paleta em `gtk-4.0/gtk.css` |
| Tema Qt | qt6ct + Fusion + paleta `ShadowMateria.conf` |
| Ícones / cursor | Papirus-Dark (pastas na cor da máquina: `pastas-cor.sh`) / Bibata Modern Ice |
| Fontes | Google Sans (UI) / Google Sans Code (mono) |
| Shell | zsh + starship + fastfetch |
| Multiplexador | tmux (abre/reanexa a sessão `main` sozinho em todo SSH) |
| Temas de apps | Paleta Shadow Materia também no btop, vim (`colorscheme shadow-materia`), GNOME Text Editor, foot, Vesktop/Discord, fzf e tmux. Firefox (`apps/firefox`: userChrome/userContent, ligados em cada perfil) e Chromium (extensão de tema via `chromium-flags.conf`) também. LibreOffice, VLC e afins seguem o GTK/qt6ct |

## Visual por máquina

`hosts/<máquina>/home/` espelha o `$HOME` e vence `home/`: o arquivo de lá entra no lugar do geral só
naquela máquina. `hosts/<máquina>/tema/` vira `~/.config/shadow-tema`. Usam as duas: giratina em
vermelho, latios em azul.

- `tema/sway.conf`: cores, bordas, espaços e atalhos; `tema/fx-1.conf`: cantos, vidro e sombra. O
  `qual-sway.sh` só carrega os efeitos se quem roda é o SwayFX (com o Sway comum fica `fx-0.conf`).
- `tema/widgets/`: Quickshell (ilha, logo, monitor em pé). O `shell.qml` e os `tema/scripts/` são os da giratina
  (na latios são links relativos); por máquina mudam só `Tema.qml` (cor) e `maquina.env` (posição da logo, ritmo).
- `tema/icones/`: gerados por `tools/tema-icones.py <destino> <cor-off> <cor-on> [nomes]`.
- `home/.config/`: waybar, swaync, rofi, starship e hyprlock.
- Bloqueio: `scripts/bloquear.sh` usa o hyprlock onde há config dele; se cair, o swaylock assume.
  Emergência: Ctrl+Alt+F2, entrar e `pkill -x hyprlock`.
- Latios: o painel tem Wi-Fi, Bluetooth e espelhar no lugar de jogo, TV e FreeSync; o brilho é o da tela interna; o
  bloqueio vale em qualquer monitor (tampa fechada, projetor). No Arch puro o `swayfx` vem do AUR (`aur.txt`):
  depois do `git pull`, rodar `./install.sh --packages` (sem `--yes`), aceitar a troca do sway e entrar de novo na
  sessão. Antes disso tudo funciona no Sway comum, sem vidro nem widgets.
- Voltar ao Sway comum: `sudo pacman -S sway` e entrar de novo na sessão.

## Paleta

Shadow Materia híbrida (Material 3): referência completa, inclusive o tema
claro, em [PALETA-HIBRIDA.md](PALETA-HIBRIDA.md). Resumo do escuro:

| Cor | Hex | Uso |
|---|---|---|
| Fundo mais fundo | `#0C0D0E` | Atrás de tudo |
| Fundo | `#131314` | Fundo de janela, terminal, rofi |
| Contêiner | `#1A1A1C` | Cards, campos, pílulas |
| Contêiner alto / mais alto | `#222324` / `#2C2C2D` | Menus, popovers / avisos, hover |
| Divisores | `#323235` / `#49494B` | Bordas inativas / bordas de campo |
| Primário | `#5294E2` | Foco, workspace ativa (texto sobre ele: `#0B0D10`) |
| Primário claro | `#8AB8F0` | Links, ícones ativos, cursor |
| Contêiner primário | `#183A61` | Seleção (sólida, sem transparência) |
| Texto / apagado | `#F0EDEE` / `#919093` | Corpo / rótulos |
| Status | `#F28B82` `#F2DA66` `#78CA9F` `#B98EFF` `#62C7E0` | Erro, aviso, ok, roxo, ciano |

## Atalhos principais

| Tecla | Ação |
|---|---|
| `Super+F1` ou botão direito no logo do Arch | Esta cola de atalhos (gerada do config) |
| `Super+Enter` | Terminal · na latios, `Super+Shift+Enter` abre SSH na giratina |
| `Super+d` | Rofi (apps) · `Super+Tab` janelas |
| `Super+n` / `Super+b` | Nautilus / Firefox |
| `Super+q` | Fechar janela |
| `Super+j k l ç` (ou setas) | Foco · `+Shift` move |
| `Super+h` / `Super+Shift+v` | Divisão horizontal / vertical |
| `Super+e` | Alterna a direção da divisão |
| `Super+Shift+m` | Microfone mudo (avisa na barra) |
| `Super+Shift+Espaço` ou `Super+Shift+f` | Flutuante ↔ lado a lado (flutuante abre a 65%×70%, centralizada, com aviso) |
| `Super+r` | Modo redimensionar (passos de 40px; `Shift` = 10px) |
| `Super+v` | Histórico da área de transferência (nwg-clipman, como o Win+V) |
| `Super+Shift+t` / `Super+Shift+p` | Copiar texto de uma área (OCR) / cor de um pixel (#hex) |
| `Super+p` | Monitor externo: estender ↔ espelhar |
| `Super+x` | Bloquear |
| `Super+Shift+e` | Menu de energia (sair/reiniciar/desligar pedem confirmação) |
| `Super+.` / `Super+Shift+.` | Dispensar / reabrir notificação |
| `Super+Shift+n` | Não perturbe (sino na barra) |
| `Print` / `Ctrl+Print` / `Shift+Print` | Captura: tela / área (swappy) / janela |
| `Super+Print` / `Super+Shift+Print` | Gravar área / tela (de novo: parar; REC na barra) |
| `Super+1…0` | Workspace (apertar a atual volta pra anterior). Na barra, número + ícones das janelas abertas |

## Nova máquina

```bash
cp -r hosts/default hosts/<hostname>
$EDITOR hosts/<hostname>/sway.conf    # monitores, escala de texto, energia
$EDITOR hosts/<hostname>/waybar.css   # tamanho da barra
cp foto.png hosts/<hostname>/wallpaper.png   # opcional (sem ele: shadow-principal)
$EDITOR hosts/<hostname>/environment.conf    # opcional: variáveis de sessão (environment.d)
$EDITOR hosts/<hostname>/packages.txt        # opcional: pacotes só dessa máquina
$EDITOR hosts/<hostname>/fastfetch.args      # opcional: argumentos do fastfetch (tamanho da logo)
./install.sh
```
