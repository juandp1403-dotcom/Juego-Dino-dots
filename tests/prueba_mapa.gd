extends PruebaBase
## Hito 6: el jugador camina por casillas y choca sin quedar entre dos casillas.
## También: girar con una pulsación corta, revisar el objeto de enfrente, salida norte
## (cerrada hasta ganar el tutorial; después lleva al Nivel 1 y su salida sur trae de
## vuelta), menú de pausa y aparecer en la posición guardada.
## El evento de la bolsa y el tutorial se prueban en prueba_nivel_0.gd.
## Las teclas se simulan con Input.parse_input_event (como un jugador real).

const ESCENA: String = "res://scenes/niveles/nivel_0_prado.tscn"
const INICIO: Vector2i = Vector2i(7, 8)
const CASILLA_JUNTO_ESQUELETO: Vector2i = Vector2i(7, 5)
const SALIDA: Vector2i = Vector2i(7, 0)
const ESCENA_NIVEL_1: String = "res://scenes/niveles/nivel_1_guanaco.tscn"
const SUR_NIVEL_1: Vector2i = Vector2i(7, 8)
const PASOS_ALEATORIOS: int = 220
const MAX_SEGUNDOS: float = 150.0
const ESCALA_TIEMPO: float = 4.0

var nivel: Node2D
var jugador: Node2D
var dialogo: Node
var obstaculos: TileMapLayer
var suelo: TileMapLayer
var _pasos_contados: int = 0


func ejecutar() -> void:
	create_timer(MAX_SEGUNDOS, true, false, true).timeout.connect(func() -> void:
		printerr("  FALLO: la prueba superó %d s (¿se quedó atascada?)" % MAX_SEGUNDOS)
		quit(1))
	Engine.time_scale = ESCALA_TIEMPO
	dialogo = autoload("Dialogo")
	var estado: Node = autoload("EstadoJuego")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 6
	estado.nueva_partida("hombre", "", rng)
	await _cargar_nivel()
	comprobar(jugador.casilla == INICIO, "aparece en el punto Inicio %s (está en %s)" % [INICIO, jugador.casilla])
	comprobar(jugador.direccion == Vector2i.UP, "aparece mirando al norte")
	comprobar(_alineado(), "aparece alineado a la cuadrícula")

	await _prueba_giro()
	await _prueba_choque_abajo()
	await _prueba_caminar_hasta_el_arbol()
	await _prueba_caminata_aleatoria(rng)
	await _prueba_salida_cerrada()
	# Con el tutorial hecho: la bolsa ya está vacía y la salida norte está abierta.
	estado.poner_bandera(estado.BANDERA_BOLSA_ABIERTA)
	estado.poner_bandera(estado.BANDERA_TUTORIAL_HECHO)
	await _cargar_nivel()
	await _prueba_esqueleto()
	await _prueba_menu_pausa()
	await _prueba_posicion_guardada(estado)
	await _prueba_salida_norte()
	Engine.time_scale = 1.0
	_soltar_todo()


func _cargar_nivel() -> void:
	if current_scene != null and is_instance_valid(current_scene):
		current_scene.queue_free()
		await process_frame
	nivel = (load(ESCENA) as PackedScene).instantiate()
	root.add_child(nivel)
	current_scene = nivel
	await _fisica(3)
	jugador = nivel.get_node("Entidades/Jugador")
	obstaculos = nivel.get_node("Obstaculos")
	suelo = nivel.get_node("Suelo")
	jugador.paso_terminado.connect(func(_c: Vector2i) -> void: _pasos_contados += 1)


func _prueba_giro() -> void:
	# Pulsación corta a la izquierda: gira pero no camina.
	_tecla(&"mover_izquierda", true)
	for i: int in 30:
		await physics_frame
		if jugador.direccion == Vector2i.LEFT:
			break
	_tecla(&"mover_izquierda", false)
	await _esperar_quieto()
	comprobar(jugador.direccion == Vector2i.LEFT, "una pulsación corta gira al jugador")
	comprobar(jugador.casilla == INICIO, "una pulsación corta no lo mueve de casilla")


func _prueba_choque_abajo() -> void:
	# Al sur del inicio hay bosque: mantener abajo no lo mueve.
	await _mantener(&"mover_abajo", 40)
	comprobar(jugador.casilla == INICIO, "no atraviesa el bosque del sur (está en %s)" % jugador.casilla)
	comprobar(jugador.direccion == Vector2i.DOWN, "al chocar mira hacia el obstáculo")
	comprobar(_alineado(), "tras chocar sigue alineado")


func _prueba_caminar_hasta_el_arbol() -> void:
	# Hacia el oeste hay 6 casillas de pasto y luego el bosque del borde (x = 0).
	_pasos_contados = 0
	await _mantener(&"mover_izquierda", 140)
	comprobar(jugador.casilla == Vector2i(1, INICIO.y), "camina al oeste hasta el bosque y se detiene en x=1 (está en %s)" % jugador.casilla)
	comprobar(_pasos_contados == 6, "dio 6 pasos (dio %d)" % _pasos_contados)
	comprobar(_alineado(), "tras caminar y chocar queda alineado")


