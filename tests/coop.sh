#!/usr/bin/env bash
# Abre dos juegos, los conecta y compara lo que vio cada uno. `coop.sh duelo` prueba el fuego amigo y las etapas.
P="tests/${1:-coop}.gd"
cd "$(dirname "$0")/.."
GODOT="${GODOT_EXE:-D:/Godot/Godot_v4.5.1-stable_win64.exe/Godot_v4.5.1-stable_win64_console.exe}"
A="${TMPDIR:-.godot}/coop_host.txt"; B="${TMPDIR:-.godot}/coop_amigo.txt"
timeout 120 "$GODOT" --path . --resolution 960x540 --windowed --position 20,40 -s $P -- --host-local > "$A" 2>&1 &
sleep 1.5
timeout 120 "$GODOT" --path . --resolution 960x540 --windowed --position 1000,40 -s $P -- --join-local > "$B" 2>&1
wait
grep -hE "^\[|fallas|se va" "$A" "$B"; grep -hA4 "ERROR" "$A" "$B" | grep -v "RID alloc" | head -40
python tests/coop_comparar.py "$A" "$B"
