extends SceneTree
## Herramienta: recorre el Nivel 3 (contraparte, piedra, Lucía o Alfi y Kelvin) y guarda
## capturas de cada momento.
## Uso: godot --path . -s res://tests/herramientas/captura_nivel_3.gd -- <carpeta_salida>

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
	estado.agregar_dino(&"ictiorey")
	estado.punto_entrada = &"Sur"
	change_scene_to_file("res://scenes/niveles/nivel_3_ladera.tscn")
	await _cuadros(15)
	nivel = current_scene
	jugador = nivel.get_node("Entidades/Jugador")
	await _captura("01_entrada")

	await _hablar(Vector2i(7, 5))
	await _cuadros(90)
	await _captura("02_contraparte")
	await _pasar_hasta(func() -> bool: return nivel.has_node("ElegirInicial") and nivel.get_node("ElegirInicial")._activo)
	await _pasar_hasta(func() -> bool: return not jugador.bloqueado)
	for dino: RefCounted in estado.equipo:
		for stat: String in dino.stats:
			dino.stats[stat] = 300
		dino.curar_todo()

	# La piedra y el combate contra Lucía o Alfi.
	await _hablar(Vector2i(7, 3))
	await _cuadros(60)
	await _captura("03_detente")
	await _pasar_hasta(func() -> bool: return dialogo.activo and "Arrojemos" in dialogo._caja._etiqueta.text)
	await _pasar_hasta(func() -> bool: return not dialogo.activo and nivel.get_child(-1) is Sprite2D)
	await _cuadros(30)
	await _captura("04_piedra")
	await _cuadros(90)
	await _captura("04b_piedra")
	await _pasar_hasta(_en_menu)
	await _captura("05_combate_amigo")
	await _pasar_hasta(func() -> bool: return estado.bandera(estado.BANDERA_AMIGOS_VENCIDOS) and not jugador.bloqueado)

	# Kelvin.
	await _hablar(Vector2i(7, 2))
	await _cuadros(90)
	await _captura("06_kelvin")
	await _pasar_hasta(func() -> bool: return dialogo.activo and "imb" in dialogo._caja._etiqueta.text)
	await _cuadros(60)
	await _captura("07_kelvin_reto")
	await _pasar_hasta(_en_menu)
	await _captura("08_combate_kelvin")
	await _pasar_hasta(func() -> bool: return _en_combate("Este in"))
	await _captura("09_ultimo_dino")
	await _pasar_hasta(func() -> bool: return _en_combate("raro esto"))
	await _captura("10_kelvin_vencido")
	await _pasar_hasta(func() -> bool: return not nivel.has_node("Entidades/Kelvin"))
	await _cuadros(75)
	await _captura("11_se_apaga")
	await _cuadros(120)
	await _captura("12_libre")
	quit()


func _en_menu() -> bool:
	var pc: Node = nivel.get_node_or_null("PantallaCombate")
	return pc != null and pc.menu_acciones.activo


func _en_combate(texto: String) -> bool:
	var pc: Node = nivel.get_node_or_null("PantallaCombate")
	return pc != null and texto in pc.caja_texto._etiqueta.text and pc.caja_texto.esperando


## Pulsa `aceptar` hasta que se cumple la condición.
func _pasar_hasta(condicion: Callable) -> void:
	for i: int in 4000:
		if condicion.call():
			return
		await _tocar(&"aceptar")
		await _cuadros(2)
	print("No se llegó a la condición")


func _hablar(npc: Vector2i) -> void:
	jugador.colocar(npc + Vector2i.DOWN, Vector2i.UP)
	await _cuadros(3)
	await _tocar(&"aceptar")
	await _cuadros(4)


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