func _prueba_caminata_aleatoria(rng: RandomNumberGenerator) -> void:
	var acciones: Array[StringName] = [&"mover_arriba", &"mover_abajo", &"mover_izquierda", &"mover_derecha"]
	var desalineado: int = 0
	var en_obstaculo: int = 0
	var fuera: int = 0
	var limites: Rect2i = suelo.get_used_rect()
	_pasos_contados = 0
	for i: int in PASOS_ALEATORIOS:
		var accion: StringName = acciones[rng.randi_range(0, 3)]
		var cuadros: int = rng.randi_range(1, 25)
		_tecla(accion, true)
		for j: int in cuadros:
			await physics_frame
			if not jugador.moviendo and not _alineado():
				desalineado += 1
		_tecla(accion, false)
		if rng.randf() < 0.3:
			await _esperar_quieto()
		if _bloquea(jugador.casilla):
			en_obstaculo += 1
		if not limites.has_point(jugador.casilla):
			fuera += 1
		if dialogo.activo:  # pisó la salida norte: cierra el aviso
			await _cerrar_dialogo()
	await _esperar_quieto()
	comprobar(desalineado == 0, "caminata aleatoria: nunca queda entre dos casillas al estar quieto (%d veces)" % desalineado)
	comprobar(en_obstaculo == 0, "caminata aleatoria: nunca pisa una casilla con obstáculo (%d veces)" % en_obstaculo)
	comprobar(fuera == 0, "caminata aleatoria: nunca sale del mapa (%d veces)" % fuera)
	comprobar(_pasos_contados > 30, "caminata aleatoria: dio bastantes pasos (%d)" % _pasos_contados)
	print("  caminata aleatoria: %d pasos, termina en %s" % [_pasos_contados, jugador.casilla])


func _prueba_esqueleto() -> void:
	jugador.colocar(CASILLA_JUNTO_ESQUELETO, Vector2i.RIGHT)
	await _fisica(2)
	await _mantener(&"mover_derecha", 30)
	comprobar(jugador.casilla == CASILLA_JUNTO_ESQUELETO, "el esqueleto bloquea el paso")
	await _tocar(&"aceptar")
	await _fisica(4)
	comprobar(dialogo.activo, "aceptar frente al esqueleto abre la caja de texto")
	await _mantener(&"mover_izquierda", 20)
	comprobar(jugador.casilla == CASILLA_JUNTO_ESQUELETO, "con la caja de texto abierta no se mueve")
	await _cerrar_dialogo()
	comprobar(not dialogo.activo, "aceptar cierra la caja de texto")
	# De espaldas al esqueleto no pasa nada.
	jugador.colocar(CASILLA_JUNTO_ESQUELETO, Vector2i.LEFT)
	await _tocar(&"aceptar")
	await _fisica(6)
	comprobar(not dialogo.activo, "aceptar sin nada enfrente no abre texto")
	# Desde abajo (casilla 8,6 mirando arriba) también se revisa.
	jugador.colocar(Vector2i(8, 6), Vector2i.UP)
	await _tocar(&"aceptar")
	await _fisica(4)
	comprobar(dialogo.activo, "el esqueleto también se revisa desde abajo")
	await _cerrar_dialogo()


func _prueba_salida_cerrada() -> void:
	jugador.colocar(SALIDA + Vector2i(0, 2), Vector2i.UP)
	await _fisica(2)
	_tecla(&"mover_arriba", true)
	for i: int in 120:
		await physics_frame
		if dialogo.activo:
			break
	_tecla(&"mover_arriba", false)
	comprobar(dialogo.activo, "antes del tutorial, la salida norte avisa con un texto")
	await _cerrar_dialogo()
	await _esperar_quieto()
	comprobar(jugador.casilla == SALIDA + Vector2i.DOWN, "antes del tutorial, la salida norte lo hace retroceder (está en %s)" % jugador.casilla)
	comprobar(_alineado(), "tras retroceder queda alineado")


## Ida y vuelta: la salida norte lleva al Nivel 1 y su salida sur trae al marcador Norte.
func _prueba_salida_norte() -> void:
	jugador.colocar(SALIDA + Vector2i(0, 2), Vector2i.UP)
	await _fisica(2)
	await _cruzar_salida(&"mover_arriba")
	comprobar(current_scene.scene_file_path == ESCENA_NIVEL_1, "la salida norte lleva al Nivel 1 (%s)" % current_scene.scene_file_path)
	jugador = current_scene.get_node("Entidades/Jugador")
	comprobar(jugador.casilla == SUR_NIVEL_1 and jugador.direccion == Vector2i.UP,
			"en el Nivel 1 aparece en la entrada sur mirando al norte (%s)" % jugador.casilla)
	comprobar(_alineado(), "al llegar al Nivel 1 queda alineado")
	await _cruzar_salida(&"mover_abajo")
	comprobar(current_scene.scene_file_path == ESCENA, "la salida sur del Nivel 1 vuelve al Nivel 0")
	jugador = current_scene.get_node("Entidades/Jugador")
	comprobar(jugador.casilla == SALIDA + Vector2i.DOWN and jugador.direccion == Vector2i.DOWN,
			"vuelve al marcador Norte mirando hacia abajo (%s)" % jugador.casilla)


