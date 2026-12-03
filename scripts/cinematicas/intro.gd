extends Control
## Cinemática inicial (GDD 2.1): 4 imágenes con subtítulos y una animación final en paralaje.
## `aceptar` completa el subtítulo y pasa a la siguiente; mantenido (o `menu`) la salta entera.

const ESCENA_SIGUIENTE: String = "res://scenes/ui/elegir_personaje.tscn"
## Las imágenes miden 272 px de ancho: la cámara se desliza lo que sobra de la pantalla.
const ESCENAS: Array[Dictionary] = [
	{"imagen": preload("res://assets/sprites/cinematica/intro_1.png"),
		"ambiente": &"pajaros", "grito": &"parasiphon", "texto": "Érase una vez, en una época muy antigua,"},
	{"imagen": preload("res://assets/sprites/cinematica/intro_2.png"),
		"ambiente": &"fuego", "texto": "cuando por azares de la vida los homínidos evolucionaron millones de años antes…"},
	{"imagen": preload("res://assets/sprites/cinematica/intro_3.png"),
		"ambiente": &"viento", "grito": &"t_rey", "efecto": &"ataque_lanzallamas", "texto": "Estos seres razonantes encontraron que los dinosaurios se valían de los elementos naturales…"},
	{"imagen": preload("res://assets/sprites/cinematica/intro_4.png"),
		"ambiente": &"viento", "grito": &"carnivex", "texto": "…y los usaron a su conveniencia."},
	{"ambiente": &"lava", "texto": "Ahora todos tienen su propio monstruo para luchar y defenderse en este mundo cambiante."},
]
const CAPAS: Array[Texture2D] = [
	preload("res://assets/sprites/cinematica/intro_5_cielo.png"),
	preload("res://assets/sprites/cinematica/intro_5_lejos.png"),
	preload("res://assets/sprites/cinematica/intro_5_medio.png"),
	preload("res://assets/sprites/cinematica/intro_5_frente.png"),
]
const CAPA_VOLCANES: int = 1
const CRATERES: Array[Vector2] = [Vector2(69, 31), Vector2(233, 31)]
const VENTANA: Vector2 = Vector2(240, 112)
const COLOR_TEXTO: Color = Color("#F4EAD8")
const LETRAS_POR_SEGUNDO: float = 32.0
const SEGUNDOS_IMAGEN: float = 7.0
const SEGUNDOS_ANIMACION: float = 11.0
const SEGUNDOS_TRAS_TEXTO: float = 2.2
const SEGUNDOS_FUNDIDO: float = 0.4
const SEGUNDOS_MANTENER: float = 0.7

## Escena que se está mostrando (0 a 4).
var indice: int = -1
var _ventana: Control
var _capas: Array[Sprite2D] = []
var _texto: Label
var _cortina: ColorRect
var _tiempo: float = 0.0
var _duracion: float = SEGUNDOS_IMAGEN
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
	for capa: Sprite2D in _capas:
		capa.queue_free()
	_capas.clear()
	var texturas: Array[Texture2D] = []
	if ESCENAS[i].has("imagen"):
		texturas.append(ESCENAS[i]["imagen"])
		_duracion = SEGUNDOS_IMAGEN
	else:
		texturas = CAPAS
		_duracion = SEGUNDOS_ANIMACION
	for textura: Texture2D in texturas:
		var capa: Sprite2D = Sprite2D.new()
		capa.texture = textura
		capa.centered = false
		_ventana.add_child(capa)
		_capas.append(capa)
	if texturas.size() > 1:
		for crater: Vector2 in CRATERES:
			_capas[CAPA_VOLCANES].add_child(_particulas(crater, true))
			_capas[CAPA_VOLCANES].add_child(_particulas(crater, false))
	_texto.text = ESCENAS[i]["texto"]
	_texto.visible_characters = 0
	_mover_capas()
	Sonido.ambiente(ESCENAS[i]["ambiente"])
	Sonido.callar_gritos()
	if ESCENAS[i].has("grito"):
		Sonido.grito(ESCENAS[i]["grito"])
	if ESCENAS[i].has("efecto"):
		Sonido.efecto(ESCENAS[i]["efecto"])


## Humo que sube del cráter o chispas de lava que saltan.
func _particulas(crater: Vector2, humo: bool) -> CPUParticles2D:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.position = crater
	p.show_behind_parent = humo
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(5, 1)
	p.direction = Vector2(0.25, -1)
	p.spread = 12.0 if humo else 32.0
	p.amount = 22 if humo else 14
	p.lifetime = 3.2 if humo else 1.1
	p.preprocess = p.lifetime
	p.gravity = Vector2(4, 0) if humo else Vector2(0, 60)
	p.initial_velocity_min = 10.0 if humo else 26.0
	p.initial_velocity_max = 15.0 if humo else 44.0
	p.scale_amount_min = 4.0 if humo else 1.0
	p.scale_amount_max = 9.0 if humo else 2.0
	var colores: Gradient = Gradient.new()
	colores.set_color(0, Color("#7A6258") if humo else Color("#FFE07A"))
	colores.set_color(1, Color(0.62, 0.5, 0.45, 0.0) if humo else Color("#D8401E"))
	p.color_ramp = colores
	return p


func _process(delta: float) -> void:
	_tiempo += delta
	_mover_capas()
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


func _mover_capas() -> void:
	var t: float = clampf(_tiempo / _duracion, 0.0, 1.0)
	if indice % 2 == 1:
		t = 1.0 - t
	for capa: Sprite2D in _capas:
		capa.position.x = -roundf((capa.texture.get_width() - VENTANA.x) * t)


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
