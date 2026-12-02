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
- Último hito completado: **4 · Motor de combate** ✅

| Hito | Estado |
|---|---|
| 0 · Proyecto | ✅ |
| 1 · Datos | ✅ (`tests/prueba_catalogo.gd`) |
| 2 · Generador de stats | ✅ (`tests/prueba_generador_stats.gd`) |
| 3 · Estado y guardado | ✅ (`tests/prueba_guardado.gd`) |
| 4 · Motor de combate | ✅ (`tests/prueba_tabla_tipos.gd`, `tests/prueba_combate.gd`) |
| 5–11 | pendientes |

## Configuración del proyecto
- GL Compatibility, viewport de 240×160, ventana de 960×640, stretch `viewport`, aspecto `keep`, escala `integer`, filtro Nearest y ajuste de 2D al píxel.
- Acciones: mover_arriba/abajo/izquierda/derecha (flechas, WASD, cruceta), aceptar (Z, Espacio, Enter, A), cancelar (X, Retroceso, B) y menu (Esc, Tab, Start).
- Capas físicas 2D: 1 Muros, 2 Jugador, 3 NPC, 4 Interactuables, 5 Salidas.

## Autoloads
- `Catalogo` (`scripts/autoload/catalogo.gd`): carga `data/especies` y `data/movimientos` con `ResourceLoader.list_directory`. API: `obtener_especie(id)`, `obtener_movimiento(id)`, `ids_especies()`, `especies_de_tipo(tipo)`, `movimiento_forcejeo()`.
- `EstadoJuego` (`scripts/autoload/estado_juego.gd`): personaje, nombre, monedas, mochila, equipo (`Array[DinoInstancia]`), `stats_especies`, `equipo_steller`, banderas (`bolsa_abierta`, `tutorial_hecho`, `steller_vencido`), escena, posición y dirección. API: `nueva_partida()`, `dar_dino_inicial()`, `crear_dino()`, `crear_equipo_steller()`, `curar_equipo()`, `sumar_monedas()`/`restar_monedas()` (mínimo 0), `comprar()`, `quitar_objeto()`, `bandera()`/`poner_bandera()`, `guardar()`/`cargar()`/`existe_partida()`. Señales: `monedas_cambiadas` y `mochila_cambiada`. `ruta_guardado` se puede cambiar en las pruebas.
- Orden de los autoloads: Catalogo → EstadoJuego.

## Datos
- `scripts/datos/movimiento.gd` (`Movimiento`): constantes de tipos, categorías y nombres de efectos, y los métodos `obtener_efecto()` y `obtener_efectos()`.
- `scripts/datos/dino_especie.gd` (`DinoEspecie`): `STATS = [ps, atq, def, atqe, defe, vel]`, perfil alta/normal/baja, 4 movimientos, `es_inicial` y `color_principal`.
- `scripts/datos/balance.gd` (`Balance`): TODAS las constantes de balance y economía.
- `scripts/datos/generador_stats.gd` (`GeneradorStats`): `generar(especie, rng)`, `generar_todas()`, `es_valido()`, `cumple_perfil()` y `ps_maximos()` (= PS + 30).
- `scripts/datos/dino_instancia.gd` (`DinoInstancia`): especie, nivel, stats, `ps_actual` y `pa_actuales`, con `a_diccionario()` y `desde_diccionario()`.
- `scripts/datos/objetos.gd` (`Objetos`): `POCION` y `SUPERPOCION` (nombre y cura).
- 36 movimientos en `data/movimientos/` y 14 especies en `data/especies/`. Ids en snake_case sin tildes (`t_rey`, `golpe_otonal`).

## Combate (scripts/combate/)
- `tabla_tipos.gd` (`TablaTipos`): `efectividad()`, `ataque_efectivo()` y `defensa_efectiva()` (9.2, con etapas).
- `luchador.gd` (`Luchador`): DinoInstancia + etapas, `quemadura_turnos`, `debe_recargar`, `retrocedio`, `bloqueado` (no consecutivo) y `etiqueta` ("T-REY" / "TRICE rival").
- `ia_rival.gd` (`IaRival`): `elegir(modo, propio, oponente, disponibles, rng)`, con los modos `suave`, `lider` y `azar`.
- `motor_combate.gd` (`MotorCombate`, RefCounted): `MotorCombate.new(dino_jugador, rivales, opciones, rng)`, con las opciones `puede_huir`, `mensaje_no_huir`, `modo_ia` y `nombre_entrenador`. Después `iniciar()` y `elegir_accion({"tipo":"movimiento","indice":i} | {"tipo":"objeto","id":&"pocion"} | {"tipo":"huir"})`. Corrige la acción solo si toca recargar o usar Forcejeo. Señales: `mensaje`, `ps_cambiado`, `golpe_recibido`, `movimiento_usado`, `estado_cambiado`, `etapa_cambiada`, `dino_debilitado`, `rival_enviado`, `objeto_usado` y `combate_terminado(Resultado)`. Consultas: `movimientos_disponibles()`, `movimiento_seleccionable()`, `debe_usar_forcejeo()`, `jugador_debe_recargar()`, `puede_usar_objeto()` y `ha_terminado()`.
- OJO: si una lambda conectada a una señal del motor captura el propio motor, se forma un ciclo de referencias y se pierde memoria.

## Pruebas
- Todas: `bash tests/ejecutar_pruebas.sh [filtro]` (importa y ejecuta `tests/prueba_*.gd`; falla si hay errores o advertencias).
- En los scripts `-s`, los autoloads NO existen como identificadores globales al compilar: usa `autoload("Nombre")` de `PruebaBase`.
- `tests/prueba_base.gd` (`PruebaBase`): base con `comprobar()`. Sale con código 1 si algo falla.
- `tests/prueba_catalogo.gd`: comprueba los 36 movimientos y las 14 especies contra el GDD.
- `tests/prueba_generador_stats.gd`: 1000 generaciones por especie (suma, mínimo y perfil).
- `tests/prueba_guardado.gd`: guardar, instancia nueva, cargar y comparar; monedas ≥ 0; guardado dañado.
- `tests/prueba_tabla_tipos.gd`: tabla 9.1, estadísticas por tipo (9.2) y etapas.
- `tests/prueba_combate.gd`: fórmula, golpe único, quemadura, retroceso, recarga, no consecutivo, robo de vida, multigolpe, Forcejeo, golpe propio de Cuello hoja, huir, objetos, etapas, cambio de rival, curación y 100 combates simulados.

## Escenas principales
- `scenes/arranque.tscn`: escena principal provisional: título, prueba en vivo de las 7 acciones y un bloque que se mueve por casillas.

## Interfaz
- Fuente pixel original `assets/fuentes/dino_pixel.fnt` (11 px de alto, línea de 13 px). Se regenera con `python tests/herramientas/generar_fuente_pixel.py`.
- Tema global `assets/tema_dino.tres` (`gui/theme/custom`): fuente DinoPixel de 11 px y texto color `#2B1D12`.

## Decisiones
Ver GDD sección 15 (subsección "Decisiones tomadas durante la implementación").
