extends Control
## Pantalla de comprobación provisional (Hito 0).
## Muestra el título, el estado del proyecto, una prueba en vivo de las
## 7 acciones de entrada y un bloque que se mueve por casillas de 16 px.
## Se reemplazará por la pantalla de título en el Hito 9.

const TAM_CASILLA: int = 16
const COLUMNAS_ZONA: int = 6
const FILAS_ZONA: int = 5
const ORIGEN_ZONA: Vector2 = Vector2(136, 64)

const COLOR_FONDO: Color = Color("#E6C88A")
const COLOR_TEXTO: Color = Color("#2B1D12")
const COLOR_ARENA: Color = Color("#D9B26F")
const COLOR_PASTO: Color = Color("#8C8A3E")
const COLOR_ACTIVO: Color = Color("#8A5A2B")
const COLOR_HUESO: Color = Color("#E8D9B5")

const ACCIONES: Array[StringName] = [
	&"mover_arriba", &"mover_abajo", &"mover_izquierda", &"mover_derecha",
	&"aceptar", &"cancelar", &"menu",
]
const DIRECCIONES: Dictionary = {
	&"mover_arriba": Vector2i.UP,
	&"mover_abajo": Vector2i.DOWN,
	&"mover_izquierda": Vector2i.LEFT,
	&"mover_derecha": Vector2i.RIGHT,
}

var _etiquetas: Dictionary = {}  # StringName -> Label
var _casilla: Vector2i = Vector2i(2, 2)
var _bloque: ColorRect


func _ready() -> void:
	_crear_textos()
	_crear_zona_prueba()


func _crear_textos() -> void:
	var titulo: Label = _nueva_etiqueta("DINO-DOTS", Vector2(0, 6))
	titulo.size = Vector2(120, 13)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.scale = Vector2(2, 2)
	_nueva_etiqueta("Proyecto listo · Hito 0", Vector2(8, 34))
	_nueva_etiqueta("Prueba los controles:", Vector2(8, 50))
	var y: float = 64.0
	for accion: StringName in ACCIONES:
		_etiquetas[accion] = _nueva_etiqueta("  " + String(accion), Vector2(8, y))
		y += 12.0
	_nueva_etiqueta("Muévete:", Vector2(ORIGEN_ZONA.x, 50))


func _crear_zona_prueba() -> void:
	var zona: ColorRect = ColorRect.new()
	zona.color = COLOR_PASTO
	zona.position = ORIGEN_ZONA
	zona.size = Vector2(COLUMNAS_ZONA * TAM_CASILLA, FILAS_ZONA * TAM_CASILLA)
	add_child(zona)
	_bloque = ColorRect.new()
	_bloque.color = COLOR_HUESO
	_bloque.size = Vector2(TAM_CASILLA, TAM_CASILLA)
	add_child(_bloque)
	_colocar_bloque()


func _nueva_etiqueta(texto: String, posicion: Vector2) -> Label:
	var etiqueta: Label = Label.new()
	etiqueta.text = texto
	etiqueta.position = posicion
	add_child(etiqueta)
	return etiqueta


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_FONDO)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-0.5), COLOR_TEXTO, false, 1.0)
	draw_line(Vector2(8, 46), Vector2(size.x - 8, 46), COLOR_ARENA)


func _process(_delta: float) -> void:
	for accion: StringName in ACCIONES:
		var etiqueta: Label = _etiquetas[accion]
		var activa: bool = Input.is_action_pressed(accion)
		etiqueta.text = ("▶ " if activa else "  ") + String(accion)
		etiqueta.modulate = COLOR_ACTIVO if activa else Color.WHITE


func _unhandled_input(evento: InputEvent) -> void:
	for accion: StringName in DIRECCIONES:
		if evento.is_action_pressed(accion, true):
			var destino: Vector2i = _casilla + (DIRECCIONES[accion] as Vector2i)
			if destino.x >= 0 and destino.y >= 0 and destino.x < COLUMNAS_ZONA and destino.y < FILAS_ZONA:
				_casilla = destino
				_colocar_bloque()
			get_viewport().set_input_as_handled()
			return


func _colocar_bloque() -> void:
	_bloque.position = ORIGEN_ZONA + Vector2(_casilla * TAM_CASILLA)
