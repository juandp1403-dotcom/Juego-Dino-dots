extends PruebaBase
## Hito 7: el Nivel 0 se juega de inicio a fin con los 3 iniciales.
## Con teclas simuladas: revisar el esqueleto, abrir la bolsa, elegir la carta (una vez
## se responde NO a la confirmación), combate tutorial (si se pierde, se repite), subtítulo
## final y salida norte abierta, que lleva al Nivel 1.

const ESCENA: String = "res://scenes/niveles/nivel_0_prado.tscn"
const ESCENA_NIVEL_1: String = "res://scenes/niveles/nivel_1_guanaco.tscn"
const SUR_NIVEL_1: Vector2i = Vector2i(7, 8)
const INICIALES: Array[StringName] = [&"trice", &"t_rey", &"mozza"]
const RIVALES: Dictionary = {&"t_rey": &"trice", &"mozza": &"t_rey", &"trice": &"mozza"}
const JUNTO_ESQUELETO: Vector2i = Vector2i(7, 5)
const SALIDA: Vector2i = Vector2i(7, 0)
const MAX_SEGUNDOS: float = 240.0
const MAX_CUADROS_EVENTO: int = 40000
const ESCALA_TIEMPO: float = 10.0

var nivel: Node2D
var jugador: Node2D
var dialogo: Node
var estado: Node
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func ejecutar() -> void:
	create_timer(MAX_SEGUNDOS, true, false, true).timeout.connect(func() -> void:
		printerr("  FALLO: la prueba superó %d s (¿se quedó atascada?)" % MAX_SEGUNDOS)
		quit(1))
	dialogo = autoload("Dialogo")
	estado = autoload("EstadoJuego")
	Engine.time_scale = ESCALA_TIEMPO
	var solo: String = OS.get_environment("SOLO_INICIAL")
	for i: int in INICIALES.size():
		if solo == "" or solo == String(INICIALES[i]):
			await _partida_completa(i, i == 1)
	Engine.time_scale = 1.0