## Camina hacia `accion` hasta que empieza el cambio de escena y espera a que termine.
func _cruzar_salida(accion: StringName) -> void:
	var transicion: Node = autoload("Transicion")
	_tecla(accion, true)
	for i: int in 300:
		await physics_frame
		if transicion.ocupada:
			break
	_tecla(accion, false)
	for i: int in 600:
		if not transicion.ocupada:
			break
		await process_frame
	await _fisica(2)


func _prueba_menu_pausa() -> void:
	jugador.colocar(INICIO, Vector2i.UP)
	await _fisica(2)
	await _tocar(&"menu")
	await _fisica(6)
	comprobar(nivel.menu_abierto, "`menu` abre el menú de pausa")
	await _mantener(&"mover_arriba", 20)
	comprobar(jugador.casilla == INICIO, "con el menú abierto el jugador no camina")
	await _tocar(&"cancelar")
	await _fisica(6)
	comprobar(not nivel.menu_abierto, "`cancelar` cierra el menú de pausa")
	await _tocar(&"menu")
	await _fisica(12)
	comprobar(nivel.menu_abierto, "`menu` vuelve a abrir el menú de pausa")
	await _tocar(&"menu")
	await _fisica(6)
	comprobar(not nivel.menu_abierto, "`menu` también cierra el menú de pausa")
	# DINOS sin dinos: avisa con un texto.
	await _tocar(&"menu")
	await _fisica(6)
	await _tocar(&"aceptar")
	await _fisica(6)
	comprobar(dialogo.activo, "DINOS sin dinos muestra un aviso")
	await _cerrar_dialogo()
	await _tocar(&"cancelar")
	await _fisica(6)
	comprobar(not nivel.menu_abierto, "el menú se cierra tras ver DINOS")
	await _mantener(&"mover_arriba", 8)
	await _esperar_quieto()
	comprobar(jugador.casilla != INICIO, "tras cerrar el menú vuelve a caminar")


func _prueba_posicion_guardada(estado: Node) -> void:
	await _esperar_quieto()
	var casilla: Vector2i = jugador.casilla
	comprobar(estado.posicion_jugador == casilla, "EstadoJuego guarda la casilla tras cada paso")
	comprobar(estado.escena_actual == ESCENA, "EstadoJuego guarda la escena actual")
	await _cargar_nivel()
	comprobar(jugador.casilla == casilla, "al recargar el nivel aparece en la posición guardada")
	estado.punto_entrada = &"Norte"
	await _cargar_nivel()
	comprobar(jugador.casilla == SALIDA + Vector2i.DOWN, "al entrar por el norte aparece en el marcador Norte")
	comprobar(jugador.direccion == Vector2i.DOWN, "al entrar por el norte mira hacia abajo")


# ------------------------------------------------------------------ utilidades

func _alineado() -> bool:
	var esperada: Vector2 = Vector2(jugador.casilla * 16) + Vector2(8, 8)
	return jugador.position.is_equal_approx(esperada)


func _bloquea(c: Vector2i) -> bool:
	for capa: TileMapLayer in [suelo, obstaculos]:
		var datos: TileData = capa.get_cell_tile_data(c)
		if datos != null and datos.get_collision_polygons_count(0) > 0:
			return true
	return false


func _tecla(accion: StringName, pulsada: bool) -> void:
	var evento: InputEventAction = InputEventAction.new()
	evento.action = accion
	evento.pressed = pulsada
	Input.parse_input_event(evento)


func _tocar(accion: StringName) -> void:
	_tecla(accion, true)
	await process_frame
	await physics_frame
	_tecla(accion, false)
	await process_frame


func _mantener(accion: StringName, cuadros_fisica: int) -> void:
	_tecla(accion, true)
	await _fisica(cuadros_fisica)
	_tecla(accion, false)
	await _esperar_quieto()


func _soltar_todo() -> void:
	for accion: StringName in [&"mover_arriba", &"mover_abajo", &"mover_izquierda", &"mover_derecha", &"aceptar", &"cancelar", &"menu"]:
		_tecla(accion, false)


func _fisica(cuadros: int) -> void:
	for i: int in cuadros:
		await physics_frame


func _esperar_quieto() -> void:
	for i: int in 200:
		await physics_frame
		if not jugador.moviendo:
			break
	await _fisica(2)


func _cerrar_dialogo() -> void:
	for i: int in 60:
		if not dialogo.activo:
			break
		await _tocar(&"aceptar")
		await _fisica(3)
	await _fisica(3)
