extends SceneTree
## Herramienta: capturas de la hoja de datos (con el detalle de cada ataque de cada especie),
## la tabla de tipos, el menú de pausa y la elección de ataque de la Hierba Med.
## Uso: godot --path . -s res://tests/herramientas/captura_datos.gd -- <carpeta_salida>

var carpeta: String


func _initialize() -> void:
	carpeta = OS.get_cmdline_user_args()[0]
	await process_frame
	var estado: Node = root.get_node("EstadoJuego")
	estado.nueva_partida("hombre", "")
	for id: StringName in [&"t_rey", &"parasiphon", &"dunkletipus", &"mamuthus", &"estegostrius"]:
		estado.agregar_dino(id)
	for dino: DinoInstancia in estado.equipo:
		dino.ps_actual -= 17
		dino.pa_actuales[1] = 0
		var hoja: Node = load("res://scripts/ui/hoja_dino.gd").new()
		root.add_child(hoja)
		hoja.mostrar(dino)
		await _captura("hoja_%s" % dino.especie.id)
		if dino == estado.equipo[0] or dino == estado.equipo[1]:
			for i: int in 4:
				hoja._ver_ataque(i)
				await _captura("hoja_%s_%d" % [dino.especie.id, i])
				hoja.detalle.free()
		hoja.queue_free()
	var tabla: Node = load("res://scripts/ui/panel_tipos.gd").new()
	root.add_child(tabla)
	tabla.resaltar("Fuego")
	root.get_node("Dialogo").decir("FUEGO: fuerte contra Planta y débil contra Agua.")
	for i: int in 90:
		await process_frame
	await _captura("tipos")
	tabla.queue_free()
	root.get_node("Dialogo").queue_free()
	var menu: Node = (load("res://scenes/ui/menu_pausa.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	menu.abrir()
	await _captura("menu")
	menu.queue_free()
	var equipo: Node = load("res://scripts/ui/pantalla_equipo.gd").new()
	root.add_child(equipo)
	equipo.configurar(estado.equipo)
	equipo.elegir_ataque(0)
	await _captura("hierba")
	quit()


func _captura(nombre: String) -> void:
	for i: int in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(carpeta.path_join(nombre + ".png"))
