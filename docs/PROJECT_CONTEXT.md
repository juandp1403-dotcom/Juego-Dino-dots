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
- Último hito completado: **8 · Nivel 1 completo** ✅
- **GDD v2** (2026-12-02): el autor añadió la historia completa (Niveles 2 a 5 y dos finales), el equipo de hasta 5 dinos y **Dinos en lugar de Huir**. Los micro-hitos se renumeraron (GDD 14). Siguiente: **Hito 9 · Equipo y cambio de dino**, cuando el autor lo pida.

| Hito | Estado |
|---|---|
| 0 · Proyecto | ✅ |
| 1 · Datos | ✅ (`tests/prueba_catalogo.gd`) |
| 2 · Generador de stats | ✅ (`tests/prueba_generador_stats.gd`) |
| 3 · Estado y guardado | ✅ (`tests/prueba_guardado.gd`) |
| 4 · Motor de combate | ✅ (`tests/prueba_tabla_tipos.gd`, `tests/prueba_combate.gd`) |
| 5 · Pantalla de combate | ✅ (`tests/prueba_pantalla_combate.gd`; manual: F6 en `tests/escenas/prueba_pantalla_combate.tscn`) |
| 6 · Jugador y mapa | ✅ (`tests/prueba_mapa.gd`; manual: F5 → Nueva partida) |
| 7 · Nivel 0 completo | ✅ (`tests/prueba_nivel_0.gd`; manual: F5 → Nueva partida → Z frente al esqueleto) |
| 8 · Nivel 1 completo | ✅ (`tests/prueba_nivel_1.gd`; manual: F5 → Nueva partida → tutorial → salida norte) |
| 9 · Equipo y cambio de dino | pendiente |
| 10 · Título, cinemática y elegir personaje | pendiente |
| 11–14 · Niveles 2, 3, 4-5 y finales | pendientes |
| 15 · Arte y sonido | pendiente (antes hay que acordar el arte y el sonido con el autor) |
| 16 · Exportar | pendiente |

## Configuración del proyecto
- GL Compatibility, viewport de 240×160, ventana de 960×640, stretch `viewport`, aspecto `keep`, escala `integer`, filtro Nearest y ajuste de 2D al píxel.
- Acciones: mover_arriba/abajo/izquierda/derecha (flechas, WASD, cruceta), aceptar (Z, Espacio, Enter, A), cancelar (X, Retroceso, B) y menu (Esc, Tab, Start).
- Capas físicas 2D: 1 Muros, 2 Jugador, 3 NPC, 4 Interactuables, 5 Salidas.

