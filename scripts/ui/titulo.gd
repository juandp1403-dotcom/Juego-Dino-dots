extends Control
## Pantalla de título (GDD 3): Nueva partida → cinemática → elegir personaje → Nivel 0,
## o Continuar → la última partida guardada → el escenario donde quedó. Abajo, la guía de teclas (cada una se ilumina al pulsarla).

const ESCENA_INTRO: String = "res://scenes/cinematicas/intro.tscn"
const ESCENA_NIVEL_0: String = "res://scenes/niveles/nivel_0_prado.tscn"
const CARPETA_NIVELES: String = "res://scenes/niveles/"
const ESCENA_PRUEBA_COMBATE: String = "res://tests/escenas/prueba_pantalla_combate.tscn"

const FONDO: Texture2D = preload("res://assets/sprites/ui/titulo_fondo.png")
const LOGO: Texture2D = preload("res://assets/sprites/ui/logo.png")
const HUMO: Color = Color("#9C8C7A")
const CRATER: Vector2 = Vector2(54, 52)
const CONTORNO: Color = Color("#2B1D12")
const TECLA_ACTIVA: Color = Color("#C83C28")

enum Opcion { NUEVA, CONTINUAR, COMBATE, SALIR }
const OPCIONES: PackedStringArray = ["Nueva partida", "Continuar", "Probar combate", "Salir"]
const AYUDAS: PackedStringArray = [
	"Empieza una aventura nueva.",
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
const RUTA_MINI: String = "res://assets/sprites/dinos/mini/%s.png"
const RECT_PARTIDA: Rect2 = Rect2(4, 47, 232, 58)
const ANCHO_MINI: float = 42.0
const RECT_TECLAS: Rect2 = Rect2(4, 132, 232, 26)

## En el juego exportado no están las pruebas, y en el navegador no hay nada que cerrar: esas opciones no salen.
var _opciones: Array[Opcion] = [Opcion.NUEVA, Opcion.CONTINUAR, Opcion.COMBATE, Opcion.SALIR]
var _menu: MenuOpciones
var _panel_menu: Panel
## La lista de "Continuar" (null si está cerrada).
var _lista_partidas: MenuOpciones = null
var _ayuda: Label
var _teclas: Array[Panel] = []
var _tiempo: float = 0.0
var _hay_partida: bool = false


func _ready() -> void:
	Sonido.escena("titulo")
	_hay_partida = EstadoJuego.existe_partida()
	if not ResourceLoader.exists(ESCENA_PRUEBA_COMBATE):
		_opciones.erase(Opcion.COMBATE)
	if OS.has_feature("web"):
		_opciones.erase(Opcion.SALIR)
	_crear_titulo()
	_crear_menu()
	_crear_guia_teclas()
	_bucle_menu()
	if await EstadoJuego.recuperar_partida() and is_inside_tree():
		_hay_partida = true
		_llenar_menu()


func _crear_titulo() -> void:
	var subtitulo: Label = _etiqueta("Un mundo de dinos y neandertales", Vector2(0, 32))
	subtitulo.size = Vector2(240, 13)
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _crear_menu() -> void:
	_panel_menu = _panel(Rect2(128, 47, 106, _opciones.size() * 13 + 10), &"Marco")
	_menu = MenuOpciones.new()
	_menu.position = Vector2(6, 5)
	_menu.ancho_columna = 94.0
	_menu.permite_cancelar = false
	_panel_menu.add_child(_menu)
	var caja_ayuda: Panel = _panel(Rect2(4, 113, 232, 17))
	_ayuda = _etiqueta("", Vector2(6, 2), caja_ayuda)
	_menu.seleccion_cambiada.connect(_al_cambiar_seleccion)
	_llenar_menu()


func _llenar_menu() -> void:
	var textos: PackedStringArray = []
	var habilitadas: Array[bool] = []
	for opcion: Opcion in _opciones:
		textos.append(OPCIONES[opcion])
		habilitadas.append(opcion != Opcion.CONTINUAR or _hay_partida)
	if _hay_partida:
		_menu.indice = _opciones.find(Opcion.CONTINUAR)
	_menu.configurar(textos, 1, habilitadas)
	_al_cambiar_seleccion(_menu.indice)


func _al_cambiar_seleccion(indice: int) -> void:
	var opcion: Opcion = _opciones[indice]
	_ayuda.text = AYUDAS[opcion] if opcion != Opcion.CONTINUAR or _hay_partida else "No hay ninguna partida guardada."


func _crear_guia_teclas() -> void:
	var ancho: float = RECT_TECLAS.size.x / TECLAS.size()
	for i: int in TECLAS.size():
		var tecla: String = TECLAS[i][0]
		var x: float = RECT_TECLAS.position.x + i * ancho
		var ancho_tecla: float = 12.0 + tecla.length() * 5.0
		var caja: Panel = _panel(Rect2(x + (ancho - ancho_tecla) / 2.0, RECT_TECLAS.position.y, ancho_tecla, 14), &"Tecla")
		var letra: Label = _etiqueta(tecla, Vector2(0, 0), caja)
		letra.size = caja.size
		letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_teclas.append(caja)
		var uso: Label = _etiqueta(TECLAS[i][1], Vector2(x, RECT_TECLAS.position.y + 14))
		uso.size = Vector2(ancho, 13)
		uso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _bucle_menu() -> void:
	# Una elección durante el fundido de entrada se perdería.
	while Transicion.ocupada:
		await get_tree().process_frame
	while true:
		var eleccion: int = await _menu.elegir()
		match _opciones[eleccion]:
			Opcion.NUEVA:
				Transicion.cambiar_escena(ESCENA_INTRO)
				return
			Opcion.CONTINUAR:
				if _hay_partida and await _elegir_partida() and EstadoJuego.cargar():
					var escena: String = EstadoJuego.escena_actual
					if escena.is_empty() or not ResourceLoader.exists(escena):
						escena = ESCENA_NIVEL_0
					# Las cinemáticas ya cuentan dónde quedó la historia.
					Transicion.cambiar_escena(escena, EstadoJuego.ultima_visita() if escena.begins_with(CARPETA_NIVELES) else "")
					return
			Opcion.COMBATE:
				Transicion.cambiar_escena(ESCENA_PRUEBA_COMBATE)
				return
			Opcion.SALIR:
				Sonido.cerrar_juego()
				return


## Lista con la última partida guardada. True si el jugador la elige.
func _elegir_partida() -> bool:
	var partida: Dictionary = EstadoJuego.partida_guardada()
	if partida.is_empty():
		_hay_partida = false   # está dañada
		_llenar_menu()
		return false
	var dinos: Array = partida["dinos"]
	_panel_menu.visible = false
	var panel: Panel = _panel(RECT_PARTIDA, &"Marco")
	_lista_partidas = MenuOpciones.new()
	_lista_partidas.position = Vector2(8, 7)
	panel.add_child(_lista_partidas)
	_lista_partidas.configurar([partida["nombre"]])
	_etiqueta(partida["nivel"], Vector2(98, 7), panel)
	var cuantos: Label = _etiqueta("1 dino" if dinos.size() == 1 else "%d dinos" % dinos.size(), Vector2(160, 7), panel)
	cuantos.size.x = RECT_PARTIDA.size.x - 168.0
	cuantos.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for i: int in dinos.size():
		var ruta: String = RUTA_MINI % dinos[i]
		if ResourceLoader.exists(ruta):
			var dibujo: TextureRect = TextureRect.new()
			dibujo.texture = load(ruta)
			dibujo.position = Vector2(roundf(12.0 + (i + 0.5) * ANCHO_MINI - dibujo.texture.get_width() / 2.0), RECT_PARTIDA.size.y - 9.0 - dibujo.texture.get_height())
			panel.add_child(dibujo)
	_ayuda.text = "Tu última partida guardada."
	var elegida: bool = await _lista_partidas.elegir() == 0
	if not elegida:
		_lista_partidas = null
		panel.queue_free()
		_panel_menu.visible = true
	return elegida


func _process(delta: float) -> void:
	_tiempo += delta
	for i: int in TECLAS.size():
		var activa: bool = false
		for accion: StringName in TECLAS[i][2]:
			activa = activa or Input.is_action_pressed(accion)
		_teclas[i].self_modulate = Color(1.0, 0.78, 0.6) if activa else Color.WHITE
		_teclas[i].get_child(0).add_theme_color_override(&"font_color", TECLA_ACTIVA if activa else CONTORNO)
	queue_redraw()


func _draw() -> void:
	draw_texture(FONDO, Vector2.ZERO)
	# Humo del volcán en bloques de píxeles, detrás del logo.
	for j: int in 12:
		var t: float = fmod(_tiempo * 0.12 + j / 12.0, 1.0)
		var lado: float = 5.0 + roundf(t * 13.0)
		var centro: Vector2 = (CRATER + Vector2(sin(t * 7.0) * 4.0 + t * 12.0, -t * 56.0)).round()
		var color: Color = Color(HUMO.lightened(t * 0.3), 0.9 * (1.0 - t))
		draw_rect(Rect2(centro - Vector2(lado, lado - 2.0) / 2.0, Vector2(lado, lado - 2.0)), color)
		draw_rect(Rect2(centro - Vector2(lado - 2.0, lado) / 2.0, Vector2(lado - 2.0, lado)), color)
	draw_texture(LOGO, Vector2(floorf((240.0 - LOGO.get_width()) / 2.0), 4))


func _panel(rect: Rect2, variacion: StringName = &"") -> Panel:
	var panel: Panel = Panel.new()
	panel.theme_type_variation = variacion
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
