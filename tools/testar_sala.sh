#!/bin/sh
# Teste da sala do "Jogar junto" com vários Godot na mesma máquina:
# 1 anfitrião + (N-1) convidados; o último pede para entrar no meio.
# Uso: tools/testar_sala.sh /caminho/do/godot [wifi|internet] [N (2..4)]
#  wifi:     conversam por 127.0.0.1 (PedroNet/UDP; até 4 processos por máquina)
#  internet: pelo Supabase Realtime de verdade (WebRTC direto, com o plugin)
# (opcional) SALA_GRUPO=missoes2: a sala é no Grupo 2 e os convidados não o têm
# (opcional) PONTE_TESTE=ws://127.0.0.1:8765 se o Godot não alcança o Supabase direto
G="${1:-godot}"
export DUPLA="${2:-wifi}"
export SALA_N="${3:-4}"
export RODADA="$(date +%s)$$"
cd "$(dirname "$0")/.." || exit 1
i=1
while [ "$i" -lt "$SALA_N" ]; do
	ENTRA=0; [ "$i" -eq $((SALA_N - 1)) ] && [ "$SALA_N" -gt 2 ] && ENTRA=1
	SALA_I=$i SALA_ENTRA=$ENTRA timeout 120 "$G" --headless --path . -s res://tests/_sala_guest.gd > /tmp/sala_convidado$i.log 2>&1 &
	i=$((i + 1))
done
sleep 1
timeout 120 "$G" --headless --path . -s res://tests/_sala_host.gd > /tmp/sala_anfitriao.log 2>&1
wait
for f in /tmp/sala_anfitriao.log /tmp/sala_convidado*.log; do
	echo "== $(basename $f .log)"; grep -h "PASS\|FAIL\|RESULT\|ligações" "$f"
done
