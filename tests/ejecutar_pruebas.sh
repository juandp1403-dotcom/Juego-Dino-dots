#!/usr/bin/env bash
# Ejecuta todas las pruebas headless (tests/prueba_*.gd).
# Uso (desde la raíz del proyecto):  bash tests/ejecutar_pruebas.sh [filtro]
# Variable opcional GODOT con la ruta del ejecutable de consola de Godot 4.
GODOT="${GODOT:-/c/Users/ASUS/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}"
cd "$(dirname "$0")/.." || exit 1
"$GODOT" --headless --path . --import > /dev/null 2>&1
fallidas=0
for prueba in tests/prueba_*${1}*.gd; do
	[ "$prueba" = "tests/prueba_base.gd" ] && continue
	salida=$("$GODOT" --headless --path . -s "res://$prueba" 2>&1)
	codigo=$?
	if [ $codigo -ne 0 ] || echo "$salida" | grep -qE "SCRIPT ERROR|^ERROR"; then
		echo "✗ $prueba"
		echo "$salida" | grep -vE "^Godot Engine" | tail -40
		fallidas=$((fallidas + 1))
	else
		echo "✓ $prueba  ($(echo "$salida" | grep -- '-- ' | tr -d '-'))"
		# Las advertencias no hacen fallar la prueba (algunas son provocadas a propósito), pero se muestran.
		echo "$salida" | grep -E "^WARNING" | sed 's/^/    aviso: /'
	fi
done
echo "Pruebas fallidas: $fallidas"
exit $fallidas
