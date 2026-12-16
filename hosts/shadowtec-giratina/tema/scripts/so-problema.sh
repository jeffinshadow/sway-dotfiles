#!/usr/bin/env bash
# so-problema.sh <script da waybar>: mostra o módulo só quando o estado não é normal (barra quieta).
"$@" | jq -c 'select(.class | IN("warning","critical")) | if (.text|test("span")) then .text="󰀦" else . end'
