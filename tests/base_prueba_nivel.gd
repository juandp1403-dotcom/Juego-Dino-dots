class_name PruebaNivel
extends PruebaBase
## Base de las pruebas de los niveles con Josefina: carga el nivel, simula las teclas, pasa
## los diálogos y juega los combates.

const MAX_SEGUNDOS: float = 300.0
const MAX_CUADROS_COMBATE: int = 30000
const ESCALA_TIEMPO: float = 10.0

var nivel: Node2D
var jugador: Node2D
var dialogo: Node
var estado: Node
var transicion: Node
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _preparar(ruta_guardado: String) -> void:
	create_timer(MAX_SEGUNDOS, true, false, true).timeout.connect(func() -> void:
		printerr("  FALLO: la prueba superó %d s (¿se quedó atascada?)" % MAX_SEGUNDOS)
		quit(1))
	dialogo = autoload("Dialogo")
	estado = autoload("EstadoJuego")
	transicion = autoload("Transicion")
	estado.ruta_guardado = ruta_guardado
	Engine.time_scale = ESCALA_TIEMPO


func _limpiar(ruta_guardado: String) -> void:
	Engine.time_scale = 1.0
	estado.ruta_guardado = estado.RUTA_GUARDADO_POR_DEFECTO
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta_guardado))


# ------------------------------------------------------------------ combate

## Juega el combate que empieza al hablar con alguien: LUCHAR con el ataque de más potencia,
## y `aceptar` para pasar textos. `lista` es la variable del nivel donde se guardan los
## resultados. Con `parar_al_terminar` vuelve en cuanto acaba el combate (sin pasar los
## textos que siguen). Devuelve los resultados nuevos.
func _jugar_combate(lista: StringName, parar_al_terminar: bool = false) -> Array[int]:
	# La misma lista del nivel: sigue viva aunque el nivel se cierre al terminar.
	var resultados: Array = nivel.get(lista)
	var antes: int = resultados.size()
	var cuadros: int = 0
	while cuadros < MAX_CUADROS_COMBATE:
		cuadros += 1
		if parar_al_terminar and resultados.size() > antes:
			break
		if resultados.size() > antes and not dialogo.activo and not jugador.bloqueado and not transicion.ocupada \
				and nivel.get_node_or_null("PantallaCombate") == null:
			break
		var pc: Node = nivel.get_node_or_null("PantallaCombate")
		if pc != null and pc.menu_movimientos.activo:
			var objetivo: int = _mejor_movimiento(pc.motor.jugador.dino)
			while pc.menu_movimientos.activo and pc.menu_movimientos.indice != objetivo:
				await _tocar(&"mover_abajo" if pc.menu_movimientos.indice < objetivo else &"mover_arriba")
			await _tocar(&"aceptar")
			continue
		# Al caer un dino, elige el siguiente que pueda luchar.
		if pc != null and pc.pantalla_equipo != null and pc.pantalla_equipo.lista.activo:
			var vivo: int = 0
			while pc.pantalla_equipo.dinos[vivo].esta_debilitado():
				vivo += 1
			if pc.pantalla_equipo.lista.indice != vivo:
				await _tocar(&"mover_abajo")
				continue
		if pc != null and pc.menu_acciones.activo and pc.menu_acciones.indice != 0:
			await _tocar(&"mover_arriba" if pc.menu_acciones.indice >= 2 else &"mover_izquierda")
			continue
		await _tocar(&"aceptar")
	comprobar(cuadros < MAX_CUADROS_COMBATE, "el combate termina (%s)" % lista)
	await _fisica(4)
	var nuevos: Array[int] = []
	for r: int in resultados.slice(antes):
		nuevos.append(r)
	return nuevos


func _mejor_movimiento(dino: RefCounted) -> int:
	var mejor: int = 0
	var movs: Array = dino.movimientos()
	for i: int in movs.size():
		if dino.pa_actuales[i] > 0 and movs[i].potencia > movs[mejor].potencia:
			mejor = i
	return mejor


# ------------------------------------------------------------------ utilidades