## Autoloads
- `Catalogo` (`scripts/autoload/catalogo.gd`): carga `data/especies` y `data/movimientos` con `ResourceLoader.list_directory`. API: `obtener_especie(id)`, `obtener_movimiento(id)`, `ids_especies()`, `especies_de_tipo(tipo)`, `movimiento_forcejeo()`.
- `EstadoJuego` (`scripts/autoload/estado_juego.gd`): personaje, nombre, monedas, mochila, equipo (`Array[DinoInstancia]`), `stats_especies`, `equipo_steller`, banderas (`bolsa_abierta`, `tutorial_hecho`, `steller_vencido`), escena, posición y dirección. API: `nueva_partida()`, `dar_dino_inicial()`, `crear_dino()`, `crear_equipo_steller()`, `curar_equipo()`, `sumar_monedas()`/`restar_monedas()` (mínimo 0), `comprar()`, `quitar_objeto()`, `bandera()`/`poner_bandera()`, `guardar()`/`cargar()`/`existe_partida()`. Señales: `monedas_cambiadas` y `mochila_cambiada`. `ruta_guardado` se puede cambiar en las pruebas.
- `Transicion` (`scripts/autoload/transicion.gd`, capa 100): `await cambiar_escena(ruta)` (fundido a negro de 0.3 s), `a_negro()`, `desde_negro()`. `ocupada` es true durante el cambio.
- `Dialogo` (`scripts/autoload/dialogo.gd`, capa 20): `await decir(texto o [textos])`, `await preguntar(texto, opciones, permite_cancelar) -> int` (−1 = cancelado) y `await subtitulo(texto)` (texto centrado sobre la pantalla oscurecida). `activo` es true mientras está abierto.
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
- `motor_combate.gd` (`MotorCombate`, RefCounted): `MotorCombate.new(dino_jugador, rivales, opciones, rng)`, con las opciones `puede_huir`, `mensaje_no_huir`, `modo_ia`, `nombre_entrenador` y `criticos` (true por defecto; las pruebas de daño exacto lo apagan). Después `iniciar()` y `elegir_accion({"tipo":"movimiento","indice":i} | {"tipo":"objeto","id":&"pocion"} | {"tipo":"huir"})`. Corrige la acción solo si toca recargar o usar Forcejeo. Señales: `mensaje`, `ps_cambiado`, `golpe_recibido`, `movimiento_usado`, `estado_cambiado`, `etapa_cambiada`, `dino_debilitado`, `rival_enviado`, `objeto_usado` y `combate_terminado(Resultado)`. Consultas: `movimientos_disponibles()`, `movimiento_seleccionable()`, `debe_usar_forcejeo()`, `jugador_debe_recargar()`, `puede_usar_objeto()` y `ha_terminado()`.
- Golpe crítico (diseño del autor): 7.8 % por golpe que hace daño (`Balance.PROB_CRITICO`), ×1.5 (`MULTIPLICADOR_CRITICO`) y el mensaje "¡Un golpe crítico!" justo después del golpe. No aplica a curas, quemadura, retroceso ni al golpe propio.
- OJO: si una lambda conectada a una señal del motor captura el propio motor, se forma un ciclo de referencias y se pierde memoria.

