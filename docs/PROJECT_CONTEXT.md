# PROJECT_CONTEXT — Dino-dots

Resumen corto para retomar el trabajo en otra conversación. La fuente de verdad es `docs/GDD.md`.

## Entorno
- Godot **4.7.2 estable** (no está en el PATH):
  - Editor: `C:\Users\ASUS\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`
  - Consola (pruebas headless): `...\Godot_v4.7.2-stable_win64_console.exe`
- Pruebas: `godot_console --headless --path . -s res://tests/<prueba>.gd`
- **Exportar:** `godot_console --headless --path . --export-release "Windows" build/Dino-dots.exe` (`export_presets.cfg`; hace falta la plantilla de Windows de Godot 4.7.2). `build/` no se sube a Git y `tests/` no entra en el `.exe`: ningún script del juego puede depender de `res://tests/`. El icono lo pinta `tests/herramientas/pintar_icono.py`.
- **Producción (Coolify):** `docker-compose.yml` construye `despliegue/Dockerfile`: `servidor.mjs` (Node) entrega `despliegue/web` y guarda las partidas en PostgreSQL con la variable de entorno `DATABASE_URL` (nunca va en el código). El juego solo le habla desde el navegador: `EstadoJuego.guardar()` → `POST /api/partida`. Tablas en `despliegue/base_de_datos.sql`; `DinoEspecie.numero` es el id del dino y `EstadoJuego.ESCENARIOS`, el texto de la columna `escenario`. Tras cambiar el juego hay que volver a exportar: `godot_console --headless --path . --export-release "Web" despliegue/web/index.html`, y subir esa carpeta a Git.
- **Página web:** `despliegue/plantilla.html` (pantalla de carga; Godot la usa al exportar). Sus imágenes: `python tests/herramientas/pintar_carga.py` y `pintar_mozza.py`.
- Captura de pantalla (con ventana): `godot_console --path . -s res://tests/herramientas/captura.gd -- <escena.tscn> <salida.png> [cuadros]`
- **Documentación en GitHub:** `README.md` usa `docs/capturas/`. Si cambian los `.docx`, ejecuta `python tests/herramientas/documentos_a_md.py` (los copia a `docs/HISTORIA.md` y `docs/DISENOS.md`).
- Git: solo commits locales, sin push. Un commit por hito: "Hito N: ...".

## Estado actual
- Último hito completado: **16 · Exportar** ✅, el último del GDD (antes, **15 · Arte y sonido** ✅ y el **postgame** ✅, escenas 8 a 10 de la historia)
- Después del Hito 9 se hizo la **mejora visual** con 4 referencias del autor (GDD 15.1, "Arte"). Ese estilo es el estándar de todos los visuales del juego.
- **GDD v2** (2026-12-02): el autor añadió la historia completa (Niveles 2 a 5 y dos finales), el equipo de hasta 5 dinos y **Dinos en lugar de Huir**. Los micro-hitos se renumeraron (GDD 14). Los 16 hitos están completos.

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
| 9 · Equipo y cambio de dino | ✅ (`tests/prueba_combate.gd`, `tests/prueba_pantalla_combate.gd`, `tests/prueba_menu_equipo.gd`; manual: F6 en `tests/escenas/prueba_pantalla_combate.tscn` → "Rival de 3 dinos" / "Dar dino (máx 5)") |
| 10 · Título, cinemática y elegir personaje | ✅ (`tests/prueba_inicio.gd`; manual: F5 → Nueva partida) |
| 11 · Nivel 2 — Tribu de los Tesos | ✅ (`tests/prueba_nivel_2.gd`; manual: vencer a Steller y salir por el norte del Nivel 1) |
| 12 · Nivel 3 — Ladera del volcán | ✅ (`tests/prueba_nivel_3.gd`; manual: vencer a Rosendo y salir por el norte del Nivel 2) |
| 13 · Niveles 4 y 5 — Cueva y cima | ✅ (`tests/prueba_nivel_4.gd`, `tests/prueba_nivel_5.gd`; manual: vencer a Kelvin y entrar en la cueva) |
| 14 · Finales | ✅ (`tests/prueba_nivel_5.gd`; manual: vencer a Sekita o perder contra él) |
| Postgame (Arctodus) | ✅ (`tests/prueba_postgame.gd`; manual: terminar la historia y pulsar Continuar) |
| 15 · Arte y sonido | ✅ (`tests/prueba_sonido.gd`; manual: F5 con altavoces) |
| 16 · Exportar | ✅ (manual: abrir `build/Dino-dots.exe` desde cualquier carpeta) |