func _cargar_nivel(escena: String) -> void:
	if current_scene != null and is_instance_valid(current_scene):
		current_scene.queue_free()
		await process_frame
	nivel = (load(escena) as PackedScene).instantiate()
	root.add_child(nivel)
	current_scene = nivel
	await _fisica(3)
	jugador = nivel.get_node("Entidades/Jugador")


## Se pone debajo del NPC, mirando hacia arriba, y pulsa `aceptar`.
func _hablar_con(npc: Vector2i) -> void:
	jugador.colocar(npc + Vector2i.DOWN, Vector2i.UP)
	await _fisica(2)
	await _tocar(&"aceptar")
	await _fisica(4)


func _texto_dialogo() -> String:
	return dialogo._caja._etiqueta.text


## Pasa textos con `aceptar` hasta que aparecen las opciones de una pregunta. Solo pulsa
## cuando una página está completa y esperando: si pulsara mientras se escribe la pregunta,
## la pulsación podría elegir la primera opción en cuanto aparecen.
func _hasta_pregunta() -> void:
	for i: int in 3000:
		if dialogo._panel_opciones.visible:
			await _fisica(2)
			return
		if dialogo.activo and dialogo._caja.visible and dialogo._caja._etiqueta.visible_characters == -1:
			await _tocar(&"aceptar")
			await _fisica(2)
		else:
			await process_frame


## Pasa textos hasta la última página del diálogo actual (sin cerrarlo).
func _hasta_ultimo_texto() -> void:
	for i: int in 10:
		await _fisica(20)


func _responder(indice: int) -> void:
	for i: int in indice:
		await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _fisica(3)


func _cerrar_dialogo() -> void:
	for i: int in 80:
		if not dialogo.activo:
			break
		await _tocar(&"aceptar")
		await _fisica(3)
	await _fisica(3)


## Espera a que se cumpla la condición y luego 2 cuadros más: los menús ignoran el cuadro
## en que se activan (la pulsación que los abrió no debe elegir nada).
func _esperar(condicion: Callable, maximo: int = 600) -> void:
	for i: int in maximo:
		if condicion.call():
			break
		await process_frame
	await process_frame
	await process_frame


func _esperar_nodo(nombre: String) -> Node:
	for i: int in 300:
		var nodo: Node = nivel.get_node_or_null(nombre)
		if nodo != null:
			return nodo
		await process_frame
	return null


func _mantener(accion: StringName, cuadros: int) -> void:
	_tecla(accion, true)
	Input.flush_buffered_events()   # si el PC va lento, soltar la tecla podría llegar a la vez que pulsarla
	await _fisica(cuadros)
	_tecla(accion, false)
	await _fisica(2)


func _tecla(accion: StringName, pulsada: bool) -> void:
	var evento: InputEventAction = InputEventAction.new()
	evento.action = accion
	evento.pressed = pulsada
	Input.parse_input_event(evento)


## Pulsa y suelta. Espera un cuadro más al final para que los `_process` de la interfaz
## hayan leído la tecla antes de comprobar nada.
func _tocar(accion: StringName) -> void:
	_tecla(accion, true)
	await process_frame
	await physics_frame
	_tecla(accion, false)
	await process_frame
	await process_frame


func _fisica(cuadros: int) -> void:
	for i: int in cuadros:
		await physics_frame


## Camina hasta pisar una salida que cambia de escena y espera a que termine el cambio.
func _salir_hacia(accion: StringName) -> void:
	_tecla(accion, true)
	for i: int in 600:
		await physics_frame
		if transicion.ocupada:
			break
	_tecla(accion, false)
	await _esperar(func() -> bool: return not transicion.ocupada)
	nivel = current_scene
	jugador = nivel.get_node("Entidades/Jugador")


## Equipo invencible o a punto de caer (las reglas del combate se prueban en prueba_combate).
func _fuerza(gana: bool) -> void:
	for dino: RefCounted in estado.equipo:
		for stat: String in dino.stats:
			dino.stats[stat] = 400 if gana else 5
		dino.curar_todo()
		if not gana:
			dino.ps_actual = 1
