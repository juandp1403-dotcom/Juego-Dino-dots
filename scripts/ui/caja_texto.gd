class_name CajaTexto
extends Panel
## Caja de texto estilo GBA: el texto aparece letra por letra, en páginas de 2 líneas.
## `aceptar` o `cancelar` completan la página; con la página completa, `aceptar` avanza.
## Si se indica `quien` habla, cada página empieza con su nombre en color ("Alfi: …").
## Uso: await caja.mostrar("¡Hola!")

signal texto_terminado

const LETRAS_POR_SEGUNDO: float = 60.0
const LINEAS_POR_PAGINA: int = 2
const MARGEN: Vector2 = Vector2(8, 9)
const SEGUNDOS_AUTOAVANCE: float = 0.6
const PERIODO_PARPADEO: float = 0.5
const COLOR_NOMBRE: Color = Color("#A8321E")

## True mientras espera `aceptar` para pasar el texto (lo usan las pruebas).
var esperando: bool = false
var _etiqueta: Label
var _nombre: Label
var _indicador: Label
var _ancho_texto: float = 0.0


func _ready() -> void:
	_etiqueta = Label.new()
	_etiqueta.position = MARGEN
	_etiqueta.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_etiqueta)
	_nombre = Label.new()   # encima del texto, en el mismo sitio: solo colorea el nombre
	_nombre.position = MARGEN
	_nombre.add_theme_color_override(&"font_color", COLOR_NOMBRE)
	add_child(_nombre)
	_indicador = Label.new()
	_indicador.text = "▼"
	_indicador.visible = false
	add_child(_indicador)
	_ajustar()
	resized.connect(_ajustar)


func _ajustar() -> void:
	if _etiqueta == null:
		return
	_ancho_texto = size.x - MARGEN.x * 2.0 - 6.0
	_etiqueta.size = Vector2(_ancho_texto, size.y - MARGEN.y)
	_indicador.position = Vector2(size.x - MARGEN.x - 4.0, size.y - 16.0)


## Muestra el texto. `ancho` limita el ancho de las líneas (0 = toda la caja).
## Si `auto` es true, la última página avanza sola tras un momento (o con `aceptar`).
## Si `esperar_final` es false, la última página se queda escrita sin esperar (para preguntas).
func mostrar(texto: String, ancho: float = 0.0, auto: bool = false, esperar_final: bool = true, quien: String = "") -> void:
	await get_tree().process_frame  # evita que la pulsación que abrió la caja la avance
	var paginas: Array[String] = paginar(texto, ancho if ancho > 0.0 else _ancho_texto, quien)
	for i: int in paginas.size():
		await _escribir(paginas[i], quien)
		var ultima: bool = i == paginas.size() - 1
		if ultima and not esperar_final:
			break
		if ultima and auto:
			await _esperar_autoavance()
		else:
			await _esperar_aceptar()
	texto_terminado.emit()


## Muestra el texto completo de inmediato, sin esperar (p. ej. "¿Qué hará T-REY?").
func fijar(texto: String, ancho: float = 0.0) -> void:
	var paginas: Array[String] = paginar(texto, ancho if ancho > 0.0 else _ancho_texto)
	_nombre.text = ""
	_etiqueta.text = paginas[0] if not paginas.is_empty() else ""
	_etiqueta.visible_characters = -1
	_indicador.visible = false


func limpiar() -> void:
	_etiqueta.text = ""
	_nombre.text = ""
	_indicador.visible = false


## Divide el texto en páginas de LINEAS_POR_PAGINA líneas que caben en `ancho` px.
## Un "\n" en el texto fuerza un salto de línea. Con `quien`, cada página empieza por su nombre.
func paginar(texto: String, ancho: float, quien: String = "") -> Array[String]:
	var fuente: Font = _etiqueta.get_theme_font("font")
	var tam: int = _etiqueta.get_theme_font_size("font_size")
	var lineas: Array[String] = []
	for parrafo: String in texto.split("\n"):
		var actual: String = _inicio_linea(lineas.size(), quien)
		for palabra: String in parrafo.split(" ", false):
			var prueba: String = palabra if actual.is_empty() else actual + " " + palabra
			if actual.is_empty() or fuente.get_string_size(prueba, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x <= ancho:
				actual = prueba
			else:
				lineas.append(actual)
				actual = (_inicio_linea(lineas.size(), quien) + " " + palabra).strip_edges()
		lineas.append(actual)
	var paginas: Array[String] = []
	for i: int in range(0, lineas.size(), LINEAS_POR_PAGINA):
		paginas.append("\n".join(lineas.slice(i, i + LINEAS_POR_PAGINA)))
	return paginas


func _inicio_linea(numero: int, quien: String) -> String:
	return quien + ":" if not quien.is_empty() and numero % LINEAS_POR_PAGINA == 0 else ""


func _escribir(pagina: String, quien: String = "") -> void:
	_indicador.visible = false
	_etiqueta.text = pagina
	_nombre.text = _inicio_linea(0, quien)
	_etiqueta.visible_characters = _nombre.text.length()
	var total: int = _etiqueta.get_total_character_count()
	var progreso: float = _etiqueta.visible_characters
	while _etiqueta.visible_characters < total:
		await get_tree().process_frame
		if Input.is_action_just_pressed(&"aceptar") or Input.is_action_just_pressed(&"cancelar"):
			break
		progreso += LETRAS_POR_SEGUNDO * get_process_delta_time()
		_etiqueta.visible_characters = mini(total, int(progreso))
	_etiqueta.visible_characters = -1


func _esperar_aceptar() -> void:
	var tiempo: float = 0.0
	esperando = true
	while true:
		await get_tree().process_frame
		tiempo += get_process_delta_time()
		_indicador.visible = fmod(tiempo, PERIODO_PARPADEO * 2.0) < PERIODO_PARPADEO
		if Input.is_action_just_pressed(&"aceptar"):
			Sonido.efecto(&"texto")
			break
	esperando = false
	_indicador.visible = false


func _esperar_autoavance() -> void:
	var tiempo: float = 0.0
	while tiempo < SEGUNDOS_AUTOAVANCE:
		await get_tree().process_frame
		tiempo += get_process_delta_time()
		if Input.is_action_just_pressed(&"aceptar"):
			break
