extends SceneTree
## Herramienta: capturas del Hito 10 (cinemática, elegir personaje y nombre).
## Uso: godot --path . -s res://tests/herramientas/captura_inicio.gd -- <carpeta_salida>

func _initialize() -> void:
	await process_frame
	var carpeta: String = OS.get_cmdline_user_args()[0]
	change_scene_to_file("res://scenes/cinematicas/intro.tscn")
	await _cuadros(3)
	for i: int in 6:
		while current_scene.indice != i:
			await process_frame
		await create_timer(3.2).timeout
		await _captura(carpeta, "intro_%d" % (i + 1))
		current_scene.set("_avanzar", true)
		await _cuadros(3)
		current_scene.set("_avanzar", true)
	change_scene_to_file("res://scenes/ui/elegir_personaje.tscn")
	await create_timer(1.0).timeout
	await _captura(carpeta, "elegir_1")
	var evento: InputEventAction = InputEventAction.new()
	evento.action = &"aceptar"
	evento.pressed = true
	Input.parse_input_event(evento)
	await create_timer(0.5).timeout
	await _captura(carpeta, "elegir_2")
	quit()


func _cuadros(n: int) -> void:
	for i: int in n:
		await process_frame


func _captura(carpeta: String, nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(carpeta.path_join(nombre + ".png"))