## Configuración del proyecto
- GL Compatibility, viewport de 240×160, ventana de 960×640, stretch `viewport`, aspecto `keep`, escala `integer`, filtro Nearest y ajuste de 2D al píxel.
- Acciones: mover_arriba/abajo/izquierda/derecha (flechas, WASD, cruceta), aceptar (Z, Espacio, Enter, A), cancelar (X, Retroceso, B) y menu (Esc, Tab, Start).
- Capas físicas 2D: 1 Muros, 2 Jugador, 3 NPC, 4 Interactuables, 5 Salidas.

## Autoloads
- `Catalogo` (`scripts/autoload/catalogo.gd`): carga `data/especies` y `data/movimientos` con `ResourceLoader.list_directory`. API: `obtener_especie(id)`, `obtener_movimiento(id)`, `ids_especies()`, `especies_de_tipo(tipo)`, `movimiento_forcejeo()`.
- `EstadoJuego` (`scripts/autoload/estado_juego.gd`): personaje, nombre, monedas, mochila, equipo (`Array[DinoInstancia]`), `stats_especies`, `equipo_steller`, `equipo_rosendo`, `equipo_kelvin`, `equipo_sekita`, banderas (`bolsa_abierta`, `tutorial_hecho`, `steller_vencido`, `regalo_nivel_2`, `subordinado_vencido`, `rosendo_vencido`, `regalo_nivel_3`, `amigos_vencidos`, `kelvin_vencido`, `albeiro_cueva`, `final_bueno`, `final_malo`), escena, posición y dirección. API: `nueva_partida()`, `dar_dino_inicial()`, `crear_dino()`, `crear_equipo_steller()`, `crear_equipo_rosendo()`, `crear_equipo_subordinado()`, `crear_equipo_kelvin()`, `crear_equipo_sekita(bestia)`, `crear_equipo_de_tipos(tipos, excluidas)` (Alfi y Lucía), `agregar_dino(id) -> bool` (máximo `Balance.MAX_EQUIPO` = 5), `equipo_lleno()`, `intercambiar_dinos(a, b)`, `equipo_puede_luchar()`, `curar_equipo()`, `sumar_monedas()`/`restar_monedas()` (mínimo 0), `comprar()`, `quitar_objeto()`, `bandera()`/`poner_bandera()`, `guardar()`/`cargar()`/`existe_partida()`. Señales: `monedas_cambiadas` y `mochila_cambiada`. `ruta_guardado` se puede cambiar en las pruebas. `nueva_partida()` lee el guardado anterior para no repetir los equipos de los líderes (`MAX_REPETIDOS`) ni los regalos (`regalos_ofrecidos`, `regalos_anteriores`).
- `Transicion` (`scripts/autoload/transicion.gd`, capa 100): `await cambiar_escena(ruta, resumen)` (se cierra en un círculo sobre el jugador, o con un fundido si no hay; `resumen` se lee sobre la escena nueva), `a_negro()`, `desde_negro()`. `ocupada` es true durante el cambio.
- `Dialogo` (`scripts/autoload/dialogo.gd`, capa 20): `await decir(texto o [textos], quien)`, `await preguntar(texto, opciones, permite_cancelar, quien) -> int` (−1 = cancelado) y `await subtitulo(texto)` (texto centrado sobre la pantalla oscurecida). `activo` es true mientras está abierto.
- `Sonido` (`scripts/autoload/sonido.gd`): `escena(nombre)` (tabla `ESCENAS`), `musica(id)`, `ambiente(id)`, `grito(especie, herido)` (en cola: nunca se mezclan), `efecto(id)` y `suceso(id, segundos)`. Los volúmenes están en los canales de `default_bus_layout.tres` (Ambiente al 75 %; Musica baja sola con los gritos).
- Orden de los autoloads: Sonido → Catalogo → EstadoJuego → Transicion → Dialogo.
- `EstadoJuego.punto_entrada` (no se guarda): marcador por el que se entra al siguiente nivel.

