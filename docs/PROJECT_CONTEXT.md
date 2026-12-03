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
- Último hito completado: **6 · Jugador y mapa** ✅

| Hito | Estado |
|---|---|
| 0 · Proyecto | ✅ |
| 1 · Datos | ✅ (`tests/prueba_catalogo.gd`) |
| 2 · Generador de stats | ✅ (`tests/prueba_generador_stats.gd`) |
| 3 · Estado y guardado | ✅ (`tests/prueba_guardado.gd`) |
| 4 · Motor de combate | ✅ (`tests/prueba_tabla_tipos.gd`, `tests/prueba_combate.gd`) |
| 5 · Pantalla de combate | ✅ (`tests/prueba_pantalla_combate.gd`; manual: F6 en `tests/escenas/prueba_pantalla_combate.tscn`) |
| 6 · Jugador y mapa | ✅ (`tests/prueba_mapa.gd`; manual: F5 → Nueva partida) |
| 7–11 | pendientes |

## Configuración del proyecto
- GL Compatibility, viewport de 240×160, ventana de 960×640, stretch `viewport`, aspecto `keep`, escala `integer`, filtro Nearest y ajuste de 2D al píxel.
- Acciones: mover_arriba/abajo/izquierda/derecha (flechas, WASD, cruceta), aceptar (Z, Espacio, Enter, A), cancelar (X, Retroceso, B) y menu (Esc, Tab, Start).
- Capas físicas 2D: 1 Muros, 2 Jugador, 3 NPC, 4 Interactuables, 5 Salidas.

## Autoloads
- `Catalogo` (`scripts/autoload/catalogo.gd`): carga `data/especies` y `data/movimientos` con `ResourceLoader.list_directory`. API: `obtener_especie(id)`, `obtener_movimiento(id)`, `ids_especies()`, `especies_de_tipo(tipo)`, `movimiento_forcejeo()`.
- `EstadoJuego` (`scripts/autoload/estado_juego.gd`): personaje, nombre, monedas, mochila, equipo (`Array[DinoInstancia]`), `stats_especies`, `equipo_steller`, banderas (`bolsa_abierta`, `tutorial_hecho`, `steller_vencido`), escena, posición y dirección. API: `nueva_partida()`, `dar_dino_inicial()`, `crear_dino()`, `crear_equipo_steller()`, `curar_equipo()`, `sumar_monedas()`/`restar_monedas()` (mínimo 0), `comprar()`, `quitar_objeto()`, `bandera()`/`poner_bandera()`, `guardar()`/`cargar()`/`existe_partida()`. Señales: `monedas_cambiadas` y `mochila_cambiada`. `ruta_guardado` se puede cambiar en las pruebas.
- `Transicion` (`scripts/autoload/transicion.gd`, capa 100): `await cambiar_escena(ruta)` (fundido a negro de 0.3 s), `a_negro()`, `desde_negro()`. `ocupada` es true durante el cambio.
- `Dialogo` (`scripts/autoload/dialogo.gd`, capa 20): `await decir(texto o [textos])` y `await preguntar(texto, opciones, permite_cancelar) -> int` (−1 = cancelado). `activo` es true mientras está abierto.
- Orden de los autoloads: Catalogo → EstadoJuego → Transicion → Dialogo.
- `EstadoJuego.punto_entrada` (no se guarda): marcador por el que se entra al siguiente nivel.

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

## Interfaz (scripts/ui/)
- `caja_texto.gd` (`CajaTexto`, Panel): `await mostrar(texto, ancho, auto, esperar_final)` escribe letra por letra en páginas de 2 líneas, `fijar(texto)` lo muestra sin esperar y `limpiar()` lo borra.
- `menu_opciones.gd` (`MenuOpciones`, Control): `configurar(opciones, columnas, habilitadas)` y `await elegir()`, que devuelve el índice o −1. Ignora la entrada en el cuadro en que se activa, para que el `aceptar` que cerró un texto no elija nada. `cancelar()` lo cierra desde fuera.
- `menu_pausa.gd` (`MenuPausa`, CanvasLayer capa 15, `scenes/ui/menu_pausa.tscn`): `await abrir()`. DINOS, MOCHILA (usar pociones), GUARDAR, SALIR y CERRAR.
- `barra_ps.gd` (`BarraPS`): `fijar()` y `await animar_a()`. Emite la señal `valor_mostrado`.
- La entrada se lee con `Input.is_action_just_pressed` dentro de corrutinas y de `_process`.
- `scenes/combate/pantalla_combate.tscn` (`PantallaCombate`, CanvasLayer): `await pantalla.combatir(dino, rivales, opciones)` devuelve `MotorCombate.Resultado`. Opciones extra: `mensajes_primer_turno`, `premios_victoria` (String, `{"monedas":n}` o `{"objeto":id}`) y `monedas_derrota`. Descuenta los objetos de `EstadoJuego` al usarlos.
- `scripts/combate/sprite_dino.gd` (`SpriteDino`): usa `sprite_frente`/`sprite_espalda` si existen; si no, dibuja la caja de color.

