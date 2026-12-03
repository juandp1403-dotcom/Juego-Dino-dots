extends Control
## Elegir personaje (GDD 3 y 4.1): Hombre o Mujer, y su nombre. Después empieza el Nivel 0.

const ESCENA_TITULO: String = "res://scenes/ui/titulo.tscn"
const ESCENA_NIVEL_0: String = "res://scenes/niveles/nivel_0_prado.tscn"
const FONDO: Texture2D = preload("res://assets/sprites/ui/personaje_fondo.png")
const RETRATOS: Array[Texture2D] = [
	preload("res://assets/sprites/personajes/retratos/hombre.png"),
	preload("res://assets/sprites/personajes/retratos/mujer.png"),
]
const SPRITES: Array[Texture2D] = [
	preload("res://assets/sprites/personajes/hombre.png"),
	preload("res://assets/sprites/personajes/mujer.png"),
]
const OPCIONES: PackedStringArray = ["HOMBRE", "MUJER"]
const CENTROS: Array[float] = [72.0, 168.0]
const Y_RETRATO: float = 33.0
const COLOR_APAGADO: Color = Color(0.5, 0.5, 0.56)
const TEXTO_ELEGIR: String = "¿Quién eres?"
const TEXTO_NOMBRE: String = "Z: escribir la letra\nX: borrar"

var menu: MenuOpciones
var teclado: TecladoNombre
var _retratos: Array[TextureRect] = []
var _flecha: Label
var _texto: Label
var _tiempo: float = 0.0


func _ready() -> void:
	var fondo: TextureRect = TextureRect.new()
	fondo.texture = FONDO
	add_child(fondo)
	for i: int in RETRATOS.size():
		var retrato: TextureRect = TextureRect.new()
		retrato.texture = RETRATOS[i]
		retrato.position = Vector2(CENTROS[i] - RETRATOS[i].get_width() / 2, Y_RETRATO + 64.0 - RETRATOS[i].get_height())
		add_child(retrato)
		_retratos.append(retrato)
	_flecha = Label.new()
	_flecha.text = "▼"
	add_child(_flecha)
	var panel: Panel = Panel.new()
	panel.position = Vector2(0, 112)
	panel.size = Vector2(240, 48)
	add_child(panel)
	_texto = Label.new()
	_texto.position = Vector2(8, 8)
	panel.add_child(_texto)
	menu = MenuOpciones.new()
	menu.position = Vector2(45, 25)
	menu.ancho_columna = CENTROS[1] - CENTROS[0]
	panel.add_child(menu)
	menu.configurar(OPCIONES, 2)
	menu.seleccion_cambiada.connect(_al_cambiar_seleccion)
	teclado = TecladoNombre.new()
	teclado.position = Vector2(18, 7)
	add_child(teclado)
	_al_cambiar_seleccion(0)
	_elegir()


func _elegir() -> void:
	while Transicion.ocupada:
		await get_tree().process_frame
	while true:
		_texto.text = TEXTO_ELEGIR
		menu.visible = true
		var eleccion: int = await menu.elegir()
		if eleccion < 0:
			Transicion.cambiar_escena(ESCENA_TITULO)
			return
		var personaje: String = EstadoJuego.PERSONAJE_HOMBRE if eleccion == 0 else EstadoJuego.PERSONAJE_MUJER
		_texto.text = TEXTO_NOMBRE
		menu.visible = false
		_flecha.visible = false
		var nombre: String = await teclado.escribir(EstadoJuego.NOMBRE_POR_DEFECTO[personaje], SPRITES[eleccion])
		if not nombre.is_empty():
			EstadoJuego.nueva_partida(personaje, nombre)
			Transicion.cambiar_escena(ESCENA_NIVEL_0)
			return
		_flecha.visible = true


func _al_cambiar_seleccion(indice: int) -> void:
	for i: int in _retratos.size():
		_retratos[i].modulate = Color.WHITE if i == indice else COLOR_APAGADO


func _process(delta: float) -> void:
	_tiempo += delta
	_flecha.position = Vector2(CENTROS[menu.indice] - 3.0, Y_RETRATO - 15.0 + roundf(sin(_tiempo * 5.0) * 1.5))