## Datos
- `scripts/datos/movimiento.gd` (`Movimiento`): constantes de tipos, categorías y nombres de efectos, y los métodos `obtener_efecto()` y `obtener_efectos()`.
- `scripts/datos/dino_especie.gd` (`DinoEspecie`): `STATS = [ps, atq, def, atqe, defe, vel]`, perfil alta/normal/baja, 4 movimientos, `es_inicial` y `color_principal`.
- `scripts/datos/balance.gd` (`Balance`): TODAS las constantes de balance y economía.
- `scripts/datos/generador_stats.gd` (`GeneradorStats`): `generar(especie, rng)`, `generar_todas()`, `es_valido()`, `cumple_perfil()` y `ps_maximos()` (= PS + 30).
- `scripts/datos/dino_instancia.gd` (`DinoInstancia`): especie, nivel, stats, `ps_actual` y `pa_actuales`, con `a_diccionario()` y `desde_diccionario()`.
- `scripts/datos/objetos.gd` (`Objetos`): `POCION` y `SUPERPOCION` (nombre y cura).
- 40 movimientos en `data/movimientos/` y 15 especies en `data/especies/`. Ids en snake_case sin tildes (`t_rey`, `golpe_otonal`).

## Combate (scripts/combate/)
- `tabla_tipos.gd` (`TablaTipos`): `efectividad()`, `ataque_efectivo()` y `defensa_efectiva()` (9.2, con etapas).
- `luchador.gd` (`Luchador`): DinoInstancia + etapas, `quemadura_turnos`, `debe_recargar`, `retrocedio`, `bloqueado` (no consecutivo) y `etiqueta` ("T-REY" / "TRICE rival").
- `ia_rival.gd` (`IaRival`): `elegir(modo, propio, oponente, disponibles, rng)`, con los modos `suave`, `entrenador` (50 % el mejor), `lider` (70 %) y `azar`. Los rivales nunca cambian de dino.
- `motor_combate.gd` (`MotorCombate`, RefCounted): `MotorCombate.new(equipo_jugador, rivales, opciones, rng)` (los dos son `Array[DinoInstancia]`), con las opciones `modo_ia`, `nombre_entrenador`, `textos_entre_dinos` (`{n: [textos]}`: lo que dice el entrenador después de que cae su dino n, desde 0) y `criticos` (true por defecto; las pruebas de daño exacto lo apagan). Ya no se puede huir. Después `iniciar()` y `elegir_accion({"tipo":"movimiento","indice":i} | {"tipo":"objeto","id":&"pocion","indice":dino} | {"tipo":"cambio","indice":dino})`. Un cambio no válido se ignora sin gastar el turno. El cambio y los objetos van primero. Corrige la acción solo si toca recargar o usar Forcejeo. Estado `CAMBIO_OBLIGADO` cuando cae el dino del jugador y le quedan otros: `esperando_cambio_obligado()` y `elegir_cambio_obligado(i)`. `equipo`, `indice_activo` y `jugador` (el activo). Señales: `mensaje`, `ps_cambiado`, `golpe_recibido`, `movimiento_usado`, `estado_cambiado`, `etapa_cambiada`, `dino_debilitado`, `rival_enviado`, `jugador_retirado`, `jugador_enviado`, `entrenador_habla(textos)`, `objeto_usado` y `combate_terminado(Resultado)`. Consultas: `movimientos_disponibles()`, `movimiento_seleccionable()`, `debe_usar_forcejeo()`, `jugador_debe_recargar()`, `puede_usar_objeto(id, indice)`, `puede_cambiar_a(i)`, `dinos_para_cambio()`, `estado_equipo_jugador()`/`estado_equipo_rival()` y `ha_terminado()`.
- Al cambiar de dino, el que sale pierde la recarga y el bloqueo; las etapas (hasta acabar el combate) y la quemadura se quedan con él.
- Golpe crítico (diseño del autor): 7.8 % por golpe que hace daño (`Balance.PROB_CRITICO`), ×1.5 (`MULTIPLICADOR_CRITICO`) y el mensaje "¡Un golpe crítico!" justo después del golpe. No aplica a curas, quemadura, retroceso ni al golpe propio.
- OJO: si una lambda conectada a una señal del motor captura el propio motor, se forma un ciclo de referencias y se pierde memoria.

