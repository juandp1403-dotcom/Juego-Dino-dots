extends SceneTree
## Herramienta: 8 capturas de la animación de cada ataque (uno por fila de mosaico).
## Uso: godot --path . -s res://tests/herramientas/captura_ataques.gd -- <carpeta_salida> [ataque…]

const CAPTURAS: int = 8


func _initialize() -> void:
	var argumentos: PackedStringArray = OS.get_cmdline_user_args()
	await process_frame
	var estado: Node = root.get_node("EstadoJuego")
	var catalogo: Node = root.get_node("Catalogo")
	estado.nueva_partida("hombre", "")
	var pantalla: Node = load("res://scenes/combate/pantalla_combate.tscn").instantiate()
	root.add_child(pantalla)
	pantalla.fundido.color.a = 0.0
	var turno: int = 0
	for especie_id: StringName in catalogo.ids_especies():
		var especie: DinoEspecie = catalogo.obtener_especie(especie_id)
		for mov: Movimiento in especie.movimientos + ([catalogo.movimiento_forcejeo()] if turno == 0 else []):
			if (argumentos.size() > 1 and String(mov.id) not in argumentos.slice(1)) or root.has_meta(mov.id):
				continue
			root.set_meta(mov.id, true)
			turno += 1
			# Un ataque lo usa el jugador y el siguiente, el rival.
			var usuario: Node = pantalla.sprite_jugador if turno % 2 == 1 else pantalla.sprite_rival
			var objetivo: Node = pantalla.sprite_rival if turno % 2 == 1 else pantalla.sprite_jugador
			usuario.mostrar_especie(especie)
			objetivo.mostrar_especie(catalogo.obtener_especie(&"trice" if especie_id != &"trice" else &"t_rey"))
			var estado_fin: Array[bool] = [false]
			var inicio: int = Time.get_ticks_msec()
			var fin: Callable = func() -> void:
				await pantalla._animacion.animar(mov.id, usuario, objetivo)
				estado_fin[0] = true
			fin.call()
			var fotos: Array[Image] = []
			while not estado_fin[0]:
				await create_timer(0.05).timeout
				await RenderingServer.frame_post_draw
				fotos.append(root.get_texture().get_image())
			print("%-20s %.2f s" % [mov.id, (Time.get_ticks_msec() - inicio) / 1000.0])
			var tira: Image = Image.create(240 * CAPTURAS, 114, false, Image.FORMAT_RGBA8)
			for i: int in CAPTURAS:
				var foto: Image = fotos[mini(fotos.size() - 1, int((i + 0.5) * fotos.size() / CAPTURAS))]
				foto.convert(Image.FORMAT_RGBA8)
				foto.resize(240, 160, Image.INTERPOLATE_NEAREST)
				tira.blit_rect(foto, Rect2i(0, 0, 240, 114), Vector2i(240 * i, 0))
			tira.save_png(argumentos[0].path_join(String(mov.id) + ".png"))
			await process_frame
	quit()
