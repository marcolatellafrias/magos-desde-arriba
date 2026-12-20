#!/usr/bin/env bash
# Corre una o varias pruebas, aceleradas: el reloj del juego avanza siempre lo mismo por cuadro, sin
# esperar a que pase de verdad y sin dibujar. Trazos, ritmos y esperas van todos más rápido, y sale
# siempre igual. Van varias a la vez.
#   bash tests/probar.sh ritos pergaminos       rápidas, sin ventana ni fotos
#   FOTOS=1 bash tests/probar.sh ritos          con ventana, y deja las fotos en user://f_*.png
#   NORMAL=1 bash tests/probar.sh ritos         a velocidad real, para mirar
# Las de dos jugadores (tests/coop.sh) van siempre a velocidad real.
cd "$(dirname "$0")/.."
G="${GODOT:-D:/Godot/Godot_v4.5.1-stable_win64.exe/Godot_v4.5.1-stable_win64_console.exe}"
modo="--headless --fixed-fps 60"
[ -n "$FOTOS" ] && modo="--resolution 1280x720 --windowed --fixed-fps 60 --disable-vsync"
[ -n "$NORMAL" ] && modo="--resolution 1280x720 --windowed"
"$G" --headless --path . --import 2>&1 | grep -E -A2 "Parse Error|SCRIPT ERROR"
tmp=$(mktemp -d)
una() {
	local a=$SECONDS
	local casa="$APPDATA"
	if [ -z "$FOTOS$NORMAL" ]; then  # cada una con sus opciones guardadas: van juntas
		mkdir -p "$tmp/casa_$1"; casa="$(cygpath -w "$tmp/casa_$1")"
	fi
	APPDATA="$casa" timeout 200 "$G" --path . $modo -s "tests/$1.gd" > "$tmp/$1" 2>&1
	{
		echo "== $1: $(grep -c '^\[ok' "$tmp/$1") bien, $(grep -E '^fallas' "$tmp/$1" || echo 'fallas: no terminó') ($((SECONDS - a)) s)"
		grep -E '^\[FALLA|^   [a-z]' "$tmp/$1" | grep -v "at: cleanup"
		grep -A5 "SCRIPT ERROR" "$tmp/$1" | head -20
	} > "$tmp/$1.sale"
	cat "$tmp/$1.sale"
}
for t in "$@"; do
	una "$t" &
	[ -n "$FOTOS$NORMAL" ] && wait
done
wait
! grep -h '^== ' "$tmp"/*.sale | grep -qv 'fallas: 0'
