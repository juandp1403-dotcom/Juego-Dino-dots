extends SceneTree
## Herramienta: capturas de los dos finales (Hito 14).
## Uso: godot --path . -s res://tests/herramientas/captura_finales.gd -- <carpeta_salida> [dinos…]

const CADA: int = 75

var carpeta: String


func _initialize() -> void:
	carpeta = OS.get_cmdline_user_args()[0]
	await process_frame
	for bueno: bool in [true, false]:
		var estado: Node = root.get_node("EstadoJuego")
		estado.nueva_partida("hombre" if bueno else "mujer", "")
		var ids: PackedStringArray = OS.get_cmdline_user_args().slice(1)
		for id: String in (ids if not ids.is_empty() else PackedStringArray(["t_rey", "parasiphon", "ictiorey"])):
			estado.agregar_dino(StringName(id))
		estado.poner_bandera(&"final_bueno" if bueno else &"final_malo")
		var final: Node = (load("res://scenes/cinematicas/final.tscn") as PackedScene).instantiate()
		root.add_child(final)
		for i: int in 16:
			for j: int in CADA:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%02d.png" % [carpeta, "bueno" if bueno else "malo", i])
		final.queue_free()
		await process_frame
	quit()
