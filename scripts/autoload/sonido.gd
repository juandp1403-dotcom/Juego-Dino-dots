extends Node
## Autoload Sonido: música, gritos de los dinos, efectos y ruidos de ambiente (GDD 15.1).
## Los volúmenes están en los canales de default_bus_layout.tres (Ambiente, al 75 %).
##   Sonido.escena("nivel_0_prado")   # su música y su ambiente
##   Sonido.musica(&"combate")        # cambia de canción; si ya suena, sigue (&"" = silencio)
##   Sonido.ambiente(&"lava")         # igual, con el ruido de fondo
##   Sonido.grito(&"t_rey")           # espera su turno: los gritos nunca se mezclan
##   Sonido.efecto(&"golpe")
##   Sonido.suceso(&"temblor", 1.6)   # ruido de una cinemática (opcional: cuánto dura)

signal grito_iniciado(id: StringName, herido: bool)

const RUTA: String = "res://assets/audio/%s/%s.wav"
const SEGUNDOS_FUNDIDO: float = 0.25
const SILENCIO_DB: float = -40.0
## El grito de un dino derrotado es más lento, y se va apagando.
const TONO_HERIDO: Vector2 = Vector2(0.75, 0.5)
## El navegador no aplica el limitador del canal Master: se baja el volumen para que no sature.
const MASTER_WEB_DB: float = -9.0
## [música, ambiente] de cada escena.
const ESCENAS: Dictionary[String, Array] = {
	"titulo": [&"titulo", &""],
	"nivel_0_prado": [&"prado", &"pajaros"],
	"nivel_1_guanaco": [&"aldea", &"pajaros"],
	"nivel_2_tesos": [&"aldea", &"pajaros"],
	"nivel_3_ladera": [&"volcan", &"viento"],
	"nivel_4_cueva": [&"volcan", &"lava"],
	"nivel_5_cima": [&"volcan", &"lava"],
	"nivel_5_postgame": [&"volcan", &"lava"],
}

var musica_actual: StringName = &""
var ambiente_actual: StringName = &""

var _musica: AudioStreamPlayer
var _ambiente: AudioStreamPlayer
var _gritos: AudioStreamPlayer
var _fundidos: Dictionary[AudioStreamPlayer, Tween] = {}
var _tween_grito: Tween
## Gritos en espera: [id, herido].
var _cola: Array[Array] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false   # la ventana se cierra con cerrar_juego()
	if OS.has_feature("web"):
		AudioServer.set_bus_volume_db(0, MASTER_WEB_DB)
	_musica = _reproductor(&"Musica")
	_ambiente = _reproductor(&"Ambiente")
	_gritos = _reproductor(&"Gritos")
	_gritos.finished.connect(_siguiente_grito)


func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_CLOSE_REQUEST:
		cerrar_juego()


func _exit_tree() -> void:
	callar_todo()
	OS.delay_msec(80)


func callar_todo() -> void:
	_cola.clear()
	for tween: Tween in _fundidos.values():
		tween.kill()
	for reproductor: Node in get_children():
		(reproductor as AudioStreamPlayer).stop()


## El servidor de audio necesita unos cuadros para soltar lo que suena antes de salir.
func cerrar_juego() -> void:
	callar_todo()
	await get_tree().create_timer(0.15, true, false, true).timeout
	get_tree().quit()


func escena(nombre: String) -> void:
	var sonidos: Array = ESCENAS.get(nombre, [&"", &""])
	musica(sonidos[0])
	ambiente(sonidos[1])


func musica(nombre: StringName) -> void:
	if nombre != musica_actual:
		musica_actual = nombre
		_cambiar(_musica, "musica", nombre)


func ambiente(nombre: StringName) -> void:
	if nombre != ambiente_actual:
		ambiente_actual = nombre
		_cambiar(_ambiente, "ambiente", nombre)


func efecto(nombre: StringName) -> void:
	_suelto(load(RUTA % ["efectos", nombre]), &"Efectos")


func suceso(nombre: StringName, segundos: float = 0.0) -> void:
	var reproductor: AudioStreamPlayer = _suelto(load(RUTA % ["ambiente", nombre]), &"Ambiente")
	if segundos > 0.0:
		var tween: Tween = reproductor.create_tween()
		tween.tween_interval(segundos)
		tween.tween_property(reproductor, "volume_db", SILENCIO_DB, SEGUNDOS_FUNDIDO)
		tween.tween_callback(reproductor.queue_free)


func grito(id: StringName, herido: bool = false) -> void:
	_cola.append([id, herido])
	if not _gritos.playing:
		_siguiente_grito()


## Corta el grito que suena y olvida los que esperan.
func callar_gritos() -> void:
	_cola.clear()
	_gritos.stop()


func _siguiente_grito() -> void:
	if _tween_grito != null:
		_tween_grito.kill()
	if _cola.is_empty():
		return
	var turno: Array = _cola.pop_front()
	_gritos.stream = load(RUTA % ["gritos", turno[0]])
	_gritos.pitch_scale = TONO_HERIDO.x if turno[1] else 1.0
	_gritos.play()
	if turno[1]:
		_tween_grito = create_tween()
		_tween_grito.tween_property(_gritos, "pitch_scale", TONO_HERIDO.y, _gritos.stream.get_length() / TONO_HERIDO.y)
	grito_iniciado.emit(turno[0], turno[1])


func _reproductor(canal: StringName) -> AudioStreamPlayer:
	var reproductor: AudioStreamPlayer = AudioStreamPlayer.new()
	reproductor.bus = canal
	add_child(reproductor)
	return reproductor


## Suena una vez y se borra.
func _suelto(sonido: AudioStream, canal: StringName) -> AudioStreamPlayer:
	var reproductor: AudioStreamPlayer = _reproductor(canal)
	reproductor.stream = sonido
	reproductor.finished.connect(reproductor.queue_free)
	reproductor.play()
	return reproductor


## Baja lo que sonaba y empieza lo nuevo.
func _cambiar(reproductor: AudioStreamPlayer, carpeta: String, nombre: StringName) -> void:
	if _fundidos.has(reproductor):
		_fundidos[reproductor].kill()
	var tween: Tween = create_tween()
	_fundidos[reproductor] = tween
	if reproductor.playing:
		tween.tween_property(reproductor, "volume_db", SILENCIO_DB, SEGUNDOS_FUNDIDO)
	tween.tween_callback(func() -> void:
		reproductor.stop()
		if nombre != &"":
			reproductor.volume_db = 0.0
			reproductor.stream = load(RUTA % [carpeta, nombre])
			reproductor.play())
