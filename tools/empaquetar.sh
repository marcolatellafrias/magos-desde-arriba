#!/usr/bin/env bash
# Exporta para Windows y arma builds/magos-desde-arriba-windows.zip. steam_appid.txt va al lado del ejecutable.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_EXE:-D:/Godot/Godot_v4.5.1-stable_win64.exe/Godot_v4.5.1-stable_win64_console.exe}"
# Una carpeta por versión, así se puede empaquetar con la anterior abierta.
OUT="builds/$(sed -n 's/^const VERSION := "\(.*\)"/\1/p' scripts/red.gd)"; ZIP="builds/magos-desde-arriba-windows.zip"
# Con ventana: precompila los shaders, y sin ventana no puede. Sin eso, la primera vez tarda medio minuto en abrir.
rm -rf "$OUT" "$ZIP"; mkdir -p "$OUT"
"$GODOT" --path . --export-release "Windows Desktop" "$OUT/MagosDesdeArriba.exe"
cp steam_appid.txt dist/LEEME.txt "$OUT/"
powershell -NoProfile -Command "Compress-Archive -Path '$OUT/*' -DestinationPath '$ZIP'"
# Si en el escritorio está el acceso directo, que abra esta versión.
powershell -NoProfile -Command "\$l = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Magos desde arriba.lnk'; if (Test-Path \$l) { \$a = (New-Object -ComObject WScript.Shell).CreateShortcut(\$l); \$a.TargetPath = (Resolve-Path '$OUT/MagosDesdeArriba.exe').Path; \$a.WorkingDirectory = (Resolve-Path '$OUT').Path; \$a.Save() }"
echo "listo: $ZIP"
