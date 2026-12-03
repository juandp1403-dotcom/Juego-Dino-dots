extends Control
## Pantalla de arranque provisional (hasta la pantalla de título del Hito 9).
## Paisaje prehistórico, menú para entrar a lo que ya se puede jugar y guía de teclas
## dibujada como teclas (cada una se ilumina al pulsarla).

const ESCENA_NIVEL_0: String = "res://scenes/niveles/nivel_0_prado.tscn"
const ESCENA_PRUEBA_COMBATE: String = "res://tests/escenas/prueba_pantalla_combate.tscn"
const TEXTURA_JUGADOR: Texture2D = preload("res://assets/sprites/personajes/hombre.png")

const CIELO_ARRIBA: Color = Color("#E6C88A")
const CIELO_ABAJO: Color = Color("#F0D9A4")
const MONTE_LEJANO: Color = Color("#B8956A")
const VOLCAN: Color = Color("#8A5A2B")
const LAVA: Color = Color("#D8642A")
const HUMO: Color = Color(0.36, 0.3, 0.26, 0.55)
const COLINA: Color = Color("#8C8A3E")
const COLINA_OSCURA: Color = Color("#4A5226")
const ARENA: Color = Color("#D9B26F")
const CONTORNO: Color = Color("#2B1D12")
const HUESO: Color = Color("#E8D9B5")
const TECLA_ACTIVA: Color = Color("#C83C28")
const COLOR_TITULO: Color = Color("#C8402A")

enum Opcion { NUEVA, CONTINUAR, COMBATE, SALIR }
const OPCIONES: PackedStringArray = ["Nueva partida", "Continuar", "Probar combate", "Salir"]
const AYUDAS: PackedStringArray = [
	"Empieza en el prado (Nivel 0).",
	"Sigue desde tu última partida guardada.",
	"Combates de prueba contra varios dinos.",
	"Cierra el juego.",
]
## [texto de la tecla, qué hace, acciones que la iluminan]
const TECLAS: Array = [
	["Z", "Aceptar", [&"aceptar"]],
	["X", "Volver", [&"cancelar"]],
	["Flechas", "Mover", [&"mover_arriba", &"mover_abajo", &"mover_izquierda", &"mover_derecha"]],
	["Esc", "Menú", [&"menu"]],
]
const RECT_TECLAS: Rect2 = Rect2(4, 132, 232, 26)

var _menu: MenuOpciones
var _ayuda: Label
var _teclas: Array[Panel] = []
var _tiempo: float = 0.0
var _hay_partida: bool = false


func _ready() -> void:
	_hay_partida = EstadoJuego.existe_partida()
	_crear_titulo()
	_crear_menu()
	_crear_guia_teclas()
	_bucle_menu()


func _crear_titulo() -> void:
	var sombra: Label = _etiqueta("DINO-DOTS", Vector2(2, 6))
	sombra.add_theme_color_override(&"font_color", CONTORNO)
	var titulo: Label = _etiqueta("DINO-DOTS", Vector2(0, 4))
	titulo.add_theme_color_override(&"font_color", COLOR_TITULO)
	for etiqueta: Label in [sombra, titulo]:
		etiqueta.size = Vector2(120, 13)
		etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etiqueta.scale = Vector2(2, 2)
	var subtitulo: Label = _etiqueta("Un mundo de dinos y neandertales", Vector2(0, 32))
	subtitulo.size = Vector2(240, 13)
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _crear_menu() -> void:
	var panel: Panel = _panel(Rect2(128, 50, 106, OPCIONES.size() * 13 + 10))
	_menu = MenuOpciones.new()
	_menu.position = Vector2(6, 5)
	_menu.ancho_columna = 94.0
	_menu.permite_cancelar = false
	panel.add_child(_menu)
	var habilitadas: Array[bool] = [true, _hay_partida, true, true]
	_menu.configurar(OPCIONES, 1, habilitadas)
	var caja_ayuda: Panel = _panel(Rect2(4, 113, 232, 17))
	_ayuda = _etiqueta("", Vector2(6, 2), caja_ayuda)
	_menu.seleccion_cambiada.connect(_al_cambiar_seleccion)
	if _hay_partida:
		_menu.indice = Opcion.CONTINUAR


func _al_cambiar_seleccion(indice: int) -> void:
	_ayuda.text = AYUDAS[indice] if indice != Opcion.CONTINUAR or _hay_partida else "No hay ninguna partida guardada."


