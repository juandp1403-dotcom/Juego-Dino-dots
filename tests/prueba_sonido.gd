extends PruebaBase
## Hito 15: los sonidos existen, la música y el ambiente se repiten, los gritos no se mezclan y
## suenan donde deben (al entrar en combate, al caer y en la hoja de datos).

const ESCENA_COMBATE: String = "res://scenes/combate/pantalla_combate.tscn"
const MAX_CUADROS: int = 40000
const VOLUMEN_AMBIENTE: float = 0.75

var _sonido: Node
var _catalogo: Node
var _estado: Node
## Gritos oídos: ["t_rey", "trice herido"…].
var _oidos: Array[String] = []


func ejecutar() -> void:
	_sonido = autoload("Sonido")
	_catalogo = autoload("Catalogo")
	_estado = autoload("EstadoJuego")
	_estado.ruta_guardado = "user://prueba_sonido.json"
	_sonido.grito_iniciado.connect(func(id: StringName, herido: bool) -> void: _oidos.append(String(id) + (" herido" if herido else "")))
	_prueba_archivos()
	await _prueba_turnos()
	await _prueba_musica()
	_estado.nueva_partida(_estado.PERSONAJE_HOMBRE, "Prueba")
	await _prueba_hoja()
	await _prueba_combate()
	_estado.ruta_guardado = _estado.RUTA_GUARDADO_POR_DEFECTO


func _existe(carpeta: String, nombre: String) -> bool:
	return ResourceLoader.exists("res://assets/audio/%s/%s.wav" % [carpeta, nombre])


