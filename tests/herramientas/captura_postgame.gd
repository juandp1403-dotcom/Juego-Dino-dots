extends SceneTree
## Herramienta: recorre una ruta del postgame y guarda una captura de cada texto.
## Uso: godot --path . -s res://tests/herramientas/captura_postgame.gd -- <carpeta> <buena|mala> [gana|pierde]

const RUTA_PRUEBA: String = "user://captura_postgame.json"
const MAX_CAPTURAS: int = 200

var carpeta: String
var estado: Node
var dialogo: Node
var transicion: Node
var capturas: int = 0
var ultimo: String = ""
var fuerza: int = 400
var anterior: PackedByteArray


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	carpeta = args[0]
	var buena: bool = args[1] == "buena"
	fuerza = 5 if args.size() > 2 and args[2] == "pierde" else 400
	await process_frame
	estado = root.get_node("EstadoJuego")
	estado.ruta_guardado = RUTA_PRUEBA
	dialogo = root.get_node("Dialogo")
	transicion = root.get_node("Transicion")
	estado.nueva_partida("hombre", "Kum")
	for id: StringName in [&"t_rey", &"ictiorey", &"trice"]:
		estado.agregar_dino(id)
	for bandera: StringName in [&"bolsa_abierta", &"tutorial_hecho", &"kelvin_vencido", &"albeiro_cueva", &"presentado_profesor sekita",
			&"presentado_arthur", &"presentado_josefina", &"presentado_albeiro", &"presentado_rasputia"]:
		estado.poner_bandera(bandera)
	estado.poner_bandera(&"final_bueno" if buena else &"final_malo")
	change_scene_to_file("res://scenes/cinematicas/postgame.tscn")
	await _cuadros(10)
	if buena:
		await _hasta(func() -> bool: return _escena("nivel_3") and _libre())
		await _caminar(&"mover_arriba", 1)
		await _tocar(&"aceptar")
		await _hasta(func() -> bool: return estado.equipo.size() == 4 and _libre())
		current_scene.get_node("Entidades/Jugador").colocar(Vector2i(4, 5), Vector2i.UP)
		await _cuadros(5)
		await _tocar(&"aceptar")
		await _hasta(func() -> bool: return dialogo._panel_opciones.visible)
		await _tocar(&"cancelar")
		await _hasta(_libre)
		current_scene.get_node("Entidades/Jugador").colocar(Vector2i(5, 5), Vector2i.UP)
		await _cuadros(5)
		await _tocar(&"aceptar")
		await _hasta(func() -> bool: return dialogo._panel_opciones.visible)
		await _tocar(&"cancelar")
		await _hasta(_libre)
		estado.punto_entrada = &"Sur"
		change_scene_to_file("res://scenes/niveles/nivel_4_cueva.tscn")
		await _cuadros(20)
		current_scene.get_node("Entidades/Jugador").colocar(Vector2i(7, 3), Vector2i.UP)
		await _caminar(&"mover_arriba", 1)
		await _hasta(_libre)
		await _caminar(&"mover_arriba", 2)
	else:
		await _hasta(func() -> bool: return _escena("nivel_4") and _libre())
		current_scene.get_node("Entidades/Jugador").colocar(Vector2i(8, 2), Vector2i.UP)
		await _cuadros(5)
		await _foto("albeiro")
		await _tocar(&"aceptar")
		await _cuadros(5)
		await _hasta(_libre)
		current_scene.get_node("Entidades/Jugador").colocar(Vector2i(7, 2), Vector2i.UP)
		await _caminar(&"mover_arriba", 2)
	await _hasta(func() -> bool: return _escena("nivel_5"))
	await _hasta(func() -> bool: return _escena("final.tscn") or _escena("nivel_3"))
	for i: int in 14:
		await _cuadros(70)
		await _foto("final")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA_PRUEBA))
	quit()


func _escena(texto: String) -> bool:
	return current_scene != null and texto in current_scene.scene_file_path


func _libre() -> bool:
	return not dialogo.activo and not transicion.ocupada and not current_scene.get_node("Entidades/Jugador").bloqueado


## Avanza hasta que se cumple la condición. Fotografía cada texto completo y, entre textos, la
## escena cada medio segundo.
func _hasta(condicion: Callable) -> void:
	for i: int in 60000:
		if condicion.call():
			return
		var pc: Node = current_scene.get_node_or_null("PantallaCombate") if current_scene != null else null
		if pc != null:
			if pc.motor != null and pc.menu_acciones.activo and ultimo != "combate":
				ultimo = "combate"
				await _foto("combate")
				for dino: RefCounted in estado.equipo:
					for stat: String in dino.stats:
						dino.stats[stat] = fuerza
					dino.curar_todo()
					if fuerza < 10:
						dino.ps_actual = 1 if dino == estado.equipo[0] else 0
			await _tocar(&"aceptar")
			continue
		if dialogo.activo and dialogo._caja.visible:
			var texto: String = dialogo._caja._etiqueta.text
			if dialogo._caja._etiqueta.visible_characters == -1:
				if texto != ultimo:
					ultimo = texto
					await _foto("texto")
				await _tocar(&"aceptar")
		elif current_scene != null and current_scene.get("nota") != null and is_instance_valid(current_scene.nota) and current_scene.nota.modulate.a >= 1.0:
			await _foto("nota")
			await _tocar(&"aceptar")
		elif current_scene != null and current_scene.has_node("ElegirInicial") and current_scene.get_node("ElegirInicial")._activo:
			await _foto("cartas")
			await _tocar(&"aceptar")
		elif i % 35 == 0:
			await _foto("escena")
		await process_frame


func _caminar(accion: StringName, casillas: int) -> void:
	_tecla(accion, true)
	await _cuadros(14 * casillas + 8)
	_tecla(accion, false)
	await _cuadros(20)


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


func _foto(nombre: String) -> void:
	if capturas >= MAX_CAPTURAS:
		return
	await RenderingServer.frame_post_draw
	var imagen: Image = root.get_texture().get_image()
	if imagen.get_data() == anterior:
		return
	anterior = imagen.get_data()
	capturas += 1
	imagen.save_png("%s/%03d_%s.png" % [carpeta, capturas, nombre])
