class_name CinematicaFinal
extends Control
## Los dos finales (GDD 7.8). El bueno o el malo, según la bandera que dejó el combate contra
## Sekita. Al terminar vuelve al título; "Continuar" la repite. `aceptar` acorta las esperas.

const ESCENA_TITULO: String = "res://scenes/ui/titulo.tscn"
const PRADO: Texture2D = preload("res://assets/sprites/mapas/nivel_0_prado.png")
const ATARDECER: Texture2D = preload("res://assets/sprites/cinematica/final_atardecer.png")
const DESTROZADO: Texture2D = preload("res://assets/sprites/cinematica/final_destrozado.png")
const ESQUELETO: Texture2D = preload("res://assets/sprites/mapas/objetos/esqueleto_bolsa.png")
const PERSONAJES: Dictionary[String, Texture2D] = {
	"hombre": preload("res://assets/sprites/personajes/hombre.png"),
	"mujer": preload("res://assets/sprites/personajes/mujer.png"),
}
const CUADRO: Vector2 = Vector2(24, 32)
const FILA_ABAJO: int = 0
const FILA_ESPALDA: int = 1
## Sentado: de espaldas y sin las piernas.
const ALTO_SENTADO: float = 24.0

## Textos copiados tal cual de la historia.
const TEXTO_GRACIAS: String = "GRACIAS POR JUGAR ESTA AVENTURA"
const TEXTO_VIVE: String = "Ahora ve y vive la tuya"
const TEXTO_CAYO: String = "El MUNDO CAYO"
const TEXTOS_CAYO: String = "Sekita se adueño de todo y lo destrozo…\nSuerte en el próximo intento."

const BASE_ESQUELETO: Vector2 = Vector2(144, 94)
const TINTE_TARDE: Color = Color(1.0, 0.7, 0.52)
const TINTE_DINOS: Color = Color(0.92, 0.74, 0.68)
## Sitio de cada dino del equipo en el atardecer: centro y base. Todos miran hacia el sol. Los
## que pasan de CERCA quedan más lejos, a la mitad de tamaño, para no taparlo.
const SITIOS: Array[Vector2] = [Vector2(42, 146), Vector2(198, 146), Vector2(92, 112), Vector2(154, 112)]
const CERCA: int = 2
const COLOR_TEXTO: Color = Color("#FFF6D8")
const COLOR_SOMBRA: Color = Color("#3A1E34")
const SEGUNDOS_PASO: float = 0.28

## Para las pruebas.
var bueno: bool = false
var terminado: bool = false
var _escena: Node2D
var _cortina: ColorRect
var _adelantar: bool = false


func _ready() -> void:
	bueno = EstadoJuego.bandera(EstadoJuego.BANDERA_FINAL_BUENO)
	_escena = Node2D.new()
	add_child(_escena)
	_cortina = ColorRect.new()
	_cortina.color = Color.BLACK
	_cortina.size = Vector2(240, 160)
	add_child(_cortina)
	if bueno:
		await _final_bueno()
	else:
		await _final_malo()
	await _esperar_aceptar()
	terminado = true
	await Transicion.cambiar_escena(ESCENA_TITULO)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"aceptar") and not Transicion.ocupada:
		_adelantar = true


## El personaje vuelve al prado y se sienta junto al esqueleto; después, el atardecer.
func _final_bueno() -> void:
	_poner(PRADO)
	_objeto(ESQUELETO, BASE_ESQUELETO)
	var persona: Sprite2D = _persona(FILA_ABAJO, Vector2(120, 10))
	await _fundir(0.0, 0.8)
	_escena.create_tween().tween_property(_escena, "modulate", TINTE_TARDE, 4.0)
	for i: int in 5:
		persona.region_rect.position.x = CUADRO.x * (1 + i % 2)
		var paso: Tween = create_tween()
		paso.tween_property(persona, "position:y", persona.position.y + 16.0, SEGUNDOS_PASO)
		await paso.finished
	persona.region_rect.position.x = 0.0
	await _pausa(0.5)
	_sentar(persona)
	await _pausa(2.2)
	await _fundir(1.0, 1.0)

	_vaciar()
	_poner(ATARDECER)
	var dinos: Array[DinoInstancia] = EstadoJuego.equipo.filter(func(d: DinoInstancia) -> bool: return d.tipo() != Movimiento.TIPO_TIERRA)
	for i: int in range(mini(dinos.size(), SITIOS.size()) - 1, -1, -1):
		var textura: Texture2D = dinos[i].especie.sprite_frente
		var dino: Sprite2D = _objeto(textura if i < CERCA else _a_la_mitad(textura), SITIOS[i])
		dino.flip_h = SITIOS[i].x < 120.0
		dino.modulate = TINTE_DINOS
	_objeto(ESQUELETO, Vector2(136, 152)).modulate = TINTE_DINOS
	var sentado: Sprite2D = _persona(FILA_ESPALDA, Vector2(110, 152))
	sentado.modulate = TINTE_DINOS
	_sentar(sentado)
	await _fundir(0.0, 1.4)
	await _pausa(1.0)
	await _mostrar(_letrero(TEXTO_GRACIAS, 1.0, 2))
	await _pausa(0.8)
	await _mostrar(_letrero(TEXTO_VIVE, 48.0, 1))