func _prueba_archivos() -> void:
	for id: StringName in _catalogo.ids_especies():
		if comprobar(_existe("gritos", id), "%s tiene su grito" % id):
			var largo: float = (load("res://assets/audio/gritos/%s.wav" % id) as AudioStreamWAV).get_length()
			comprobar(largo > 0.5 and largo < 2.5, "El grito de %s dura lo justo (%.1f s)" % [id, largo])
	# Todos los sonidos que se piden en el código existen.
	var pedido: RegEx = RegEx.create_from_string("Sonido\\.(musica|ambiente|efecto|suceso|grito)\\(([^)]*)")
	var nombre: RegEx = RegEx.create_from_string("&\"(\\w+)\"")
	var carpetas: Dictionary[String, String] = {"musica": "musica", "ambiente": "ambiente", "efecto": "efectos", "suceso": "ambiente", "grito": "gritos"}
	var vistos: int = 0
	for ruta: String in _guiones("res://scripts"):
		for uso: RegExMatch in pedido.search_all(FileAccess.get_file_as_string(ruta)):
			for pieza: RegExMatch in nombre.search_all(uso.get_string(2)):
				vistos += 1
				comprobar(_existe(carpetas[uso.get_string(1)], pieza.get_string(1)), "%s pide un sonido que existe: %s" % [ruta.get_file(), pieza.get_string(1)])
	comprobar(vistos > 30, "Se revisaron los sonidos del código (%d)" % vistos)
	# Cada ataque tiene su sonido y su animación.
	var animacion: Node = load("res://scripts/combate/animacion_ataque.gd").new()
	for archivo: String in ResourceLoader.list_directory("res://data/movimientos"):
		var id: String = archivo.get_basename()
		comprobar(_existe("efectos", "ataque_" + id) and animacion.has_method("_" + id), "%s tiene su sonido y su animación" % id)
	animacion.free()
	for sonidos: Array in _sonido.ESCENAS.values() + load("res://scripts/cinematicas/final.gd").SONIDOS.values():
		for i: int in 2:
			if sonidos[i] != &"":
				var carpeta: String = ["musica", "ambiente"][i]
				var audio: AudioStreamWAV = load("res://assets/audio/%s/%s.wav" % [carpeta, sonidos[i]])
				comprobar(audio != null and audio.loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s se repite" % sonidos[i])
	comprobar(absf(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Ambiente"))) - VOLUMEN_AMBIENTE) < 0.01, "El ambiente suena al 75 %")


func _guiones(carpeta: String) -> PackedStringArray:
	var rutas: PackedStringArray = []
	for archivo: String in DirAccess.get_files_at(carpeta):
		if archivo.ends_with(".gd"):
			rutas.append(carpeta.path_join(archivo))
	for sub: String in DirAccess.get_directories_at(carpeta):
		rutas.append_array(_guiones(carpeta.path_join(sub)))
	return rutas


## El segundo grito espera a que acabe el primero, y el de dolor es más lento.
func _prueba_turnos() -> void:
	_oidos.clear()
	var inicio: int = Time.get_ticks_msec()
	_sonido.grito(&"veloraz")
	_sonido.grito(&"trice", true)
	comprobar(str(_oidos) == str(["veloraz"]), "Solo suena un grito a la vez")
	await _hasta(func() -> bool: return _oidos.size() == 2)
	comprobar(str(_oidos) == str(["veloraz", "trice herido"]), "El segundo suena después")
	var espera: float = (Time.get_ticks_msec() - inicio) / 1000.0
	var largo: float = (load("res://assets/audio/gritos/veloraz.wav") as AudioStreamWAV).get_length()
	comprobar(espera > largo * 0.8, "El segundo espera a que termine el primero (%.2f de %.2f s)" % [espera, largo])
	comprobar(_sonido._gritos.pitch_scale < 0.8, "El grito de dolor es más lento")
	_sonido.callar_gritos()


func _prueba_musica() -> void:
	_sonido.escena("nivel_4_cueva")
	comprobar(_sonido.musica_actual == &"volcan" and _sonido.ambiente_actual == &"lava", "La cueva tiene su música y la lava")
	await _hasta(func() -> bool: return _sonido._musica.playing and _sonido._ambiente.playing)
	_sonido.escena("nivel_0_prado")
	await _hasta(func() -> bool: return _sonido._musica.stream.resource_path.ends_with("prado.wav"))
	comprobar(_sonido._musica.playing and is_zero_approx(_sonido._musica.volume_db), "La canción nueva suena a su volumen")
	_sonido.escena("")
	await _hasta(func() -> bool: return not _sonido._musica.playing)
	comprobar(not _sonido._ambiente.playing, "Se puede dejar todo en silencio")


func _prueba_hoja() -> void:
	_oidos.clear()
	var hoja: Node = load("res://scripts/ui/hoja_dino.gd").new()
	root.add_child(hoja)
	hoja.mostrar(_estado.crear_dino(&"mozza"))
	comprobar(str(_oidos) == str(["mozza"]), "El dino grita al ver su hoja de datos")
	_sonido.callar_gritos()
	hoja.queue_free()
	await process_frame


## Rival, luego jugador; al caer el rival, su grito de dolor; y después el que entra.
func _prueba_combate() -> void:
	_oidos.clear()
	_sonido.musica(&"aldea")
	Engine.time_scale = 4.0
	var fuerte: DinoInstancia = _estado.crear_dino(&"t_rey")
	fuerte.stats["atq"] = 900
	fuerte.stats["atqe"] = 900
	fuerte.stats["vel"] = 900
	var rivales: Array[DinoInstancia] = [_estado.crear_dino(&"trice"), _estado.crear_dino(&"parasiphon")]
	for dino: DinoInstancia in rivales:
		dino.ps_actual = 1
	var pantalla: Node = (load(ESCENA_COMBATE) as PackedScene).instantiate()
	root.add_child(pantalla)
	var resultado: Array[int] = [-1]
	pantalla.combate_finalizado.connect(func(r: int) -> void: resultado[0] = r)
	pantalla.combatir([fuerte] as Array[DinoInstancia], rivales, {"nombre_entrenador": "Rival"})
	comprobar(_sonido.musica_actual == &"combate", "El combate tiene su música")
	var hubo_victoria: Array[bool] = [false]
	for i: int in MAX_CUADROS:
		hubo_victoria[0] = hubo_victoria[0] or _sonido.musica_actual == &"victoria"
		if resultado[0] >= 0:
			break
		# Sin prisa: cada grito tiene tiempo de sonar.
		if _sonido._gritos.playing or not _sonido._cola.is_empty():
			await process_frame
		elif pantalla.caja_texto.esperando or pantalla.menu_acciones.activo or pantalla.menu_movimientos.activo:
			await _tocar(&"aceptar")
		else:
			await process_frame
	Engine.time_scale = 1.0
	comprobar(resultado[0] == MotorCombate.Resultado.VICTORIA and hubo_victoria[0], "Al ganar suena la música de victoria")
	comprobar(str(_oidos) == str(["trice", "t_rey", "trice herido", "parasiphon", "parasiphon herido"]), "Orden de los gritos: %s" % [_oidos])
	comprobar(_sonido.musica_actual == &"aldea", "Después vuelve la música del mapa")
	pantalla.queue_free()
	await process_frame


func _hasta(condicion: Callable) -> void:
	for i: int in MAX_CUADROS:
		if condicion.call():
			return
		await process_frame
	comprobar(false, "Se cumplió la condición esperada antes del límite")


func _tocar(accion: StringName) -> void:
	for pulsada: bool in [true, false]:
		var evento: InputEventAction = InputEventAction.new()
		evento.action = accion
		evento.pressed = pulsada
		Input.parse_input_event(evento)
		await process_frame
		await process_frame