## Interfaz (scripts/ui/)
- `caja_texto.gd` (`CajaTexto`, Panel): `await mostrar(texto, ancho, auto, esperar_final, quien)` escribe letra por letra en páginas de 2 líneas (con `quien`, cada página empieza por "Nombre:" en color), `fijar(texto)` lo muestra sin esperar y `limpiar()` lo borra. `esperando` es true mientras espera `aceptar` (las pruebas pulsan solo entonces).
- `menu_opciones.gd` (`MenuOpciones`, Control): `configurar(opciones, columnas, habilitadas)` y `await elegir()`, que devuelve el índice o −1. Ignora la entrada en el cuadro en que se activa, para que el `aceptar` que cerró un texto no elija nada. `cancelar()` lo cierra desde fuera.
- `menu_pausa.gd` (`MenuPausa`, CanvasLayer capa 15, `scenes/ui/menu_pausa.tscn`): `await abrir()`. DINOS (pantalla del equipo con DATOS / MOVER / VOLVER), MOCHILA (el objeto se usa eligiendo el dino y, con la Hierba Med., el ataque), TIPOS (tabla), GUARDAR, SALIR y CERRAR. `pantalla_equipo` mientras está abierta.
- `pantalla_equipo.gd` (`PantallaEquipo`, Panel 240×160): `configurar(dinos, activo)`, `await elegir(texto, permite_cancelar) -> int`, `await elegir_opcion(opciones) -> int` (submenú), `await elegir_ataque(i) -> int`, `await avisar(texto)`, `esperando_aviso()` y `await ver_datos(i)`. Filas con nombre, tipo, LUCHANDO/DEBILITADO y barra de PS. La usan el combate y el menú de pausa.
- `hoja_dino.gd` (`HojaDino`, Panel): carta a la derecha; nombre, tipo, PS, ataques y stats a la izquierda. `aceptar` en un ataque muestra lo que hace (`Movimiento.describir()`). `mostrar(dino)`, señal `cerrada`, `HojaDino.insignia()`.
- `panel_tipos.gd` (`PanelTipos`, Panel): tabla de tipos (fuerte y débil). `resaltar(tipo)`. La usan el Nivel 0 y el menú de pausa.
- `puntos_equipo.gd` (`PuntosEquipo`): un punto por dino (lleno = puede luchar). `fijar(estados)`.
- `carta_dino.gd` (`CartaDino`, Control 72×100): `mostrar(especie)`, `seleccionada` y `apagada`. `CartaDino.color_de_tipo(tipo)`. Fuera del combate, los dinos se ven así.
- `elegir_inicial.gd` (`ElegirInicial`, CanvasLayer capa 12, `scenes/ui/elegir_inicial.tscn`): `await elegir([ids]) -> StringName`, con las cartas, el texto del tipo y la confirmación SÍ/NO. `ElegirInicial.descripcion_tipo(tipo)`.
- `tienda.gd` (`Tienda`, CanvasLayer capa 12, `scenes/ui/tienda.tscn`): `await abrir([{"id": Objetos.POCION, "precio": 50}])`. Lista con precios, monedas, "Tienes: N", cantidad (arriba/abajo ±1 con vuelta, izquierda/derecha ±10, hasta lo que alcance) y confirmación SÍ/NO. La cantidad se lee en `_process`.
- `barra_ps.gd` (`BarraPS`): `fijar()` y `await animar_a()`. Emite la señal `valor_mostrado`.
- La entrada se lee con `Input.is_action_just_pressed` dentro de corrutinas y de `_process`.
- `scenes/combate/pantalla_combate.tscn` (`PantallaCombate`, CanvasLayer): `await pantalla.combatir(equipo, rivales, opciones)` devuelve `MotorCombate.Resultado`. Acciones LUCHAR / DINOS / MOCHILA (el menú recuerda la última). Opciones extra: `mensajes_primer_turno`, `premios_victoria` (String, `{"monedas":n}` o `{"objeto":id}`), `monedas_derrota`, `quien` (nombre que se ve cuando habla el entrenador), `textos_derrota` (lo que dice el entrenador si el jugador pierde) y `retrato_entrenador` (Texture2D: entra cuando el entrenador habla entre dinos y al ganar). Descuenta los objetos de `EstadoJuego` al usarlos. El fondo es `assets/sprites/ui/combate_<escena>.png` (tabla `FONDOS` de `generar_ui.py`) o, si no existe, `combate_fondo.png`. Los eventos del motor se encolan y se reproducen después; por eso "enviado" lleva los PS del momento en que salió el dino.
- `scripts/combate/sprite_dino.gd` (`SpriteDino`): dibuja `sprite_frente` a tamaño real (52 a 92 px), apoyado abajo. Con `de_espaldas`, usa `sprite_espalda` o el frente reflejado. Sin imagen, dibuja la caja de color.