## Interfaz (scripts/ui/)
- `caja_texto.gd` (`CajaTexto`, Panel): `await mostrar(texto, ancho, auto, esperar_final)` escribe letra por letra en páginas de 2 líneas, `fijar(texto)` lo muestra sin esperar y `limpiar()` lo borra.
- `menu_opciones.gd` (`MenuOpciones`, Control): `configurar(opciones, columnas, habilitadas)` y `await elegir()`, que devuelve el índice o −1. Ignora la entrada en el cuadro en que se activa, para que el `aceptar` que cerró un texto no elija nada. `cancelar()` lo cierra desde fuera.
- `menu_pausa.gd` (`MenuPausa`, CanvasLayer capa 15, `scenes/ui/menu_pausa.tscn`): `await abrir()`. DINOS (con la carta del dino), MOCHILA (usar pociones), GUARDAR, SALIR y CERRAR.
- `carta_dino.gd` (`CartaDino`, Control 72×100): `mostrar(especie)`, `seleccionada` y `apagada`. `CartaDino.color_de_tipo(tipo)`. Fuera del combate, los dinos se ven así.
- `elegir_inicial.gd` (`ElegirInicial`, CanvasLayer capa 12, `scenes/ui/elegir_inicial.tscn`): `await elegir([ids]) -> StringName`, con las cartas, el texto del tipo y la confirmación SÍ/NO. `ElegirInicial.descripcion_tipo(tipo)`.
- `tienda.gd` (`Tienda`, CanvasLayer capa 12, `scenes/ui/tienda.tscn`): `await abrir([{"id": Objetos.POCION, "precio": 50}])`. Lista con precios, monedas, "Tienes: N", cantidad (arriba/abajo ±1 con vuelta, izquierda/derecha ±10, hasta lo que alcance) y confirmación SÍ/NO. La cantidad se lee en `_process`.
- `barra_ps.gd` (`BarraPS`): `fijar()` y `await animar_a()`. Emite la señal `valor_mostrado`.
- La entrada se lee con `Input.is_action_just_pressed` dentro de corrutinas y de `_process`.
- `scenes/combate/pantalla_combate.tscn` (`PantallaCombate`, CanvasLayer): `await pantalla.combatir(dino, rivales, opciones)` devuelve `MotorCombate.Resultado`. Opciones extra: `mensajes_primer_turno`, `premios_victoria` (String, `{"monedas":n}` o `{"objeto":id}`) y `monedas_derrota`. Descuenta los objetos de `EstadoJuego` al usarlos.
- `scripts/combate/sprite_dino.gd` (`SpriteDino`): dibuja `sprite_frente` (64×64) a tamaño real, apoyado abajo. Con `de_espaldas`, usa `sprite_espalda` o el frente reflejado. Sin imagen, dibuja la caja de color.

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
- `tests/prueba_mapa.gd`: Nivel 0 con teclas simuladas: giro, choques, 220 pulsaciones al azar sin quedar entre casillas ni pisar obstáculos, esqueleto, salida norte (cerrada; luego ida y vuelta al Nivel 1), menú de pausa y posición guardada.
- `tests/prueba_nivel_1.gd`: Nivel 1 con teclas simuladas: distribución (tiendas de pieles junto a Arthur y Josefina, no junto a Steller), tienda (cantidad, NO, cancelar, sin monedas), curar, perder contra Steller (−15, curado, junto a Josefina), ganar (+100, Superpoción, Steller se aparta), salida "Próximamente…", guardar y cargar.
- Ayudantes de las pruebas de interfaz: espera 2 cuadros tras activarse un menú antes de pulsar (ignoran su cuadro de activación) y, en una pregunta, pulsa `aceptar` solo cuando la página está completa; si no, la pulsación puede elegir la primera opción.
- Capturas del mapa: `godot_console --path . -s res://tests/herramientas/captura_mapa.gd -- <carpeta>`. Del evento del Nivel 0: `captura_nivel_0.gd -- <carpeta>`. Del Nivel 1 (Arthur, tienda, Josefina, Steller): `captura_nivel_1.gd -- <carpeta>`.
- `tests/prueba_nivel_0.gd`: el Nivel 0 de inicio a fin con los 3 iniciales (cartas, NO en la confirmación, tutorial hasta ganar, monedas, banderas, salida abierta). Variables de entorno: `SOLO_INICIAL=t_rey` y `DEPURAR_PRUEBA=1`.
- `tests/prueba_pantalla_combate.gd`: 3 combates completos en la interfaz con teclas al azar (tutorial, líder y normal); comprueba premios, castigos y objetos.

## Escenas principales
- `scenes/arranque.tscn`: escena principal provisional (F5), hasta el título del Hito 9. Paisaje con volcán, menú (Nueva partida → Nivel 0 con Hombre, Continuar, Probar combate → `tests/escenas/prueba_pantalla_combate.tscn`, Salir) y guía de teclas dibujada como teclas que se iluminan.
- Los niveles los genera `tests/herramientas/generar_niveles.gd` (TileSet y las dos escenas) a partir de mapas en texto de **15×10 casillas** (una pantalla fija). Volver a ejecutarlo sobrescribe las escenas.
- `scenes/niveles/nivel_0_prado.tscn` (script `scripts/niveles/nivel_0_prado.gd`, extiende `Nivel`): inicio en (7,8), esqueleto en (8,5)-(9,5) y salida norte en (7,0), cerrada hasta ganar el tutorial; lleva al Nivel 1 (punto `Sur`). Evento: bolsa → `ElegirInicial` → combate tutorial (IA suave, sin huir, sin perder monedas, se repite al perder) → subtítulo. `resultados_tutorial` guarda los resultados para las pruebas.
- `scenes/niveles/nivel_1_guanaco.tscn` (script `scripts/niveles/nivel_1_guanaco.gd`): entrada sur (7,8), salida sur (7,9) al Nivel 0 (punto `Norte`), Arthur (4,4) y Josefina (10,4) junto a sus tiendas de pieles, Steller (7,1) tapando la salida norte (7,0, "Próximamente…"), cartel (8,1) y fogata. Al ganar, Steller camina a (6,1), un hueco cerrado por el cráneo y el arbusto, y se guarda `steller_vencido`. Al perder: negro, −15 monedas (lo hace la pantalla de combate), equipo curado y el jugador en el punto `JuntoJosefina` (10,5). `resultados_steller` guarda los resultados para las pruebas.

