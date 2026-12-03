extends CanvasLayer
## Autoload Dialogo: caja de texto del mapa, letra por letra, y preguntas con opciones
## (GDD 12.1). Mientras está abierta, `activo` es true y el jugador no se mueve.
## Uso:  await Dialogo.decir(["Primera página.", "Segunda."])
##       await Dialogo.decir("¡DETENTE!", "Alfi")   # dice quién habla: "Alfi: ¡DETENTE!"
##       var i: int = await Dialogo.preguntar("¿Guardar?", ["SÍ", "NO"])   # -1 = cancelado
##       await Dialogo.subtitulo("Texto centrado sobre la pantalla oscurecida.")

signal abierto
signal cerrado

const RECT_CAJA: Rect2 = Rect2(0, 112, 240, 48)
const MARGEN_OPCIONES: Vector2 = Vector2(6, 5)
const ALTO_FILA: float = 13.0
const SEGUNDOS_FUNDIDO_SUBTITULO: float = 0.5
const COLOR_SUBTITULO: Color = Color("#F4EAD8")

var activo: bool = false
var _caja: CajaTexto
var _panel_opciones: Panel
var _menu: MenuOpciones
var _velo: ColorRect
var _subtitulo: Label
var _indicador_subtitulo: Label


func _ready() -> void:
	layer = 20
	_caja = CajaTexto.new()
	_caja.position = RECT_CAJA.position
	_caja.size = RECT_CAJA.size
	_caja.visible = false
	add_child(_caja)
	_panel_opciones = Panel.new()
	_panel_opciones.visible = false
	add_child(_panel_opciones)
	_menu = MenuOpciones.new()
	_menu.position = MARGEN_OPCIONES
	_menu.alto_fila = ALTO_FILA
	_panel_opciones.add_child(_menu)
	_velo = ColorRect.new()
	_velo.color = Color(0.08, 0.05, 0.03, 0.8)
	_velo.size = Vector2(240, 160)
	_velo.visible = false
	add_child(_velo)
	_subtitulo = Label.new()
	_subtitulo.position = Vector2(16, 40)
	_subtitulo.size = Vector2(208, 80)
	_subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitulo.add_theme_color_override(&"font_color", COLOR_SUBTITULO)
	_velo.add_child(_subtitulo)
	_indicador_subtitulo = Label.new()
	_indicador_subtitulo.text = "▼"
	_indicador_subtitulo.position = Vector2(222, 142)
	_indicador_subtitulo.add_theme_color_override(&"font_color", COLOR_SUBTITULO)
	_velo.add_child(_indicador_subtitulo)


## Muestra los textos uno tras otro y espera a que el jugador los cierre.
func decir(textos: Variant, quien: String = "") -> void:
	var lista: Array = textos if textos is Array else [textos]
	_abrir()
	for texto: Variant in lista:
		await _caja.mostrar(String(texto), 0.0, false, true, quien)
	await _cerrar()


## Escribe la pregunta y muestra las opciones encima de la caja, a la derecha.
## Devuelve el índice elegido, o -1 si se canceló (cuando `permite_cancelar`).
func preguntar(texto: String, opciones: PackedStringArray, permite_cancelar: bool = true, quien: String = "") -> int:
	_abrir()
	await _caja.mostrar(texto, 0.0, false, false, quien)
	var fuente: Font = _caja.get_theme_font(&"font", &"Label")
	var tam: int = _caja.get_theme_font_size(&"font_size", &"Label")
	var ancho: float = 0.0
	for opcion: String in opciones:
		ancho = maxf(ancho, fuente.get_string_size(opcion, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x)
	ancho += MenuOpciones.ANCHO_CURSOR + MARGEN_OPCIONES.x * 2.0 + 2.0
	var alto: float = opciones.size() * ALTO_FILA + MARGEN_OPCIONES.y * 2.0
	_panel_opciones.size = Vector2(ceilf(ancho), alto)
	_panel_opciones.position = Vector2(RECT_CAJA.end.x - _panel_opciones.size.x - 2.0, RECT_CAJA.position.y - alto - 2.0)
	_menu.ancho_columna = ancho
	_menu.permite_cancelar = permite_cancelar
	_menu.indice = 0
	_menu.configurar(opciones, 1)
	_panel_opciones.visible = true
	var eleccion: int = await _menu.elegir()
	_panel_opciones.visible = false
	await _cerrar()
	return eleccion


## Subtítulo (GDD 7.1): texto centrado sobre la pantalla oscurecida. Se cierra con `aceptar`.
func subtitulo(texto: String) -> void:
	activo = true
	abierto.emit()
	_subtitulo.text = texto
	_indicador_subtitulo.visible = false
	_velo.modulate.a = 0.0
	_velo.visible = true
	var tween: Tween = create_tween()
	tween.tween_property(_velo, "modulate:a", 1.0, SEGUNDOS_FUNDIDO_SUBTITULO)
	await tween.finished
	var tiempo: float = 0.0
	while true:
		await get_tree().process_frame
		tiempo += get_process_delta_time()
		_indicador_subtitulo.visible = fmod(tiempo, 1.0) < 0.5
		if Input.is_action_just_pressed(&"aceptar"):
			break
	tween = create_tween()
	tween.tween_property(_velo, "modulate:a", 0.0, SEGUNDOS_FUNDIDO_SUBTITULO)
	await tween.finished
	_velo.visible = false
	await _cerrar()


func _abrir() -> void:
	activo = true
	abierto.emit()
	_caja.limpiar()
	_caja.visible = true


func _cerrar() -> void:
	_caja.visible = false
	# La pulsación que cerró la caja no debe llegar al jugador en el mismo cuadro.
	await get_tree().process_frame
	activo = false
	cerrado.emit()
