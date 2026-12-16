#!/usr/bin/env bash
# Sino: branco sem nada novo, colorido com a quantidade, riscado no não perturbe. Por assinatura.
env --default-signal=PIPE swaync-client -swb | jq --unbuffered -c '(.text|tonumber? // 0) as $n | (.alt|test("dnd|inhibited")) as $q
  | {text:((if $q then "󰂛" else "󰂚" end) + (if $n>0 then "<span size=\"90%\">  \($n)</span>" else "" end)),
     class:(if $q then "quieto" elif $n>0 then "novas" else "vazio" end),
     tooltip:(if $n==0 then "Sem notificações" elif $n==1 then "1 notificação" else "\($n) notificações" end)}'
