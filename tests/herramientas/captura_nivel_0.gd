extends SceneTree
## Herramienta: juega el evento del Nivel 0 (bolsa, cartas, tutorial, subtítulo) y guarda
## una captura la primera vez que aparece cada momento. Elige el inicial del medio (T-Rey).
## Uso: godot --path . -s res://tests/herramientas/captura_nivel_0.gd -- <carpeta_salida>

var carpeta: String
var hechas: Dictionary = {}


func _initialize() -> void:
	carpeta = OS.get_cmdline_user_args()[0]
	await process_frame
	var estado: Node = root.get_node("EstadoJuego")
	var dialogo: Node = root.get_node("Dialogo")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	estado.nueva_partida("hombre", "", rng)
	change_scene_to_file("res://scenes/niveles/nivel_0_prado.tscn")
	for i: int in 15:
		await process_frame
	await _captura("01_inicio")
	var nivel: Node = current_scene
	nivel.get_node("Entidades/Jugador").colocar(Vector2i(7, 5), Vector2i.RIGHT)
	await _tocar(&"aceptar")
	for paso: int in 6000:
		await process_frame
		var cartas: Node = nivel.get_node_or_null("ElegirInicial")
		var pc: Node = nivel.get_node_or_null("PantallaCombate")
		if dialogo.activo and dialogo._caja.visible and not hechas.has("02_bolsa"):
			for i: int in 40: await process_frame
			await _captura("02_bolsa")
		if cartas != null and cartas._activo:
			for i: int in 10: await process_frame
			if not hechas.has("03_cartas"):
				await _captura("03_cartas")
			if cartas.indice < 1:
				await _tocar(&"mover_derecha")
				for i: int in 10: await process_frame
				await _captura("04_carta_trey")
			await _tocar(&"aceptar")
			continue
		if dialogo._panel_opciones.visible:
			for i: int in 10: await process_frame
			await _captura("05_pregunta")
			await _tocar(&"aceptar")
			continue
		if pc != null and pc.caja_texto._etiqueta.text.begins_with("Este es tu primer"):
			for i: int in 60: await process_frame
			await _captura("06_tutorial")
		if pc != null and pc.menu_acciones.activo and not hechas.has("07_combate"):
			await _captura("07_combate")
		if pc != null and pc.menu_movimientos.activo:
			await _tocar(&"mover_abajo")
			await _tocar(&"mover_abajo")
			await _captura("08_ataques")
			await _tocar(&"aceptar")
			continue
		if dialogo._velo.visible:
			for i: int in 60: await process_frame
			await _captura("09_subtitulo")
			await _tocar(&"aceptar")
			for i: int in 60: await process_frame
			break
		await _tocar(&"aceptar")
	await _tocar(&"menu")
	for i: int in 10: await process_frame
	await _tocar(&"aceptar")
	for i: int in 10: await process_frame
	await _captura("10_dinos")
	quit()


func _captura(nombre: String) -> void:
	if hechas.has(nombre):
		return
	hechas[nombre] = true
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])


func _tocar(accion: StringName) -> void:
	_tecla(accion, true)
	await process_frame
	await physics_frame
	await process_frame
	_tecla(accion, false)
	await process_frame


func _tecla(accion: StringName, pulsada: bool) -> void:
	var evento: InputEventAction = InputEventAction.new()
	evento.action = accion
	evento.pressed = pulsada
	Input.parse_input_event(evento)
