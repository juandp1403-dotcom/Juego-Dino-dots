extends SceneTree
## Herramienta: abre un combate, pulsa una secuencia de teclas y guarda capturas.
## Uso: godot --path . -s res://tests/herramientas/captura_combate.gd -- <carpeta_salida>

## [cuadro, acción a pulsar ("" = ninguna), nombre de captura ("" = ninguna)]
const GUION: Array = [
	[20, "", "01_intro"],
	[30, "aceptar", ""], [60, "aceptar", ""],
	[80, "", "02_acciones"],
	[90, "aceptar", ""],
	[110, "", "03_movimientos"],
	[120, "mover_abajo", ""], [130, "mover_abajo", ""],
	[140, "", "04_mov_bola"],
	[150, "aceptar", ""],
	[175, "", "05_ataque"],
	[230, "aceptar", ""], [280, "aceptar", ""], [330, "aceptar", ""], [380, "aceptar", ""],
	[430, "aceptar", ""], [480, "aceptar", ""],
	[520, "", "06_turno2"],
	[530, "mover_derecha", ""], [540, "aceptar", ""],
	[560, "", "07_equipo"],
	[570, "cancelar", ""], [580, "mover_izquierda", ""], [590, "mover_abajo", ""], [600, "aceptar", ""],
	[620, "", "08_mochila"],
]


func _initialize() -> void:
	var carpeta: String = OS.get_cmdline_user_args()[0]
	await process_frame
	var estado: Node = root.get_node("EstadoJuego")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	estado.nueva_partida("hombre", "", rng)
	estado.dar_dino_inicial(&"t_rey")
	estado.dino_principal().ps_actual -= 30
	estado.agregar_objeto(&"superpocion")
	estado.agregar_objeto(&"hierba_med")
	var pantalla: Node = (load("res://scenes/combate/pantalla_combate.tscn") as PackedScene).instantiate()
	root.add_child(pantalla)
	pantalla.combatir(estado.equipo, [estado.crear_dino(&"brontopress")] as Array[DinoInstancia],
		{"modo_ia": "suave"}, rng)
	var cuadro: int = 0
	var pendientes: Array = GUION.duplicate()
	while not pendientes.is_empty():
		await process_frame
		cuadro += 1
		while not pendientes.is_empty() and pendientes[0][0] <= cuadro:
			var paso: Array = pendientes.pop_front()
			if paso[1] != "":
				_tecla(paso[1], true)
				await process_frame
				_tecla(paso[1], false)
			if paso[2] != "":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%s.png" % [carpeta, paso[2]])
	quit()


func _tecla(accion: String, pulsada: bool) -> void:
	var evento: InputEventAction = InputEventAction.new()
	evento.action = accion
	evento.pressed = pulsada
	Input.parse_input_event(evento)
