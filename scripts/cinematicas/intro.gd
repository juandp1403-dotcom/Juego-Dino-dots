extends Control
## Cinemática inicial (GDD 2.1): 6 escenas animadas (EscenaIntro) con subtítulos.
## `aceptar` completa el subtítulo y pasa a la siguiente; mantenido (o `menu`) la salta entera.

const ESCENA_SIGUIENTE: String = "res://scenes/ui/elegir_personaje.tscn"
const ESCENAS: Array[Dictionary] = [
	{"ambiente": &"pajaros", "segundos": 8.5, "texto": "Érase una vez, en una época muy antigua,"},
	{"ambiente": &"fuego", "segundos": 7.5, "texto": "cuando por azares de la vida los homínidos evolucionaron millones de años antes…"},
	{"ambiente": &"viento", "segundos": 8.5, "texto": "Estos seres razonantes encontraron que los dinosaurios se valían de los elementos naturales…"},
	{"ambiente": &"pajaros", "segundos": 13.0, "texto": "…y los usaron a su conveniencia."},
	{"ambiente": &"lava", "segundos": 9.0, "texto": "Ahora todos tienen su propio monstruo para luchar y defenderse…"},
	{"ambiente": &"viento", "segundos": 10.5, "texto": "…en este mundo cambiante."},
]
const VENTANA: Vector2 = EscenarioIntro.VENTANA
const COLOR_TEXTO: Color = Color("#F4EAD8")
const LETRAS_POR_SEGUNDO: float = 32.0
const SEGUNDOS_TRAS_TEXTO: float = 2.2
const SEGUNDOS_FUNDIDO: float = 0.4
const SEGUNDOS_MANTENER: float = 0.7

## Escena que se está mostrando (0 a 5).
var indice: int = -1
var _ventana: Control
var _escena: EscenaIntro
var _texto: Label
var _cortina: ColorRect
var _tiempo: float = 0.0
var _duracion: float = 1.0
var _sostenido: float = -1.0
var _avanzar: bool = false
var _saltar: bool = false


func _ready() -> void:
	var fondo: ColorRect = ColorRect.new()
	fondo.color = Color.BLACK
	fondo.size = Vector2(240, 160)
	add_child(fondo)
	_ventana = Control.new()
	_ventana.size = VENTANA
	_ventana.clip_contents = true
	add_child(_ventana)
	_cortina = ColorRect.new()
	_cortina.color = Color.BLACK
	_cortina.size = VENTANA
	add_child(_cortina)
	_texto = Label.new()
	_texto.position = Vector2(8, 115)
	_texto.size = Vector2(224, 28)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.add_theme_color_override(&"font_color", COLOR_TEXTO)
	add_child(_texto)
	var ayuda: Label = Label.new()
	ayuda.text = "Z: seguir   Esc: saltar"
	ayuda.position = Vector2(0, 146)
	ayuda.size = Vector2(234, 13)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ayuda.add_theme_color_override(&"font_color", Color(COLOR_TEXTO, 0.45))
	add_child(ayuda)
	_reproducir()


func _reproducir() -> void:
	for i: int in ESCENAS.size():
		_preparar(i)
		await _fundir(0.0)
		await _escribir()
		await _esperar_fin()
		if _saltar:
			break
		await _fundir(1.0)
	Sonido.ambiente(&"")
	while Transicion.ocupada:
		await get_tree().process_frame
	Transicion.cambiar_escena(ESCENA_SIGUIENTE)


func _preparar(i: int) -> void:
	indice = i
	_tiempo = 0.0
	_avanzar = false
	if _escena != null:
		_escena.queue_free()
	Sonido.callar_gritos()
	Sonido.ambiente(ESCENAS[i]["ambiente"])
	_duracion = ESCENAS[i]["segundos"]
	_escena = EscenaIntro.new(i)
	_ventana.add_child(_escena)
	_escena.mover(0.0)
	_texto.text = ESCENAS[i]["texto"]
	_texto.visible_characters = 0


func _process(delta: float) -> void:
	_tiempo += delta
	_escena.mover(clampf(_tiempo / _duracion, 0.0, 1.0))
	if Transicion.ocupada:
		return
	if Input.is_action_just_pressed(&"menu"):
		_saltar = true
	if Input.is_action_just_pressed(&"aceptar"):
		_sostenido = 0.0
	elif _sostenido >= 0.0 and Input.is_action_pressed(&"aceptar"):
		_sostenido += delta
		if _sostenido >= SEGUNDOS_MANTENER:
			_saltar = true
	elif _sostenido >= 0.0:
		_sostenido = -1.0
		_avanzar = true


func _fundir(alfa: float) -> void:
	var inicio: float = _cortina.modulate.a
	var t: float = 0.0
	while t < 1.0 and not _saltar:
		await get_tree().process_frame
		t = minf(1.0, t + get_process_delta_time() / SEGUNDOS_FUNDIDO)
		_cortina.modulate.a = lerpf(inicio, alfa, t)


func _escribir() -> void:
	var total: int = _texto.get_total_character_count()
	var progreso: float = 0.0
	_avanzar = false
	while progreso < total and not _saltar and not _avanzar:
		await get_tree().process_frame
		progreso += LETRAS_POR_SEGUNDO * get_process_delta_time()
		_texto.visible_characters = mini(total, int(progreso))
	_texto.visible_characters = -1
	_avanzar = false


## Espera a que termine el movimiento (y un momento para leer), o a `aceptar`.
func _esperar_fin() -> void:
	var lectura: float = 0.0
	while not _saltar and not _avanzar and (_tiempo < _duracion or lectura < SEGUNDOS_TRAS_TEXTO):
		await get_tree().process_frame
		lectura += get_process_delta_time()
