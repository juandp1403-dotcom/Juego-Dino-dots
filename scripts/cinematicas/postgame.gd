extends Cinematica
## Inicio del postgame, al pulsar "Continuar" después de un final. Con el final bueno, el jugador
## encuentra la nota de Arctodus y va a la ladera; con el malo, la contraparte toma su equipo y va
## a la cueva. Si ya se ganó el postgame, solo queda volver a ver su cinemática final.

const ESCENA_FINAL: String = "res://scenes/cinematicas/final.tscn"
const ESCENA_LADERA: String = "res://scenes/niveles/nivel_3_ladera.tscn"
const ESCENA_CUEVA: String = "res://scenes/niveles/nivel_4_cueva.tscn"
const DIBUJO: Texture2D = preload("res://assets/sprites/mapas/efectos/arctodus.png")
const SITIO: Vector2 = Vector2(120, 90)

## Textos de la historia, con la ortografía corregida.
const TEXTO_NOTA: String = "Nueva especie de dino legendario: ¡¡¡¡ARCTODUS!!!!\nUn oso de tipo tierra capaz de hacer rendir a los dos legendarios:\n¡¡¡¡Mamuthus y SaberBeast!!!!"
const TEXTO_PRECAUCION: String = "¡¡¡¡PRECAUCIÓN!!!!\n¡¡¡NO INTENTE ATRAPARLO!!!"
const TEXTOS_CONTRAPARTE: Array[String] = ["Oh, no…", "Esto no puede quedarse así, no lo permitiré…"]
const TEXTO_YA_ACABAMOS: String = "Ya acabamos, mejor presiona Aceptar dos veces y veamos la cinemática final"
## Textos redactados para el juego (GDD 15.1).
const TEXTOS_MOCHILA: Array[String] = ["Revisaste la mochila del esqueleto…", "¡Había una nota que no viste la primera vez!"]
const TEXTO_TOMA_EQUIPO: String = "%s tomó el equipo de dinos de %s."

const COLOR_TINTA: Color = Color("#3A2416")
const COLOR_AVISO: Color = Color("#A82A1C")

## Para las pruebas y las capturas.
var nota: Panel


func _ready() -> void:
	super()
	var ruinas: bool = EstadoJuego.bandera(EstadoJuego.BANDERA_FINAL_MALO) and not EstadoJuego.bandera(EstadoJuego.BANDERA_POSTGAME_GANADO)
	Sonido.musica(&"final_triste" if ruinas else &"prado")
	Sonido.ambiente(&"viento" if ruinas else &"pajaros")
	if EstadoJuego.bandera(EstadoJuego.BANDERA_POSTGAME_GANADO):
		await _epilogo()
	elif EstadoJuego.bandera(EstadoJuego.BANDERA_FINAL_MALO):
		await _relevo()
	else:
		await _encontrar_nota()


func _encontrar_nota() -> void:
	_poner(PRADO)
	_objeto(ESQUELETO, BASE_ESQUELETO)
	var persona: Sprite2D = _persona(FILA_ABAJO, SITIO)
	_sentar(persona)
	await _fundir(0.0, 0.8)
	await _pausa(1.2)
	# Se gira hacia el esqueleto, todavía sentado.
	persona.region_rect.position.y = FILA_DERECHA * CUADRO.y
	await _pausa(0.6)
	await Dialogo.decir(TEXTOS_MOCHILA)
	await _mostrar_nota()
	EstadoJuego.curar_equipo()
	await _andar(persona, FILA_ESPALDA, Vector2.UP, 4)
	await _ir_a(ESCENA_LADERA, &"Sur")


## La contraparte llega al prado destrozado y toma el equipo del jugador caído.
func _relevo() -> void:
	_poner(DESTROZADO)
	_objeto(ESQUELETO, BASE_ESQUELETO)
	_tendido(CENTRO_CAIDO)
	var persona: Sprite2D = _persona(FILA_ABAJO, Vector2(120, 32), EstadoJuego.personaje_contraparte())
	await _fundir(0.0, 1.2)
	await _andar(persona, FILA_ABAJO, Vector2.DOWN, 5)
	persona.region_rect.position.y = FILA_DERECHA * CUADRO.y
	await _pausa(0.8)
	await Dialogo.decir(TEXTOS_CONTRAPARTE, EstadoJuego.nombre_contraparte())
	await Dialogo.decir(TEXTO_TOMA_EQUIPO % [EstadoJuego.nombre_contraparte(), EstadoJuego.nombre_jugador])
	EstadoJuego.curar_equipo()
	await _andar(persona, FILA_ESPALDA, Vector2.UP, 5)
	await _ir_a(ESCENA_CUEVA, &"Sur")


func _epilogo() -> void:
	_poner(PRADO)
	_objeto(ESQUELETO, BASE_ESQUELETO)
	_persona(FILA_ABAJO, SITIO, EstadoJuego.personaje_visible())
	await _fundir(0.0, 0.8)
	await Dialogo.decir(TEXTO_YA_ACABAMOS, EstadoJuego.nombre_visible())
	await _ir_a(ESCENA_FINAL, &"")


func _ir_a(escena: String, punto: StringName) -> void:
	EstadoJuego.punto_entrada = punto
	while Transicion.ocupada:
		await get_tree().process_frame
	await Transicion.cambiar_escena(escena)


## La nota, con un dibujo de Arctodus. Se cierra con `aceptar`.
func _mostrar_nota() -> void:
	nota = Panel.new()
	nota.position = Vector2(14, 10)
	nota.size = Vector2(212, 140)
	add_child(nota)
	var dibujo: TextureRect = TextureRect.new()
	dibujo.texture = DIBUJO
	dibujo.position = Vector2(160, 12)
	nota.add_child(dibujo)
	_parrafo(TEXTO_NOTA, Rect2(12, 10, 142, 84), COLOR_TINTA)
	_parrafo(TEXTO_PRECAUCION, Rect2(12, 102, 188, 28), COLOR_AVISO)
	nota.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(nota, "modulate:a", 1.0, 0.4)
	await tween.finished
	await _esperar_aceptar()
	nota.queue_free()


func _parrafo(texto: String, rect: Rect2, color: Color) -> void:
	var etiqueta: Label = Label.new()
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.position = rect.position
	etiqueta.size = rect.size
	etiqueta.text = texto
	etiqueta.add_theme_color_override(&"font_color", color)
	nota.add_child(etiqueta)
