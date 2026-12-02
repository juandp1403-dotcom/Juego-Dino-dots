extends SceneTree
## Herramienta: abre una escena, espera unos cuadros y guarda una captura.
## Uso: godot --path . -s res://tests/herramientas/captura.gd -- <escena.tscn> <salida.png> [cuadros]

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("Uso: -- <escena.tscn> <salida.png> [cuadros]")
		quit(1)
		return
	var escena: PackedScene = load(args[0])
	var cuadros: int = int(args[2]) if args.size() > 2 else 10
	change_scene_to_packed(escena)
	for i: int in cuadros:
		await process_frame
	await RenderingServer.frame_post_draw
	var imagen: Image = root.get_texture().get_image()
	imagen.save_png(args[1])
	print("Captura: %s (%dx%d), ventana %s" % [args[1], imagen.get_width(), imagen.get_height(), str(DisplayServer.window_get_size())])
	quit()