## Sonido
- Todo se sintetiza con Python (numpy y scipy), sin grabaciones: `python tests/herramientas/generar_musica.py [canción]` (partituras en texto) y `generar_sonidos.py [ataque…]` (gritos, efectos y ambiente). `chip.py` tiene los instrumentos. Salida: WAV de 8 bits en `assets/audio/`; los bucles llevan su marca dentro del archivo.
- Una especie nueva necesita `assets/audio/gritos/<id>.wav`. Los dibujos en pequeño (Continuar, equipo, curación) son `DinoFino`: el mismo sprite, reducido.
- Para ejecutar capturas sin que suenen: `--audio-driver Dummy`.

## Pruebas
- `tests/prueba_sonido.gd`: existen todos los sonidos que pide el código, los bucles se repiten, los gritos esperan su turno y suenan en orden en un combate.
- Pruebas de interfaz: simula teclas con `Input.parse_input_event(InputEventAction)`, NO con `Input.action_press()`, porque desde una corrutina la pulsación puede no verse. No pongas tipos de clases que usan autoloads (p. ej. `PantallaCombate`) en scripts `-s`: usa `Node`.
- En Windows, `timeout` de Git Bash no mata el Godot hijo. Las pruebas largas deben limitarse a sí mismas (MAX_SEGUNDOS).
- **Animación de cada ataque:** `scripts/combate/animacion_ataque.gd` (`AnimacionAtaque`), con un método por ataque (`_<id>`) armado con piezas de `assets/sprites/ui/ataques/` (`python tests/herramientas/pintar_ataques.py`). Suena `efectos/ataque_<id>.wav` (`ATAQUES` en `generar_sonidos.py`). **Un ataque nuevo necesita su método y su sonido** (lo comprueba `prueba_sonido.gd`). Para verlos en tiras: `godot_console --audio-driver Dummy --path . -s res://tests/herramientas/captura_ataques.gd -- <carpeta> [ataque…]`.
- Capturas de combate: `godot_console --path . -s res://tests/herramientas/captura_combate.gd -- <carpeta>`.
- Todas: `bash tests/ejecutar_pruebas.sh [filtro]` (importa y ejecuta `tests/prueba_*.gd`; falla si hay errores o advertencias).
- En los scripts `-s`, los autoloads NO existen como identificadores globales al compilar: usa `autoload("Nombre")` de `PruebaBase`.
- `tests/prueba_base.gd` (`PruebaBase`): base con `comprobar()`. Sale con código 1 si algo falla.
- `tests/prueba_catalogo.gd`: comprueba los 40 movimientos y las 15 especies contra el GDD.
- `tests/prueba_generador_stats.gd`: 1000 generaciones por especie (suma, mínimo y perfil).
- `tests/prueba_guardado.gd`: guardar, instancia nueva, cargar y comparar; equipo de 5 (límite, orden e intercambio); monedas ≥ 0; guardado dañado.
- `tests/prueba_tabla_tipos.gd`: tabla 9.1, estadísticas por tipo (9.2) y etapas.
- `tests/prueba_combate.gd`: fórmula, golpe único, quemadura, retroceso, recarga, no consecutivo, robo de vida, multigolpe, Forcejeo, golpe propio de Cuello hoja, objetos sobre cualquier dino del equipo, cambio voluntario y obligado, textos entre dinos, etapas, cambio de rival, curación y 100 combates simulados con equipos de 1 a 3 dinos.
- `tests/prueba_mapa.gd`: Nivel 0 con teclas simuladas: giro, choques, 220 pulsaciones al azar sin quedar entre casillas ni pisar obstáculos, esqueleto, salida norte (cerrada; luego ida y vuelta al Nivel 1), menú de pausa y posición guardada.
- `tests/prueba_nivel_1.gd`: Nivel 1 con teclas simuladas: distribución (tiendas de pieles junto a Arthur y Josefina, no junto a Steller), tienda (cantidad, NO, cancelar, sin monedas), curar, perder contra Steller (−15, curado, junto a Josefina), ganar (+100, Superpoción, Steller se aparta), salida al Nivel 2, guardar y cargar.
- Ayudantes de las pruebas de interfaz: espera 2 cuadros tras activarse un menú antes de pulsar (ignoran su cuadro de activación) y, en una pregunta, pulsa `aceptar` solo cuando la página está completa; si no, la pulsación puede elegir la primera opción.
- Capturas del mapa: `godot_console --path . -s res://tests/herramientas/captura_mapa.gd -- <carpeta>`. Del evento del Nivel 0: `captura_nivel_0.gd -- <carpeta>`. Del Nivel 1 (Arthur, tienda, Josefina, Steller): `captura_nivel_1.gd -- <carpeta>`.
- `tests/base_prueba_nivel.gd` (`PruebaNivel`): teclas, diálogos y combates para las pruebas de los niveles con Josefina. La usan `prueba_nivel_1.gd`, `prueba_nivel_2.gd` y `prueba_nivel_3.gd` (cada nivel de la entrada a la salida). Capturas: `captura_nivel_2.gd`, `captura_nivel_3.gd` y `captura_nivel_5.gd -- <carpeta>` (cueva y cima).
- `tests/prueba_nivel_0.gd`: el Nivel 0 de inicio a fin con los 3 iniciales (cartas, NO en la confirmación, tutorial hasta ganar, monedas, banderas, salida abierta). Variables de entorno: `SOLO_INICIAL=t_rey` y `DEPURAR_PRUEBA=1`.
- `tests/prueba_pantalla_combate.gd`: combates completos en la interfaz con teclas al azar (tutorial, líder y 3 contra 3); cambio por teclado (avisos, cancelar, poción a un dino del banco), cambio obligado y entrenador que habla entre dinos; premios, castigos y objetos.
- `tests/prueba_menu_equipo.gd`: menú de pausa → DINOS (DATOS, MOVER) y MOCHILA (elegir el dino).
- `tests/prueba_inicio.gd`: título → cinemática (avanzar y saltar) → personaje y nombre → Nivel 0, con teclas simuladas. Capturas: `captura_inicio.gd -- <carpeta>`.
- Capturas de la hoja de datos, la tabla de tipos y la Hierba Med.: `captura_datos.gd -- <carpeta>`.
- Capturas del equipo (3 contra 3 con Steller): `captura_equipo.gd -- <carpeta>`.

