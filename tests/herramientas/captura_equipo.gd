extends SceneTree
## Herramienta: capturas del Hito 9 (equipo y cambio de dino).
## Combate de 3 contra 3 con Steller: acciones y puntos del equipo, pantalla DINOS, submenú,
## hoja de datos, cambio, retrato del entrenador entre dinos y cambio obligado.
## Uso: godot --path . -s res://tests/herramientas/captura_equipo.gd -- <carpeta_salida>

var carpeta: String
var pantalla: Node


func _initialize() -> void:
	carpeta = OS.get_cmdline_user_args()[0]
	await process_frame
	var estado: Node = root.get_node("EstadoJuego")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4
	estado.nueva_partida("hombre", "", rng)
	estado.dar_dino_inicial(&"t_rey")
	estado.agregar_dino(&"mozza")
	estado.agregar_dino(&"trice")
	estado.equipo[0].ps_actual = 1
	estado.equipo[2].ps_actual -= 30
	var rivales: Array[DinoInstancia] = [estado.crear_dino(&"veloraz"), estado.crear_dino(&"ictiorey")]
	rivales[0].ps_actual = 1
	pantalla = (load("res://scenes/combate/pantalla_combate.tscn") as PackedScene).instantiate()
	root.add_child(pantalla)
	pantalla.combatir(estado.equipo, rivales, {
		"modo_ia": "lider", "nombre_entrenador": "Steller", "criticos": false,
		"retrato_entrenador": load("res://assets/sprites/personajes/retratos/steller.png"),
		"textos_entre_dinos": {1: ["Con que ya venciste a uno eh?", "A ver si esto es de tu talla"]}}, rng)

	await _hasta(func() -> bool: return pantalla.menu_acciones.activo)
	await _captura("01_acciones_y_puntos")
	await _tocar(&"mover_derecha")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return pantalla.pantalla_equipo != null and pantalla.pantalla_equipo.lista.activo)
	await _captura("02_pantalla_dinos")
	await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return pantalla.pantalla_equipo.submenu != null)
	await _captura("03_submenu")
	await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _cuadros(10)
	await _captura("04_datos")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return pantalla.pantalla_equipo.lista.activo)
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return pantalla.pantalla_equipo.submenu != null)
	await _tocar(&"aceptar")
	# El cambio: "¡Vuelve, T-REY!" / "¡Adelante, MOZZA!".
	await _hasta(func() -> bool: return pantalla.caja_texto._etiqueta.text.begins_with("¡Adelante"))
	await _cuadros(20)
	await _captura("05_adelante")
	# Luchar hasta que Steller habla (el primer rival tiene 1 PS).
	var vio_retrato: bool = false
	for i: int in 4000:
		if pantalla.retrato.visible and pantalla.caja_texto._etiqueta.text.begins_with("Con que") and pantalla.caja_texto.esperando:
			await _captura("06_entrenador_habla")
			vio_retrato = true
			break
		if pantalla.menu_acciones.activo:
			# El menú recuerda la última acción (DINOS): volver a LUCHAR.
			await _tocar(&"mover_izquierda")
			await _tocar(&"mover_arriba")
			await _tocar(&"aceptar")
		elif pantalla.caja_texto.esperando or pantalla.menu_movimientos.activo:
			await _tocar(&"aceptar")
		else:
			await process_frame
	print("Retrato visto: ", vio_retrato)
	quit()


func _hasta(condicion: Callable) -> void:
	for i: int in 4000:
		if condicion.call():
			await _cuadros(4)
			return
		if pantalla.caja_texto.esperando:
			await _tocar(&"aceptar")
		else:
			await process_frame
	print("Tiempo agotado esperando una condición")


func _cuadros(n: int) -> void:
	for i: int in n:
		await process_frame


func _tocar(accion: StringName) -> void:
	var evento: InputEventAction = InputEventAction.new()
	evento.action = accion
	evento.pressed = true
	Input.parse_input_event(evento)
	await process_frame
	await process_frame
	var suelta: InputEventAction = InputEventAction.new()
	suelta.action = accion
	Input.parse_input_event(suelta)
	await process_frame
	await process_frame


func _captura(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var ruta: String = carpeta.path_join(nombre + ".png")
	root.get_texture().get_image().save_png(ruta)
	print("Captura: ", ruta)
