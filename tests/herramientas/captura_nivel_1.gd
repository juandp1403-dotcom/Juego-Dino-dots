extends SceneTree
## Herramienta: recorre el Nivel 1 (Arthur y su tienda, Josefina, Steller y su combate) y
## guarda capturas de cada momento.
## Uso: godot --path . -s res://tests/herramientas/captura_nivel_1.gd -- <carpeta_salida>

var carpeta: String
var dialogo: Node
var nivel: Node
var jugador: Node


func _initialize() -> void:
	carpeta = OS.get_cmdline_user_args()[0]
	await process_frame
	var estado: Node = root.get_node("EstadoJuego")
	dialogo = root.get_node("Dialogo")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	estado.nueva_partida("hombre", "", rng)
	estado.dar_dino_inicial(&"t_rey")
	estado.punto_entrada = &"Sur"
	change_scene_to_file("res://scenes/niveles/nivel_1_guanaco.tscn")
	await _cuadros(15)
	nivel = current_scene
	jugador = nivel.get_node("Entidades/Jugador")
	await _captura("01_nivel_1")

	# Arthur: saludo, pregunta, tienda, cantidad y confirmación.
	await _hablar(Vector2i(4, 4))
	await _cuadros(40)
	await _captura("02_arthur_saludo")
	await _hasta_pregunta()
	await _captura("03_arthur_pregunta")
	await _tocar(&"aceptar")
	await _cuadros(20)
	await _captura("04_tienda")
	await _tocar(&"aceptar")
	await _cuadros(6)
	await _tocar(&"mover_arriba")
	await _cuadros(6)
	await _captura("05_tienda_cantidad")
	await _tocar(&"aceptar")
	await _hasta_pregunta()
	await _captura("06_tienda_confirmar")
	await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _cuadros(10)
	await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _cerrar()

	# Josefina.
	await _hablar(Vector2i(10, 4))
	await _hasta_pregunta()
	await _captura("07_josefina")
	await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _cerrar()

	# Steller: reto y combate.
	await _hablar(Vector2i(7, 1))
	await _cuadros(60)
	await _captura("08_steller")
	for i: int in 3000:
		await process_frame
		var pc: Node = nivel.get_node_or_null("PantallaCombate")
		if pc != null and pc.menu_acciones.activo:
			await _cuadros(10)
			await _captura("09_combate_steller")
			break
		if dialogo.activo and dialogo._caja._etiqueta.visible_characters == -1:
			await _tocar(&"aceptar")
	quit()


func _hablar(npc: Vector2i) -> void:
	jugador.colocar(npc + Vector2i.DOWN, Vector2i.UP)
	await _cuadros(3)
	await _tocar(&"aceptar")
	await _cuadros(4)


func _hasta_pregunta() -> void:
	for i: int in 3000:
		if dialogo._panel_opciones.visible:
			await _cuadros(10)
			return
		if dialogo.activo and dialogo._caja.visible and dialogo._caja._etiqueta.visible_characters == -1:
			await _tocar(&"aceptar")
			await _cuadros(3)
		else:
			await process_frame


func _cerrar() -> void:
	for i: int in 60:
		if not dialogo.activo:
			break
		await _tocar(&"aceptar")
		await _cuadros(4)
	await _cuadros(6)


func _cuadros(n: int) -> void:
	for i: int in n:
		await process_frame


func _tocar(accion: StringName) -> void:
	var evento: InputEventAction = InputEventAction.new()
	evento.action = accion
	evento.pressed = true
	Input.parse_input_event(evento)
	await process_frame
	await physics_frame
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
