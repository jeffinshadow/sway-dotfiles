#!/bin/sh
# Menu de aplicativos com abas; se já houver um rofi aberto, fecha
pkill -x rofi && exit 0
exec rofi -show drun -theme ~/.config/rofi/themes/giratina-menu.rasi