## Mapa (scripts/niveles/ y scripts/entidades/)
- `nivel.gd` (`Nivel`): estructura `Suelo` y `Obstaculos` (TileMapLayer), `Entidades` (y_sort, con `Jugador`), `Puntos` (Marker2D con meta `direccion`) y `Salidas`. Coloca al jugador, ajusta la cámara y atiende interacciones, salidas y el menú de pausa. Guarda la casilla en `EstadoJuego` tras cada paso.
- `jugador.gd` (`Jugador`, CharacterBody2D capa 2, `scenes/entidades/jugador.tscn`): casillas de 16 px, Tween de 0.2 s, `colocar(casilla, dir)`, `casilla_libre()`, `await paso_forzado(dir)` (para escenas) y `bloqueado`. Señales: `paso_terminado`, `interaccion_pedida`, `salida_pisada` y `menu_pedido`. Sprite según `EstadoJuego.personaje`.
- `interactuable.gd` (`Interactuable`, StaticBody2D capa 4): `textos` o `accion` (corrutina que recibe al jugador).
- `npc.gd` (`Npc`, extiende `Interactuable` en la capa 3, `scenes/entidades/npc.tscn`): `textura` (hoja de 3×4 cuadros como la del jugador), `direccion`, `colocar()`, `mirar()` y `await caminar(dir)`. Al hablarle se gira hacia el jugador.
- El jugador ignora `aceptar` y `menu` en el primer cuadro de física tras un texto, un menú o una transición: si la pantalla va más rápido que la física (144 Hz), la tecla que cerró el texto volvía a hablar con el NPC.
- `salida.gd` (`Salida`, Area2D capa 5): `destino`, `punto_destino`, `activa` y `mensaje_bloqueada`. Si no está activa, muestra el mensaje y el jugador retrocede.
- TileSet `assets/sprites/tiles/prado.tres`: atlas de 8×6 casillas. Filas 0-1: casillas sueltas. Filas 2-3: camino con bordes. Filas 4-5: agua con orilla. Las variantes se eligen con la máscara de vecinos N=1, E=2, S=4, O=8. Las que bloquean tienen polígono de colisión en la capa 1. Sprites del mapa: `python tests/herramientas/generar_sprites_mapa.py`.
- Arte de referencia del autor (Gemini, en `C:\Users\ASUS\Pictures\Imagenes Dino-dots`, fuera del repositorio): `python tests/herramientas/importar_arte_gemini.py "<carpeta>"` crea `assets/sprites/dinos/<id>.png` y `assets/sprites/personajes/retratos/*.png` (64×64). Los retratos de Arthur, Josefina, Steller, Hombre y Mujer quedan listos (el Hito 9 usará los de Hombre y Mujer).
- Sprites del mapa del Hito 8 (en `generar_sprites_mapa.py`): tienda de pieles 2×2 (atlas 11-14), fogata (15), `cartel.png` y las hojas de NPC `arthur.png` (cuadros de 22×32 por el bastón), `josefina.png` y `steller.png`.

## Interfaz
- Fuente pixel original `assets/fuentes/dino_pixel.fnt` (11 px de alto, línea de 13 px). Se regenera con `python tests/herramientas/generar_fuente_pixel.py`.
- Tema global `assets/tema_dino.tres` (`gui/theme/custom`): fuente DinoPixel de 11 px y texto color `#2B1D12`.

## Decisiones
Ver GDD sección 15 (subsección "Decisiones tomadas durante la implementación").