## Pruebas
- Pruebas de interfaz: simula teclas con `Input.parse_input_event(InputEventAction)`, NO con `Input.action_press()`, porque desde una corrutina la pulsación puede no verse. No pongas tipos de clases que usan autoloads (p. ej. `PantallaCombate`) en scripts `-s`: usa `Node`.
- En Windows, `timeout` de Git Bash no mata el Godot hijo. Las pruebas largas deben limitarse a sí mismas (MAX_SEGUNDOS).
- Capturas de combate: `godot_console --path . -s res://tests/herramientas/captura_combate.gd -- <carpeta>`.
- Todas: `bash tests/ejecutar_pruebas.sh [filtro]` (importa y ejecuta `tests/prueba_*.gd`; falla si hay errores o advertencias).
- En los scripts `-s`, los autoloads NO existen como identificadores globales al compilar: usa `autoload("Nombre")` de `PruebaBase`.
- `tests/prueba_base.gd` (`PruebaBase`): base con `comprobar()`. Sale con código 1 si algo falla.
- `tests/prueba_catalogo.gd`: comprueba los 36 movimientos y las 14 especies contra el GDD.
- `tests/prueba_generador_stats.gd`: 1000 generaciones por especie (suma, mínimo y perfil).
- `tests/prueba_guardado.gd`: guardar, instancia nueva, cargar y comparar; monedas ≥ 0; guardado dañado.
- `tests/prueba_tabla_tipos.gd`: tabla 9.1, estadísticas por tipo (9.2) y etapas.
- `tests/prueba_combate.gd`: fórmula, golpe único, quemadura, retroceso, recarga, no consecutivo, robo de vida, multigolpe, Forcejeo, golpe propio de Cuello hoja, huir, objetos, etapas, cambio de rival, curación y 100 combates simulados.
- `tests/prueba_mapa.gd`: Nivel 0 con teclas simuladas: giro, choques, 220 pulsaciones al azar sin quedar entre casillas ni pisar obstáculos, esqueleto, salida norte, menú de pausa y posición guardada.
- Capturas del mapa: `godot_console --path . -s res://tests/herramientas/captura_mapa.gd -- <carpeta>`.
- `tests/prueba_pantalla_combate.gd`: 3 combates completos en la interfaz con teclas al azar (tutorial, líder y normal); comprueba premios, castigos y objetos.

## Escenas principales
- `scenes/arranque.tscn`: escena principal provisional (F5), hasta el título del Hito 9. Paisaje con volcán, menú (Nueva partida → Nivel 0 con Hombre, Continuar, Probar combate → `tests/escenas/prueba_pantalla_combate.tscn`, Salir) y guía de teclas dibujada como teclas que se iluminan.
- `scenes/niveles/nivel_0_prado.tscn` (script `scripts/niveles/nivel_0_prado.gd`, extiende `Nivel`): generada por `tests/herramientas/generar_nivel_0.gd` a partir de un mapa en texto (20×22 casillas). Inicio (9,19), esqueleto en (11,14)-(12,14), salida norte en (9,0)-(10,0).

## Mapa (scripts/niveles/ y scripts/entidades/)
- `nivel.gd` (`Nivel`): estructura `Suelo` y `Obstaculos` (TileMapLayer), `Entidades` (y_sort, con `Jugador`), `Puntos` (Marker2D con meta `direccion`) y `Salidas`. Coloca al jugador, ajusta la cámara y atiende interacciones, salidas y el menú de pausa. Guarda la casilla en `EstadoJuego` tras cada paso.
- `jugador.gd` (`Jugador`, CharacterBody2D capa 2, `scenes/entidades/jugador.tscn`): casillas de 16 px, Tween de 0.2 s, `colocar(casilla, dir)`, `casilla_libre()`, `bloqueado`. Señales: `paso_terminado`, `interaccion_pedida`, `salida_pisada` y `menu_pedido`. Sprite según `EstadoJuego.personaje`.
- `interactuable.gd` (`Interactuable`, StaticBody2D capa 4): `textos` o `accion` (corrutina que recibe al jugador).
- `salida.gd` (`Salida`, Area2D capa 5): `destino`, `punto_destino` y `activa`.
- TileSet `assets/sprites/tiles/prado.tres`: atlas de 4×3 casillas. Las que bloquean tienen polígono de colisión en la capa 1. Sprites generados por `python tests/herramientas/generar_sprites_mapa.py`.

## Interfaz
- Fuente pixel original `assets/fuentes/dino_pixel.fnt` (11 px de alto, línea de 13 px). Se regenera con `python tests/herramientas/generar_fuente_pixel.py`.
- Tema global `assets/tema_dino.tres` (`gui/theme/custom`): fuente DinoPixel de 11 px y texto color `#2B1D12`.

## Decisiones
Ver GDD sección 15 (subsección "Decisiones tomadas durante la implementación").