func _partida_completa(indice: int, decir_no_primero: bool) -> void:
	var id: StringName = INICIALES[indice]
	print("  · inicial: %s" % id)
	rng.seed = 70 + indice
	var semilla: RandomNumberGenerator = RandomNumberGenerator.new()
	semilla.seed = 700 + indice
	estado.nueva_partida("hombre", "", semilla)
	await _cargar_nivel()
	comprobar(not nivel.salida_norte.activa, "%s: la salida norte empieza cerrada" % id)
	comprobar(estado.equipo.is_empty(), "%s: el jugador empieza sin dinos" % id)

	jugador.colocar(JUNTO_ESQUELETO, Vector2i.RIGHT)
	await _fisica(2)
	await _tocar(&"aceptar")
	var vio_cartas: bool = false
	var dijo_no: bool = false
	var cuadros: int = 0
	var depurar: bool = OS.get_environment("DEPURAR_PRUEBA") != ""
	while cuadros < MAX_CUADROS_EVENTO:
		cuadros += 1
		if depurar and cuadros % 200 == 0:
			var c: Node = nivel.get_node_or_null("ElegirInicial")
			print("    [%d] dialogo=%s pregunta=%s cartas=%s activo=%s idx=%s bloqueado=%s hijos=%s" % [cuadros, dialogo.activo,
				dialogo._panel_opciones.visible, c != null, c._activo if c else "-", c.indice if c else "-",
				jugador.bloqueado, nivel.get_children().map(func(n: Node) -> String: return n.name)])
			var pc: Node = nivel.get_node_or_null("PantallaCombate")
			if pc != null:
				print("      texto=%s acciones=%s(%d,activo=%s) movs=%s(activo=%s) mochila=%s(activo=%s) estado_motor=%s" % [
					pc.caja_texto._etiqueta.text.replace("
", " / "), pc.panel_acciones.visible, pc.menu_acciones.indice,
					pc.menu_acciones.activo, pc.panel_movimientos.visible, pc.menu_movimientos.activo,
					pc.panel_mochila.visible, pc.menu_mochila.activo, pc.motor.estado if pc.motor else "-"])
		if estado.bandera(estado.BANDERA_TUTORIAL_HECHO) and not dialogo.activo and not jugador.bloqueado:
			break
		var cartas: Node = nivel.get_node_or_null("ElegirInicial")
		if cartas != null and cartas._activo:
			vio_cartas = true
			if cartas.indice < indice:
				await _tocar(&"mover_derecha")
			elif cartas.indice > indice:
				await _tocar(&"mover_izquierda")
			else:
				await _tocar(&"aceptar")
			continue
		if dialogo._panel_opciones.visible:
			# Pregunta "¿Eliges a X?": la primera vez puede responder NO.
			if decir_no_primero and not dijo_no:
				dijo_no = true
				await _tocar(&"mover_abajo")
			else:
				await _tocar(&"mover_arriba")
			await _tocar(&"aceptar")
			continue
		var pc: Node = nivel.get_node_or_null("PantallaCombate")
		if pc != null and pc.menu_movimientos.activo:
			# Elige un ataque al azar (no siempre el primero).
			var objetivo: int = rng.randi_range(0, 3)
			while pc.menu_movimientos.activo and pc.menu_movimientos.indice != objetivo:
				await _tocar(&"mover_abajo" if pc.menu_movimientos.indice < objetivo else &"mover_arriba")
			await _tocar(&"aceptar")
			continue
		if pc != null and pc.menu_acciones.activo and pc.menu_acciones.indice != 0 and rng.randf() < 0.8:
			await _tocar(&"mover_arriba" if pc.menu_acciones.indice >= 2 else &"mover_izquierda")
			continue
		await _tecla_al_azar()
	print("  resultados del tutorial: %s · %d cuadros" % [nivel.resultados_tutorial, cuadros])

	comprobar(cuadros < MAX_CUADROS_EVENTO, "%s: el evento termina" % id)
	comprobar(vio_cartas, "%s: se muestran las cartas para elegir" % id)
	if decir_no_primero:
		comprobar(dijo_no, "%s: se puede responder NO y volver a las cartas" % id)
	comprobar(estado.equipo.size() == 1, "%s: el jugador tiene 1 dino" % id)
	if estado.equipo.size() == 1:
		comprobar(estado.dino_principal().especie.id == id, "%s: el dino elegido es el correcto (%s)" % [id, estado.dino_principal().especie.id])
	var resultados: Array = nivel.resultados_tutorial
	comprobar(not resultados.is_empty() and resultados[-1] == 0, "%s: el tutorial termina en victoria" % id)
	comprobar(not resultados.slice(0, -1).has(0), "%s: el tutorial se repite solo tras perder" % id)
	comprobar(estado.monedas == 150 + 25, "%s: ganar el tutorial da 25 monedas y perderlo no quita (%d)" % [id, estado.monedas])
	comprobar(estado.bandera(estado.BANDERA_BOLSA_ABIERTA), "%s: bandera bolsa_abierta" % id)
	comprobar(estado.bandera(estado.BANDERA_TUTORIAL_HECHO), "%s: bandera tutorial_hecho" % id)
	comprobar(nivel.salida_norte.activa, "%s: tras el tutorial se abre la salida norte" % id)
	comprobar(nivel.get_node_or_null("ElegirInicial") == null, "%s: la pantalla de cartas se cierra" % id)

	# Revisar otra vez el esqueleto: la bolsa está vacía (no hay otro combate).
	jugador.colocar(JUNTO_ESQUELETO, Vector2i.RIGHT)
	# El jugador ignora `aceptar` en el primer cuadro de física tras cerrar un texto.
	await _fisica(3)
	await _tocar(&"aceptar")
	await _fisica(4)
	comprobar(dialogo.activo, "%s: el esqueleto se puede volver a revisar" % id)
	await _cerrar_dialogo()
	comprobar(nivel.resultados_tutorial.size() == resultados.size(), "%s: no hay un segundo tutorial" % id)

	# La salida norte ya deja pasar: lleva al Nivel 1 (entrada sur).
	var transicion: Node = autoload("Transicion")
	jugador.colocar(SALIDA + Vector2i(0, 2), Vector2i.UP)
	await _fisica(2)
	_tecla(&"mover_arriba", true)
	for i: int in 300:
		await physics_frame
		if transicion.ocupada:
			break
	_tecla(&"mover_arriba", false)
	for i: int in 600:
		if not transicion.ocupada:
			break
		await process_frame
	var actual: Node = current_scene
	comprobar(actual != null and actual.scene_file_path == ESCENA_NIVEL_1, "%s: la salida norte lleva al Nivel 1" % id)
	if actual != null and actual.has_node("Entidades/Jugador"):
		var nuevo: Node2D = actual.get_node("Entidades/Jugador")
		comprobar(nuevo.casilla == SUR_NIVEL_1 and nuevo.direccion == Vector2i.UP,
				"%s: aparece en la entrada sur del Nivel 1 mirando al norte (%s)" % [id, nuevo.casilla])


func _cargar_nivel() -> void:
	# Tras usar una salida, la escena actual ya no es `nivel`.
	if current_scene != null and is_instance_valid(current_scene):
		current_scene.queue_free()
		await process_frame
	nivel = (load(ESCENA) as PackedScene).instantiate()
	root.add_child(nivel)
	current_scene = nivel
	await _fisica(3)
	jugador = nivel.get_node("Entidades/Jugador")


## Como un jugador con prisa: casi siempre `aceptar`, a veces se mueve por los menús.
func _tecla_al_azar() -> void:
	var r: float = rng.randf()
	var accion: StringName = &"aceptar"
	if r > 0.9:
		accion = [&"mover_arriba", &"mover_abajo", &"mover_izquierda", &"mover_derecha"][rng.randi_range(0, 3)]
	elif r > 0.85:
		accion = &"cancelar"
	await _tocar(accion)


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


func _fisica(cuadros: int) -> void:
	for i: int in cuadros:
		await physics_frame


func _cerrar_dialogo() -> void:
	for i: int in 60:
		if not dialogo.activo:
			break
		await _tocar(&"aceptar")
		await _fisica(3)
	await _fisica(3)
