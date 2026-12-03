extends SceneTree
## Herramienta: recorre la cueva (Nivel 4) y la cima (Nivel 5) y guarda capturas de cada momento.
## Uso: godot --path . -s res://tests/herramientas/captura_nivel_5.gd -- <carpeta_salida>

const RUTA_PRUEBA: String = "user://captura_nivel_5.json"

var carpeta: String
var dialogo: Node
var nivel: Node
var jugador: Node


func _initialize() -> void:
	carpeta = OS.get_cmdline_user_args()[0]
	await process_frame
	var estado: Node = root.get_node("EstadoJuego")
	estado.ruta_guardado = RUTA_PRUEBA   # la cima guarda el desenlace
	dialogo = root.get_node("Dialogo")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	estado.nueva_partida("hombre", "", rng)
	estado.dar_dino_inicial(&"t_rey")
	estado.agregar_dino(&"ictiorey")
	estado.agregar_dino(&"trice")
	estado.punto_entrada = &"Sur"
	await _abrir("res://scenes/niveles/nivel_4_cueva.tscn")
	await _captura("01_cueva")
	jugador.colocar(Vector2i(7, 3), Vector2i.UP)
	await _cuadros(4)
	_tecla(&"mover_arriba", true)
	await _cuadros(30)
	_tecla(&"mover_arriba", false)
	await _cuadros(80)
	await _captura("02_albeiro")
	await _pasar_hasta(func() -> bool: return not jugador.bloqueado)
	_tecla(&"mover_arriba", true)
	await _cuadros(50)
	_tecla(&"mover_arriba", false)
	await _cuadros(90)
	await _captura("03_sin_vuelta")
	await _tocar(&"aceptar")
	await _cuadros(60)
	nivel = current_scene
	jugador = nivel.get_node("Entidades/Jugador")
	await _captura("04_cima")
	for texto: String in ["Vaya", "Soy el", "legendarias", "Cenozoica"]:
		await _pasar_hasta(func() -> bool: return dialogo.activo and texto in dialogo._caja._etiqueta.text)
		await _cuadros(90)
		await _captura("05_" + texto.replace(" ", "_"))
	await _pasar_hasta(func() -> bool: return nivel.has_node("ElegirInicial") and nivel.get_node("ElegirInicial")._activo)
	await _cuadros(10)
	await _captura("06_elegir")
	await _pasar_hasta(func() -> bool: return dialogo.activo and "queda con" in dialogo._caja._etiqueta.text)
	await _cuadros(60)
	await _captura("07_otra_bestia")
	for dino: RefCounted in estado.equipo:
		for stat: String in dino.stats:
			dino.stats[stat] = 300
		dino.curar_todo()
	await _pasar_hasta(_en_menu)
	await _captura("08_combate")
	await _pasar_hasta(func() -> bool: return _en_combate("Adi"))
	await _captura("09_vencido")
	await _pasar_hasta(func() -> bool: return dialogo.activo)
	await _cuadros(60)
	await _captura("10_libera")
	await _pasar_hasta(func() -> bool: return current_scene != null and current_scene.scene_file_path.ends_with("final.tscn"))
	# El robo de la bestia, con la escena automática en pausa.
	while root.get_node("Transicion").ocupada:
		await process_frame
	await _abrir("res://scenes/niveles/nivel_5_cima.tscn")
	root.get_node("Transicion").ocupada = true
	jugador.colocar(Vector2i(7, 4), Vector2i.UP)
	nivel.get_node("Entidades/Sekita").position += Vector2(32, 0)
	nivel.get_node("Entidades/Saberbeast").modulate.a = 0.0
	nivel.get_node("Entidades/Mamuthus").modulate.a = 0.0
	nivel._terminar(false, &"mamuthus")
	for i: int in 3:
		await _cuadros(22)
		await _captura("11_robo_%d" % i)
	await _cuadros(60)
	await _captura("12_robo")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA_PRUEBA))
	quit()


func _abrir(ruta: String) -> void:
	change_scene_to_file(ruta)
	await _cuadros(15)
	nivel = current_scene
	jugador = nivel.get_node("Entidades/Jugador")


func _en_menu() -> bool:
	var pc: Node = nivel.get_node_or_null("PantallaCombate")
	return pc != null and pc.menu_acciones.activo


func _en_combate(texto: String) -> bool:
	var pc: Node = nivel.get_node_or_null("PantallaCombate")
	return pc != null and texto in pc.caja_texto._etiqueta.text and pc.caja_texto.esperando


## Pulsa `aceptar` hasta que se cumple la condición.
func _pasar_hasta(condicion: Callable) -> void:
	for i: int in 6000:
		if condicion.call():
			return
		await _tocar(&"aceptar")
		await _cuadros(2)


func _cuadros(n: int) -> void:
	for i: int in n:
		await process_frame


func _tecla(accion: StringName, pulsada: bool) -> void:
	var evento: InputEventAction = InputEventAction.new()
	evento.action = accion
	evento.pressed = pulsada
	Input.parse_input_event(evento)


func _tocar(accion: StringName) -> void:
	_tecla(accion, true)
	await process_frame
	await physics_frame
	_tecla(accion, false)
	await process_frame
	await process_frame


func _captura(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var ruta: String = carpeta.path_join(nombre + ".png")
	root.get_texture().get_image().save_png(ruta)
	print("Captura: ", ruta)
