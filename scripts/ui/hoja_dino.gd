class_name HojaDino
extends Panel
## Datos de un dino: su carta a la derecha y, a la izquierda, nombre, tipo y ataques.
## `aceptar` sobre un ataque muestra lo que hace; `cancelar` vuelve atrás.
## Uso:  var hoja: HojaDino = HojaDino.new(); padre.add_child(hoja); hoja.mostrar(dino)
##       await hoja.cerrada; hoja.queue_free()

signal cerrada

const ESTADISTICAS: Array[String] = ["atq", "def", "vel", "atqe", "defe"]
const ANCHO: float = 150.0
const ALTO_ATAQUE: float = 16.0
const Y_ATAQUES: float = 44.0
const RECT_DETALLE: Rect2 = Rect2(5, 42, 152, 113)
const FONDO_CARTA: Rect2 = Rect2(160, 6, 74, 148)
const COLOR_CLARO: Color = Color("#FFF6E0")
const TEXTO_AYUDA: String = "Z: ver ataque   X: volver"

## Para las pruebas: la lista de ataques y el detalle abierto (o null).
var lista: MenuOpciones
var detalle: Panel = null
var _dino: DinoInstancia
var _abierta: bool = false


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(240, 160)


func mostrar(dino: DinoInstancia) -> void:
	_dino = dino
	var color: Color = CartaDino.color_de_tipo(dino.tipo())
	# Nombre en grande (si cabe) sobre una banda del color de su tipo.
	_banda(self, Rect2(6, 6, ANCHO, 22), color)
	var nombre: Label = _etiqueta(self, dino.nombre_mayusculas(), Vector2(11, 10), COLOR_CLARO)
	var ancho: float = nombre.get_theme_font(&"font").get_string_size(nombre.text, HORIZONTAL_ALIGNMENT_LEFT, -1, nombre.get_theme_font_size(&"font_size")).x
	if ancho * 2.0 <= ANCHO - 8.0:
		nombre.scale = Vector2(2, 2)
		nombre.position = Vector2(11, 4)
	insignia(self, dino.tipo(), Vector2(6, 30))
	_etiqueta(self, "PS %d/%d" % [dino.ps_actual, dino.ps_max()], Vector2(60, 29))
	var barra: BarraPS = BarraPS.new()
	barra.position = Vector2(112, 33)
	barra.size = Vector2(43, 5)
	add_child(barra)
	barra.fijar(dino.ps_actual, dino.ps_max())

	var movimientos: Array[Movimiento] = dino.movimientos()
	var nombres: PackedStringArray = []
	for i: int in movimientos.size():
		var mov: Movimiento = movimientos[i]
		var fila: Panel = Panel.new()
		fila.theme_type_variation = &"Fila"
		fila.position = Vector2(6, Y_ATAQUES + i * ALTO_ATAQUE)
		fila.size = Vector2(ANCHO, ALTO_ATAQUE - 1.0)
		add_child(fila)
		_banda(fila, Rect2(1, 1, 4, ALTO_ATAQUE - 3.0), CartaDino.color_de_tipo(mov.tipo))
		var pa: Label = _etiqueta(fila, "%d/%d" % [dino.pa_actuales[i], mov.pa_max], Vector2(ANCHO - 44, 1))
		pa.size = Vector2(40, 13)
		pa.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		nombres.append(mov.nombre)
	lista = MenuOpciones.new()
	lista.position = Vector2(13, Y_ATAQUES + 1.0)
	lista.alto_fila = ALTO_ATAQUE
	add_child(lista)
	lista.configurar(nombres, 1)

	for i: int in ESTADISTICAS.size():
		var stat: String = ESTADISTICAS[i]
		_etiqueta(self, "%s %d" % [DinoEspecie.NOMBRES_STATS[stat], dino.stats.get(stat, 0)], Vector2(8 + (i % 3) * 51, 110 + (i / 3) * 13))
	_etiqueta(self, TEXTO_AYUDA, Vector2(8, 142)).modulate.a = 0.65

	# Fuera del combate, los dinos se ven como cartas.
	_banda(self, FONDO_CARTA, color.lerp(COLOR_CLARO, 0.55))
	var carta: CartaDino = CartaDino.new()
	carta.position = Vector2(161, 30)
	add_child(carta)
	carta.mostrar(dino.especie)
	_abierta = true
	Sonido.callar_gritos()
	Sonido.grito(dino.especie.id)
	_usar()


func esta_abierta() -> bool:
	return _abierta


func _usar() -> void:
	while true:
		var indice: int = await lista.elegir()
		if indice < 0:
			break
		await _ver_ataque(indice)
	_abierta = false
	cerrada.emit()


## Qué hace un ataque: potencia, precisión, PA y efectos.
func _ver_ataque(indice: int) -> void:
	var mov: Movimiento = _dino.movimientos()[indice]
	detalle = Panel.new()
	detalle.position = RECT_DETALLE.position
	detalle.size = RECT_DETALLE.size
	add_child(detalle)
	_banda(detalle, Rect2(5, 5, RECT_DETALLE.size.x - 10, 15), CartaDino.color_de_tipo(mov.tipo))
	_etiqueta(detalle, mov.nombre.to_upper(), Vector2(9, 6), COLOR_CLARO)
	insignia(detalle, mov.tipo, Vector2(6, 23))
	_etiqueta(detalle, "PA %d/%d" % [_dino.pa_actuales[indice], mov.pa_max], Vector2(60, 22))
	_etiqueta(detalle, "Potencia %s" % (str(mov.potencia) if mov.potencia > 0 else "--"), Vector2(7, 36))
	_etiqueta(detalle, "Precisión %d" % mov.precision, Vector2(78, 36))
	var efecto: Label = _etiqueta(detalle, "", Vector2(7, 50))
	efecto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	efecto.size = Vector2(RECT_DETALLE.size.x - 14, 56)
	efecto.text = mov.describir()
	await get_tree().process_frame   # la pulsación que lo abrió no lo cierra
	while true:
		await get_tree().process_frame
		if Input.is_action_just_pressed(&"aceptar") or Input.is_action_just_pressed(&"cancelar"):
			break
	detalle.queue_free()
	detalle = null


## Etiqueta de color con el nombre de un tipo.
static func insignia(padre: Node, tipo: String, posicion: Vector2, ancho: float = 48.0) -> void:
	_banda(padre, Rect2(posicion, Vector2(ancho, 12)), CartaDino.color_de_tipo(tipo))
	var texto: Label = _etiqueta(padre, tipo, posicion - Vector2(0, 1), COLOR_CLARO)
	texto.size = Vector2(ancho, 13)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


static func _banda(padre: Node, rect: Rect2, color: Color) -> void:
	for capa: Array in [[rect, color.darkened(0.4)], [rect.grow(-1), color]]:
		var banda: ColorRect = ColorRect.new()
		banda.position = capa[0].position
		banda.size = capa[0].size
		banda.color = capa[1]
		padre.add_child(banda)


static func _etiqueta(padre: Node, texto: String, posicion: Vector2, color: Color = Color.TRANSPARENT) -> Label:
	var etiqueta: Label = Label.new()
	etiqueta.text = texto
	etiqueta.position = posicion
	if color.a > 0.0:
		etiqueta.add_theme_color_override(&"font_color", color)
	padre.add_child(etiqueta)
	return etiqueta
