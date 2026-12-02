extends Control
## Pantalla de arranque provisional (hasta la pantalla de título del Hito 9).
## Muestra qué tecla hace qué (se ilumina al pulsarla) y un menú para entrar
## a las partes del juego que ya se pueden probar.

const ESCENA_PRUEBA_COMBATE: String = "res://tests/escenas/prueba_pantalla_combate.tscn"

const COLOR_FONDO: Color = Color("#E6C88A")
const COLOR_TEXTO: Color = Color("#2B1D12")
const COLOR_ACTIVO: Color = Color("#C83C28")

## [texto de la guía, acciones que lo iluminan]
const GUIA_TECLAS: Array = [
	["Flechas o WASD: moverte", [&"mover_arriba", &"mover_abajo", &"mover_izquierda", &"mover_derecha"]],
	["Z, Espacio o Enter: aceptar", [&"aceptar"]],
	["X o Retroceso: cancelar / volver", [&"cancelar"]],
	["Esc o Tab: menú de pausa", [&"menu"]],
]
const OPCIONES: PackedStringArray = ["Probar combate", "Salir del juego"]
enum Opcion { COMBATE, SALIR }

var _lineas_guia: Array[Label] = []
var _menu: MenuOpciones


func _ready() -> void:
	var titulo: Label = _etiqueta("DINO-DOTS", Vector2(0, 2))
	titulo.size = Vector2(120, 13)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.scale = Vector2(2, 2)

	var panel_guia: Panel = _panel(Rect2(6, 30, 228, 62))
	_etiqueta("Teclas", Vector2(8, 3), panel_guia)
	var y: float = 17.0
	for fila: Array in GUIA_TECLAS:
		_lineas_guia.append(_etiqueta("  " + String(fila[0]), Vector2(8, y), panel_guia))
		y += 10.0

	var panel_menu: Panel = _panel(Rect2(6, 96, 228, 38))
	_menu = MenuOpciones.new()
	_menu.position = Vector2(10, 6)
	_menu.permite_cancelar = false
	panel_menu.add_child(_menu)
	_menu.configurar(OPCIONES, 1)

	_etiqueta("Elige con las flechas y pulsa Z.", Vector2(8, 141))
	_bucle_menu()


func _bucle_menu() -> void:
	var eleccion: int = await _menu.elegir()
	match eleccion:
		Opcion.COMBATE:
			get_tree().change_scene_to_file(ESCENA_PRUEBA_COMBATE)
		Opcion.SALIR:
			get_tree().quit()


func _process(_delta: float) -> void:
	for i: int in GUIA_TECLAS.size():
		var activa: bool = false
		for accion: StringName in GUIA_TECLAS[i][1]:
			activa = activa or Input.is_action_pressed(accion)
		_lineas_guia[i].text = ("▶ " if activa else "  ") + String(GUIA_TECLAS[i][0])
		_lineas_guia[i].add_theme_color_override("font_color", COLOR_ACTIVO if activa else COLOR_TEXTO)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_FONDO)


func _panel(rect: Rect2) -> Panel:
	var panel: Panel = Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	add_child(panel)
	return panel


func _etiqueta(texto: String, posicion: Vector2, padre: Node = self) -> Label:
	var etiqueta: Label = Label.new()
	etiqueta.text = texto
	etiqueta.position = posicion
	padre.add_child(etiqueta)
	return etiqueta
