#!/usr/bin/env bash
# Containers pra barra: "3/4" = rodando/total, contando só os projetos que têm algo no ar (homolog
# desligada de propósito não vira alerta). Nada rodando: o módulo some. Parado ou doente: aviso.
command -v docker >/dev/null || exit 0
docker ps -a --format '{{.Label "com.docker.compose.project"}}|{{.Names}}|{{.State}}|{{.Status}}' 2>/dev/null | jq -Rrsc '
  [split("\n")[] | select(length>0) | split("|") | {p:(if .[0]=="" then .[1] else .[0] end), n:.[1], e:.[2], s:.[3]}]
  | group_by(.p) | map(select(any(.e=="running"))) | add // []
  | if length==0 then empty else
      ([.[]|select(.e=="running")]|length) as $on |
      {text:"<span size=\"111%\">󰡨</span>  \($on)/\(length)",
       class:(if $on<length or any(.s|test("unhealthy|Restarting")) then "aviso" else "normal" end),
       tooltip:([.[]|(if .e=="running" then "●  " else "○  " end)+.n+"   "+.s]|join("\n"))} end'
