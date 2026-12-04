class_name CartaDino
extends Control
## Carta de un dino: así se muestran los dinos fuera del combate (elegir el inicial,
## menú de pausa). Marco y franja del color de su tipo, nombre, imagen y tipo.
## Uso:  var carta := CartaDino.new(); carta.mostrar(especie); carta.seleccionada = true

const TAMANO: Vector2 = Vector2(72, 100)
const COLOR_TIPO: Dictionary[String, Color] = {
	"Fuego": Color("#C8402A"),
	"Agua": Color("#2F6FD6"),
	"Planta": Color("#4E8A2E"),
	"Tierra": Color("#8A5A2B"),
	"Normal": Color("#7D7368"),
}
const COLOR_PAPEL: Color = Color("#E8D9B5")
const COLOR_CONTORNO: Color = Color("#2B1D12")
const COLOR_TEXTO_CLARO: Color = Color("#F4EAD8")
const COLOR_SELECCION: Color = Color("#F0C040")
const ALTO_FRANJA: float = 14.0
## Donde va el dino, entre la franja del nombre y la del tipo.
const VENTANA: Rect2 = Rect2(4, ALTO_FRANJA + 3.0, 64, 64)
const ELEVACION_SELECCION: float = 4.0

var especie: DinoEspecie
## Carta elegida con el cursor: se eleva y lleva marco dorado.
var seleccionada: bool = false:
	set(valor):
		seleccionada = valor
		queue_redraw()
## Atenúa la carta (p. ej. las no elegidas).
var apagada: bool = false:
	set(valor):
		apagada = valor
		modulate = Color(0.55, 0.55, 0.55) if valor else Color.WHITE

var _dibujo: DinoFino


func _init() -> void:
	size = TAMANO
	custom_minimum_size = TAMANO
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_dibujo = DinoFino.new()
	add_child(_dibujo)
	if especie != null:
		mostrar(especie)


func mostrar(p_especie: DinoEspecie) -> void:
	especie = p_especie
	if _dibujo != null:
		_dibujo.mostrar(especie, Vector2(VENTANA.get_center().x, VENTANA.end.y), VENTANA.size - Vector2(2, 2))
	queue_redraw()


static func color_de_tipo(tipo: String) -> Color:
	return COLOR_TIPO.get(tipo, COLOR_TIPO["Normal"])


func _draw() -> void:
	if especie == null:
		return
	var color: Color = color_de_tipo(especie.tipo)
	var dy: float = -ELEVACION_SELECCION if seleccionada else 0.0
	_dibujo.position.y = VENTANA.end.y - _dibujo.size.y + dy
	var marco: Rect2 = Rect2(Vector2(0, dy), size)
	# Sombra, marco y papel.
	if seleccionada:
		draw_rect(Rect2(Vector2(2, 2), size), Color(0, 0, 0, 0.35))
	draw_rect(marco, COLOR_SELECCION if seleccionada else COLOR_CONTORNO)
	draw_rect(marco.grow(-1), color.darkened(0.3))
	draw_rect(marco.grow(-3), COLOR_PAPEL)
	# Fondo de la imagen: el color del tipo, suave.
	draw_rect(Rect2(VENTANA.position + Vector2(0, dy), VENTANA.size), color.lerp(COLOR_PAPEL, 0.7))
	# Franja superior con el nombre.
	draw_rect(Rect2(Vector2(3, 3 + dy), Vector2(size.x - 6, ALTO_FRANJA)), color)
	var fuente: Font = get_theme_default_font()
	var tam: int = get_theme_default_font_size()
	_texto_centrado(fuente, tam, especie.nombre.to_upper(), 3 + dy + 11, COLOR_TEXTO_CLARO)
	# Tipo abajo.
	var y_tipo: float = VENTANA.end.y + dy
	draw_rect(Rect2(Vector2(3, y_tipo + 1), Vector2(size.x - 6, 1)), color.darkened(0.3))
	_texto_centrado(fuente, tam, especie.tipo, y_tipo + 12, color.darkened(0.35))


func _texto_centrado(fuente: Font, tam: int, texto: String, linea_base: float, color: Color) -> void:
	var ancho: float = fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string(fuente, Vector2(roundf((size.x - ancho) / 2.0), linea_base), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)
