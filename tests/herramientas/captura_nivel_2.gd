extends SceneTree
## Herramienta: recorre el Nivel 2 (contraparte, regalo, subordinado y Rosendo) y guarda
## capturas de cada momento.
## Uso: godot --path . -s res://tests/herramientas/captura_nivel_2.gd -- <carpeta_salida>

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
	estado.poner_bandera(estado.BANDERA_STELLER_VENCIDO)
	estado.punto_entrada = &"Sur"
	change_scene_to_file("res://scenes/niveles/nivel_2_tesos.tscn")
	await _cuadros(15)
	nivel = current_scene
	jugador = nivel.get_node("Entidades/Jugador")
	await _captura("01_entrada")

	# La contraparte, las 3 cartas y la despedida.
	await _pasar_hasta(func() -> bool: return dialogo.activo and "venciste" in dialogo._caja._etiqueta.text)
	await _cuadros(90)
	await _captura("02_contraparte")
	await _pasar_hasta(func() -> bool: return nivel.has_node("ElegirInicial") and nivel.get_node("ElegirInicial")._activo)
	await _cuadros(10)
	await _captura("03_regalo")
	await _tocar(&"aceptar")
	await _pasar_hasta(func() -> bool: return not nivel.en_escena)
	await _cuadros(5)
	await _captura("04_nivel_2")

	# Rosendo, el subordinado y los dos combates.
	for dino: RefCounted in estado.equipo:
		for stat: String in dino.stats:
			dino.stats[stat] = 300
		dino.curar_todo()
	await _hablar(Vector2i(7, 2))
	await _cuadros(60)
	await _captura("05_rosendo")
	await _pasar_hasta(func() -> bool: return dialogo.activo and "con que quieres" in dialogo._caja._etiqueta.text)
	await _cuadros(60)
	await _captura("06_subordinado")
	await _pasar_hasta(_en_menu)
	await _captura("07_combate_subordinado")
	await _pasar_hasta(func() -> bool: return _en_combate("Pero que"))
	await _captura("08_subordinado_vencido")
	await _pasar_hasta(func() -> bool: return dialogo._panel_opciones.visible)
	await _cuadros(5)
	await _captura("09_pregunta")
	await _pasar_hasta(_en_menu)
	await _captura("10_combate_rosendo")
	await _pasar_hasta(func() -> bool: return _en_combate("Con que ya"))
	await _captura("11_entre_dinos")
	await _pasar_hasta(func() -> bool: return _en_combate("Imposible"))
	await _captura("12_rosendo_vencido")
	await _pasar_hasta(func() -> bool: return estado.bandera(estado.BANDERA_ROSENDO_VENCIDO))
	await _cuadros(25)
	await _captura("13_se_van")
	await _cuadros(90)
	await _captura("14_libre")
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
