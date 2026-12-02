# PROJECT_CONTEXT — Dino-dots

Resumen corto para retomar el trabajo en otra conversación. La fuente de verdad es `docs/GDD.md`.

## Entorno
- Godot **4.7.2 estable** (no está en el PATH):
  - Editor: `C:\Users\ASUS\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`
  - Consola (pruebas headless): `...\Godot_v4.7.2-stable_win64_console.exe`
- Pruebas: `godot_console --headless --path . -s res://tests/<prueba>.gd`
- Captura de pantalla (con ventana): `godot_console --path . -s res://tests/herramientas/captura.gd -- <escena.tscn> <salida.png> [cuadros]`
- Git: solo commits locales, sin push. Un commit por hito: "Hito N: ...".

## Estado actual
- Último hito completado: **2 · Generador de stats** ✅

| Hito | Estado |
|---|---|
| 0 · Proyecto | ✅ |
| 1 · Datos | ✅ (`tests/prueba_catalogo.gd`) |
| 2 · Generador de stats | ✅ (`tests/prueba_generador_stats.gd`) |
| 3–11 | pendientes |

## Configuración del proyecto
- GL Compatibility, viewport de 240×160, ventana de 960×640, stretch `viewport`, aspecto `keep`, escala `integer`, filtro Nearest y ajuste de 2D al píxel.
- Acciones: mover_arriba/abajo/izquierda/derecha (flechas, WASD, cruceta), aceptar (Z, Espacio, Enter, A), cancelar (X, Retroceso, B) y menu (Esc, Tab, Start).
- Capas físicas 2D: 1 Muros, 2 Jugador, 3 NPC, 4 Interactuables, 5 Salidas.

## Autoloads
- `Catalogo` (`scripts/autoload/catalogo.gd`): carga `data/especies` y `data/movimientos` con `ResourceLoader.list_directory`. API: `obtener_especie(id)`, `obtener_movimiento(id)`, `ids_especies()`, `especies_de_tipo(tipo)`, `movimiento_forcejeo()`.

## Datos
- `scripts/datos/movimiento.gd` (`Movimiento`): constantes de tipos, categorías y nombres de efectos, y los métodos `obtener_efecto()` y `obtener_efectos()`.
- `scripts/datos/dino_especie.gd` (`DinoEspecie`): `STATS = [ps, atq, def, atqe, defe, vel]`, perfil alta/normal/baja, 4 movimientos, `es_inicial` y `color_principal`.
- `scripts/datos/balance.gd` (`Balance`): TODAS las constantes de balance y economía.
- `scripts/datos/generador_stats.gd` (`GeneradorStats`): `generar(especie, rng)`, `generar_todas()`, `es_valido()`, `cumple_perfil()` y `ps_maximos()` (= PS + 30).
- 36 movimientos en `data/movimientos/` y 14 especies en `data/especies/`. Ids en snake_case sin tildes (`t_rey`, `golpe_otonal`).

## Pruebas
- Todas: `bash tests/ejecutar_pruebas.sh [filtro]` (importa y ejecuta `tests/prueba_*.gd`; falla si hay errores o advertencias).
- `tests/prueba_base.gd` (`PruebaBase`): base con `comprobar()`. Sale con código 1 si algo falla.
- `tests/prueba_catalogo.gd`: comprueba los 36 movimientos y las 14 especies contra el GDD.
- `tests/prueba_generador_stats.gd`: 1000 generaciones por especie (suma, mínimo y perfil).

## Escenas principales
- `scenes/arranque.tscn`: escena principal provisional: título, prueba en vivo de las 7 acciones y un bloque que se mueve por casillas.

## Interfaz
- Fuente pixel original `assets/fuentes/dino_pixel.fnt` (11 px de alto, línea de 13 px). Se regenera con `python tests/herramientas/generar_fuente_pixel.py`.
- Tema global `assets/tema_dino.tres` (`gui/theme/custom`): fuente DinoPixel de 11 px y texto color `#2B1D12`.

## Decisiones
Ver GDD sección 15 (subsección "Decisiones tomadas durante la implementación").