## Escenas principales
- `scenes/ui/titulo.tscn`: escena principal (F5). Nueva partida → cinemática → elegir personaje → Nivel 0; Continuar (lista con la última partida, `EstadoJuego.partida_guardada()`, con los dinos en `DinoFino`: el sprite completo en pequeño, a la resolución de la ventana; y después `ultima_visita()` sobre el nivel), Probar combate (→ `tests/escenas/prueba_pantalla_combate.tscn`) y Salir. Guía de teclas que se iluminan.
- `scenes/cinematicas/intro.tscn` (`scripts/cinematicas/intro.gd`): 6 escenas animadas con subtítulos en la franja negra. El guion está en `EscenaIntro` (qué pasa y cuándo), las piezas en `EscenaViva` (capas, gente, efectos; también la usan los finales) y los dinos son `DinoVivo` (un solo sprite que respira, camina y se agacha con un shader). Paisajes: `python tests/herramientas/pintar_cinematica.py`.
- `scenes/cinematicas/final.tscn` (`scripts/cinematicas/final.gd`, `CinematicaFinal`): los 5 finales (`tipo`: BUENO, MALO, POSTGAME, RENACER, RUINA) según las banderas; `aceptar` acorta las esperas. Al terminar guarda en `escena_actual` por dónde sigue "Continuar" y vuelve al título. Fondos: `python tests/herramientas/pintar_finales.py`. Capturas: `captura_finales.gd -- <carpeta> [dinos…]`.
- Los finales con paisaje son `PanoramaFinal` (un sitio para cada dino, sin taparse). El final malo empieza con `CaidaMundo` (3 escenas con los paisajes de la cinemática inicial). Paisajes: `pintar_finales.py`.
- `scripts/cinematicas/cinematica.gd` (`Cinematica`): base de los finales y del inicio del postgame (fondo, objetos, personajes, letreros y tiempo).
- `scenes/cinematicas/postgame.tscn`: inicio del postgame. Final bueno: nota de Arctodus → Nivel 3. Final malo: la contraparte toma el equipo → Nivel 4. Postgame ganado: frase y `final.tscn`.
- `scenes/niveles/nivel_5_postgame.tscn` (`scripts/niveles/nivel_5_postgame.gd`, extiende `nivel_5_cima.gd`): la cima en el postgame, con las dos rutas. En `generar_niveles.gd` es una `copia` de Nivel5Cima. Los Niveles 3 y 4 cambian solos según `final_bueno` / `final_malo`.
- Después del final malo se juega con la contraparte: usa `EstadoJuego.personaje_visible()` y `nombre_visible()` para lo que se ve; `personaje` y `nombre_jugador` siguen siendo los del jugador.
- Capturas del postgame: `captura_postgame.gd -- <carpeta> <buena|mala> [gana|pierde]`.
- `scenes/ui/elegir_personaje.tscn` (`scripts/ui/elegir_personaje.gd`): Hombre/Mujer y nombre con `TecladoNombre` (`scripts/ui/teclado_nombre.gd`, `await escribir(inicial, textura) -> String`, "" = volver). Llama a `EstadoJuego.nueva_partida()`.
- Los niveles los genera `tests/herramientas/generar_niveles.gd` (TileSet y las dos escenas) a partir de mapas en texto de **15×10 casillas** (una pantalla fija). Volver a ejecutarlo sobrescribe las escenas.
- `scenes/niveles/nivel_0_prado.tscn` (script `scripts/niveles/nivel_0_prado.gd`, extiende `Nivel`): inicio en (7,8), esqueleto en (8,5)-(9,5) y salida norte en (7,0), cerrada hasta ganar el tutorial; lleva al Nivel 1 (punto `Sur`). Evento: bolsa → `ElegirInicial` → combate tutorial (IA suave, sin huir, sin perder monedas, se repite al perder) → subtítulo. `resultados_tutorial` guarda los resultados para las pruebas.
- `scenes/niveles/nivel_1_guanaco.tscn` (script `scripts/niveles/nivel_1_guanaco.gd`): entrada sur (7,8), salida sur (7,9) al Nivel 0 (punto `Norte`), Arthur (4,4) y Josefina (10,4) junto a sus tiendas de pieles, Steller (7,1) tapando la salida norte (7,0), que lleva al Nivel 2, cartel (8,1) y fogata. Al ganar, Steller camina a (6,1), un hueco cerrado por el cráneo y el arbusto, y se guarda `steller_vencido`. Al perder: negro, −15 monedas (lo hace la pantalla de combate), equipo curado y el jugador en el punto `JuntoJosefina` (10,5). `resultados_steller` guarda los resultados para las pruebas.
- `scripts/niveles/nivel_tribu.gd` (`NivelTribu`, extiende `Nivel`): base de los niveles con Josefina. Curar, `await _combatir(rivales, opciones)`, `_reaparecer_junto_a_josefina()` al perder y `_regalar_dino(excluidas, bandera)` para los regalos de la contraparte. La usan los Niveles 1, 2 y 3.
- `scenes/niveles/nivel_2_tesos.tscn` (script `scripts/niveles/nivel_2_tesos.gd`): entrada sur (7,8), salida sur al Nivel 1 (punto `Norte`), salida norte de 5 casillas (5..9,0) al Nivel 3. Contraparte al entrar (`en_escena`), Rosendo (7,2), `Subordinado1..5` en (5..9,1). `resultados_subordinado` y `resultados_rosendo` son para las pruebas.
- `scenes/niveles/nivel_3_ladera.tscn` (script `scripts/niveles/nivel_3_ladera.gd`): contraparte (7,5), Lucía (6,3), Alfi (7,3), Kelvin (7,2), Dracobeast (8..9,2) y el nodo `Fuego` (llamas `Llama` y un muro en (5..9,1)), que desaparecen al vencer a Kelvin. Salida norte (7,0) al Nivel 4. `rng` decide la piedra (las pruebas fijan su semilla).
- `scenes/niveles/nivel_4_cueva.tscn` (`scripts/niveles/nivel_4_cueva.gd`): sin combates. Albeiro (7,1) habla y se aparta; la salida norte pregunta antes de ir a la cima.
- `scenes/niveles/nivel_5_cima.tscn` (`scripts/niveles/nivel_5_cima.gd`): escena automática con Sekita (`_escena_final`): elegir bestia y combate final. `_terminar()` guarda el desenlace (bandera y `escena_actual` = el final) y va a la cinemática. `resultados_sekita` es para las pruebas.
- Los niveles con lava (letra `L`) tienen el fondo con huecos transparentes y detrás el nodo `Lava` (animado con `Llama`, 8 cuadros de `efectos/lava_<escena>.png`). Los Niveles 4 y 5 usan los píxeles de las imágenes retocadas del autor (`RETOQUES` en `importar_arte_mapas.py`).
- `Nivel._combatir()` y `Nivel._caminar()` están en la base: los puede usar cualquier nivel.
- OJO: no borres un NPC a mitad de su propia conversación (`accion`): la corrutina se corta y el jugador queda bloqueado. Escóndelo y bórralo al final.

