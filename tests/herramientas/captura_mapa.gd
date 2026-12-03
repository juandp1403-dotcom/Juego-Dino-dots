extends SceneTree
## Herramienta: recorre el Nivel 0 pulsando teclas y guarda capturas (mapa, texto, menú de pausa).
## Uso: godot --path . -s res://tests/herramientas/captura_mapa.gd -- <carpeta_salida>

var carpeta: String


func _initialize() -> void:
	carpeta = OS.get_cmdline_user_args()[0]
	await process_frame
	var estado: Node = root.get_node("EstadoJuego")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	estado.nueva_partida("hombre", "", rng)
	estado.dar_dino_inicial(&"t_rey")
	estado.dino_principal().ps_actual -= 25
	change_scene_to_file("res://scenes/niveles/nivel_0_prado.tscn")
	await _cuadros(20)
	await _captura("01_inicio")
	var jugador: Node = current_scene.get_node("Entidades/Jugador")
	_tecla(&"mover_arriba", true)
	await _cuadros(52)
	await _captura("02_caminando")
	_tecla(&"mover_arriba", false)
	await _cuadros(30)
	jugador.colocar(Vector2i(10, 14), Vector2i.RIGHT)
	await _cuadros(5)
	await _tocar(&"aceptar")
	await _cuadros(70)
	await _captura("03_esqueleto")
	await _tocar(&"aceptar")
	await _cuadros(10)
	await _tocar(&"menu")
	await _cuadros(10)
	await _captura("04_menu")
	await _tocar(&"aceptar")
	await _cuadros(10)
	await _captura("05_dinos")
	await _tocar(&"cancelar")
	await _cuadros(5)
	await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _cuadros(10)
	await _captura("06_mochila")
	await _tocar(&"aceptar")
	await _cuadros(60)
	await _captura("07_usar_pocion")
	await _tocar(&"aceptar")
	await _cuadros(60)
	await _captura("08_pocion_usada")
	quit()


func _captura(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])


func _cuadros(n: int) -> void:
	for i: int in n:
		await process_frame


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