func _crear_guia_teclas() -> void:
	var ancho: float = RECT_TECLAS.size.x / TECLAS.size()
	for i: int in TECLAS.size():
		var tecla: String = TECLAS[i][0]
		var x: float = RECT_TECLAS.position.x + i * ancho
		var ancho_tecla: float = 12.0 + tecla.length() * 5.0
		var caja: Panel = _panel(Rect2(x + (ancho - ancho_tecla) / 2.0, RECT_TECLAS.position.y, ancho_tecla, 14))
		var letra: Label = _etiqueta(tecla, Vector2(0, 0), caja)
		letra.size = caja.size
		letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_teclas.append(caja)
		var uso: Label = _etiqueta(TECLAS[i][1], Vector2(x, RECT_TECLAS.position.y + 14))
		uso.size = Vector2(ancho, 13)
		uso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _bucle_menu() -> void:
	while true:
		var eleccion: int = await _menu.elegir()
		match eleccion:
			Opcion.NUEVA:
				EstadoJuego.nueva_partida(EstadoJuego.PERSONAJE_HOMBRE, "")
				Transicion.cambiar_escena(ESCENA_NIVEL_0)
				return
			Opcion.CONTINUAR:
				if _hay_partida and EstadoJuego.cargar():
					var escena: String = EstadoJuego.escena_actual
					if escena.is_empty() or not ResourceLoader.exists(escena):
						escena = ESCENA_NIVEL_0
					Transicion.cambiar_escena(escena)
					return
			Opcion.COMBATE:
				Transicion.cambiar_escena(ESCENA_PRUEBA_COMBATE)
				return
			Opcion.SALIR:
				get_tree().quit()
				return


func _process(delta: float) -> void:
	_tiempo += delta
	for i: int in TECLAS.size():
		var activa: bool = false
		for accion: StringName in TECLAS[i][2]:
			activa = activa or Input.is_action_pressed(accion)
		_teclas[i].self_modulate = Color(2.2, 0.9, 0.7) if activa else Color.WHITE
		_teclas[i].get_child(0).add_theme_color_override(&"font_color", TECLA_ACTIVA if activa else CONTORNO)
	queue_redraw()


func _draw() -> void:
	# Cielo en franjas (degradado pixelado).
	for i: int in 8:
		draw_rect(Rect2(0, i * 10, 240, 10), CIELO_ARRIBA.lerp(CIELO_ABAJO, i / 7.0))
	# Montes lejanos y volcán con humo.
	draw_colored_polygon([Vector2(0, 92), Vector2(30, 70), Vector2(60, 84), Vector2(95, 66), Vector2(140, 88),
			Vector2(240, 80), Vector2(240, 100), Vector2(0, 100)], MONTE_LEJANO)
	draw_colored_polygon([Vector2(10, 100), Vector2(48, 54), Vector2(60, 54), Vector2(100, 100)], VOLCAN)
	draw_colored_polygon([Vector2(48, 54), Vector2(60, 54), Vector2(57, 62), Vector2(51, 60)], LAVA)
	for j: int in 4:
		var t: float = fmod(_tiempo * 0.35 + j * 0.25, 1.0)
		draw_circle(Vector2(54 + sin(t * 6.0 + j) * 4.0 + t * 10.0, 50 - t * 36.0), 3.0 + t * 5.0, Color(HUMO, HUMO.a * (1.0 - t)))
	# Colinas y suelo.
	draw_colored_polygon([Vector2(0, 104), Vector2(50, 92), Vector2(120, 100), Vector2(180, 90), Vector2(240, 98),
			Vector2(240, 160), Vector2(0, 160)], COLINA_OSCURA)
	draw_rect(Rect2(0, 108, 240, 52), COLINA)
	draw_colored_polygon([Vector2(36, 160), Vector2(56, 108), Vector2(70, 108), Vector2(64, 160)], ARENA)
	# Huesos en el suelo y el neandertal mirando al volcán.
	draw_line(Vector2(92, 120), Vector2(106, 117), CONTORNO, 3.0)
	draw_line(Vector2(92, 120), Vector2(106, 117), HUESO, 1.0)
	draw_circle(Vector2(90, 120), 2.5, HUESO)
	var cuadro: int = 1 * 3  # fila "arriba": de espaldas
	draw_texture_rect_region(TEXTURA_JUGADOR, Rect2(54, 80, 16, 32), Rect2((cuadro % 3) * 16, (cuadro / 3) * 32, 16, 32))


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