## Mapa (scripts/niveles/ y scripts/entidades/)
- `nivel.gd` (`Nivel`): estructura `Suelo` y `Obstaculos` (TileMapLayer), `Entidades` (y_sort, con `Jugador`), `Puntos` (Marker2D con meta `direccion`) y `Salidas`. Coloca al jugador, ajusta la cámara y atiende interacciones, salidas y el menú de pausa. Guarda la casilla en `EstadoJuego` tras cada paso.
- `jugador.gd` (`Jugador`, CharacterBody2D capa 2, `scenes/entidades/jugador.tscn`): casillas de 16 px, Tween de 0.2 s, `colocar(casilla, dir)`, `casilla_libre()`, `await paso_forzado(dir)` (para escenas) y `bloqueado`. Señales: `paso_terminado`, `interaccion_pedida`, `salida_pisada` y `menu_pedido`. Sprite según `EstadoJuego.personaje`.
- `interactuable.gd` (`Interactuable`, StaticBody2D capa 4): `textos` o `accion` (corrutina que recibe al jugador).
- `npc.gd` (`Npc`, extiende `Interactuable` en la capa 3, `scenes/entidades/npc.tscn`): `textura` (hoja de 3×4 cuadros como la del jugador), `direccion`, `colocar()`, `mirar()` y `await caminar(dir)`. Al hablarle se gira hacia el jugador. Para que hable, usa `await npc.decir(...)` y `await npc.preguntar(...)`, NO `Dialogo`: muestran su `nombre` y, la primera vez, dicen su `presentacion` (bandera `presentado_<nombre>`).
- El jugador ignora `aceptar` y `menu` en el primer cuadro de física tras un texto, un menú o una transición: si la pantalla va más rápido que la física (144 Hz), la tecla que cerró el texto volvía a hablar con el NPC.
- `salida.gd` (`Salida`, Area2D capa 5): `destino`, `punto_destino`, `activa` y `mensaje_bloqueada`. Si no está activa, muestra el mensaje y el jugador retrocede.
- **Cómo se ve un nivel:** nodo `Fondo` con `assets/sprites/mapas/<escena>.png` (240×160). Las capas `Suelo` y `Obstaculos` están ocultas y solo ponen las colisiones (TileSet `assets/sprites/tiles/prado.tres`, colores planos). Para cambiar un mapa o crear un nivel: editar `NIVELES` en `generar_niveles.gd` → `python tests/herramientas/pintar_mapas.py` → `godot --headless --path . --import` → ejecutar `generar_niveles.gd`.
- **Arte del autor** (`C:\Users\ASUS\Pictures\Imagenes Dino-dots`, fuera del repositorio; allí también hay imágenes de Pokémon: NO usarlas). Son pixel art ampliado: `tests/herramientas/referencias.py` encuentra la cuadrícula y devuelve los píxeles originales. Siempre se usan esos píxeles, nunca una copia redibujada. Los tres importadores reciben la carpeta como argumento:
  - `importar_arte_gemini.py`: dinos de combate (52 a 92 px) y retratos de cuerpo entero (`assets/sprites/personajes/retratos/`, también los de los NPC de los Niveles 2 a 5).
  - `importar_personajes.py`: hojas del mapa (3 cuadros × 4 direcciones, celdas de 24×32; Arthur 32×32).
  - `importar_arte_mapas.py`: fondos de los Niveles 0 y 1, objetos del mapa, efectos (`mapas/efectos/`: llama, piedra y Dracobeast pequeño) y fondo del título.
- `generar_sprites_mapa.py` solo crea el atlas de colisiones y `pintar_mapas.py` compone los niveles sin imagen de referencia con los píxeles de las otras (`AMBIENTES`: árido en el Nivel 2, volcánico en el 3, cueva en el 4 y cima en el 5). Cada ambiente separa bien suelo, camino, muros y objetos: el autor pidió colores fáciles de distinguir.

## Interfaz
- Fuente pixel original `assets/fuentes/dino_pixel.fnt` (11 px de alto, línea de 13 px). Se regenera con `python tests/herramientas/generar_fuente_pixel.py`.
- Tema global `assets/tema_dino.tres` (`gui/theme/custom`): fuente DinoPixel de 11 px y texto color `#2B1D12`. Los `Panel` usan el marco de piedra; variaciones (`theme_type_variation`): `Marco` (madera con esquinas, sobresale 3 px), `Tecla` y `Fila` (borde fino). Marcos, logo y fondo de combate: `python tests/herramientas/generar_ui.py`.

## Decisiones
Ver GDD sección 15 (subsección "Decisiones tomadas durante la implementación").