## El prado destrozado, el personaje tendido junto al esqueleto y la oscuridad.
func _final_malo() -> void:
	_poner(DESTROZADO)
	_objeto(ESQUELETO, BASE_ESQUELETO)
	var persona: Sprite2D = _persona(FILA_ABAJO, Vector2.ZERO)
	persona.region_rect.size.y = 30.0   # sin la sombra de los pies
	persona.centered = true
	persona.offset = Vector2.ZERO
	persona.rotation = -PI / 2.0
	persona.position = Vector2(146, 106)
	await _fundir(0.0, 1.6)
	await _pausa(2.5)
	await _fundir(1.0, 3.0)
	await _pausa(0.6)
	await _mostrar(_letrero(TEXTO_CAYO, 50.0, 2))
	await _pausa(0.8)
	await _mostrar(_letrero(TEXTOS_CAYO, 82.0, 1))


# ------------------------------------------------------------------ piezas

func _poner(textura: Texture2D) -> void:
	var fondo: Sprite2D = Sprite2D.new()
	fondo.texture = textura
	fondo.centered = false
	_escena.add_child(fondo)


func _objeto(textura: Texture2D, base: Vector2) -> Sprite2D:
	_sombra(base, textura.get_width() * 0.4)
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = textura
	sprite.centered = false
	sprite.position = base - Vector2(floorf(textura.get_width() / 2.0), textura.get_height())
	_escena.add_child(sprite)
	return sprite


## Promedia los píxeles de 2 en 2 y deja el borde sin medios tonos.
func _a_la_mitad(textura: Texture2D) -> Texture2D:
	var imagen: Image = textura.get_image()
	if imagen.is_compressed():
		imagen.decompress()
	imagen.convert(Image.FORMAT_RGBA8)
	imagen.resize(imagen.get_width() / 2, imagen.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	for y: int in imagen.get_height():
		for x: int in imagen.get_width():
			var color: Color = imagen.get_pixel(x, y)
			color.a = 1.0 if color.a > 0.45 else 0.0
			imagen.set_pixel(x, y, color)
	return ImageTexture.create_from_image(imagen)


func _sombra(base: Vector2, medio: float) -> void:
	var puntos: PackedVector2Array = []
	for i: int in 16:
		puntos.append(base + Vector2(cos(i * TAU / 16.0) * medio, sin(i * TAU / 16.0) * 3.0 - 1.0))
	var sombra: Polygon2D = Polygon2D.new()
	sombra.polygon = puntos
	sombra.color = Color(0.08, 0.08, 0.1, 0.35)
	_escena.add_child(sombra)


## El personaje del jugador; `base` = donde apoya los pies.
func _persona(fila: int, base: Vector2) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = PERSONAJES.get(EstadoJuego.personaje, PERSONAJES["hombre"])
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2(0, fila * CUADRO.y), CUADRO)
	sprite.centered = false
	sprite.offset = Vector2(-CUADRO.x / 2.0, -CUADRO.y)
	sprite.position = base
	_escena.add_child(sprite)
	return sprite


func _sentar(persona: Sprite2D) -> void:
	persona.region_rect = Rect2(0, FILA_ESPALDA * CUADRO.y, CUADRO.x, ALTO_SENTADO)
	persona.offset.y = -ALTO_SENTADO


func _letrero(texto: String, y: float, escala: int) -> Label:
	var letrero: Label = Label.new()
	letrero.scale = Vector2(escala, escala)
	letrero.position = Vector2(4, y)
	letrero.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	letrero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letrero.size = Vector2(232.0 / escala, 13)
	letrero.text = texto
	letrero.add_theme_color_override(&"font_color", COLOR_TEXTO)
	letrero.add_theme_color_override(&"font_shadow_color", COLOR_SOMBRA)
	letrero.add_theme_constant_override(&"shadow_offset_x", 1)
	letrero.add_theme_constant_override(&"shadow_offset_y", 1)
	letrero.add_theme_constant_override(&"line_spacing", -2 if escala > 1 else 1)
	letrero.modulate.a = 0.0
	add_child(letrero)
	return letrero


func _vaciar() -> void:
	for hijo: Node in _escena.get_children():
		hijo.queue_free()
	_escena.modulate = Color.WHITE


# ------------------------------------------------------------------ tiempo

func _mostrar(letrero: Label) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(letrero, "modulate:a", 1.0, 0.8)
	await tween.finished


func _fundir(alfa: float, segundos: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_cortina, "modulate:a", alfa, segundos)
	await tween.finished


func _pausa(segundos: float) -> void:
	_adelantar = false
	var tiempo: float = 0.0
	while tiempo < segundos and not _adelantar:
		await get_tree().process_frame
		tiempo += get_process_delta_time()


func _esperar_aceptar() -> void:
	_adelantar = false
	while not _adelantar:
		await get_tree().process_frame
