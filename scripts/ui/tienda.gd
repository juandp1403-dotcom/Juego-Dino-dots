class_name Tienda
extends CanvasLayer
## Tienda de Arthur (GDD 7.2), como las de los RPG de GBA: lista de artículos con su
## precio, monedas del jugador, cuántos tiene ya, selector de cantidad y confirmación.
## Cantidad: arriba/abajo ±1 (da la vuelta), izquierda/derecha ±10.
## Uso:  var tienda: Tienda = ESCENA.instantiate(); add_child(tienda)
##       await tienda.abrir([{"id": Objetos.POCION, "precio": Balance.PRECIO_POCION}])
##       tienda.queue_free()

signal cantidad_elegida(cantidad: int)

const SI_NO: PackedStringArray = ["SÍ", "NO"]
const MAX_CANTIDAD: int = 99
const TEXTO_SIN_MONEDAS: String = "No tienes suficientes monedas."
const TEXTO_CONFIRMAR: String = "%s ×%d por %d monedas. ¿Te parece bien?"
const TEXTO_GRACIAS: String = "¡Aquí tienes! Gracias por tu compra."
const TEXTO_SALIR: String = "Termina de comprar."
const ANCHO_LISTA: float = 134.0
const ALTO_FILA: float = 13.0

## Quién atiende (su nombre sale en la caja de texto).
var vendedor: String = ""
## Para las pruebas: true mientras se elige la cantidad.
var eligiendo_cantidad: bool = false
var cantidad: int = 1

var lista: MenuOpciones
var _precio: int = 0
var _maximo: int = 1
var _cuadro_inicio: int = 0
var _articulos: Array[Dictionary] = []
var _monedas: Label
var _tienes: Label
var _panel_cantidad: Panel
var _texto_cantidad: Label
var _texto_total: Label
var _panel_descripcion: Panel
var _descripcion: Label


func _ready() -> void:
	layer = 12


## Muestra la tienda hasta que el jugador elige SALIR o cancela.
func abrir(articulos: Array[Dictionary]) -> void:
	_articulos = articulos
	_construir()
	while true:
		_actualizar()
		var eleccion: int = await lista.elegir()
		if eleccion < 0 or eleccion >= _articulos.size():
			break
		await _comprar(_articulos[eleccion])


func _construir() -> void:
	var panel_monedas: Panel = _panel(Rect2(2, 2, 96, 22))
	_monedas = _etiqueta(panel_monedas, Vector2(6, 5))
	var panel_tienes: Panel = _panel(Rect2(2, 28, 96, 22))
	_tienes = _etiqueta(panel_tienes, Vector2(6, 5))

	var filas: int = _articulos.size() + 1
	var panel_lista: Panel = _panel(Rect2(104, 2, ANCHO_LISTA, filas * ALTO_FILA + 10))
	lista = MenuOpciones.new()
	lista.position = Vector2(6, 5)
	lista.ancho_columna = ANCHO_LISTA - 12.0
	lista.alto_fila = ALTO_FILA
	panel_lista.add_child(lista)
	var opciones: PackedStringArray = []
	for i: int in _articulos.size():
		opciones.append(Objetos.nombre(_articulos[i]["id"]).to_upper())
		var precio: Label = _etiqueta(panel_lista, Vector2(70, 5 + i * ALTO_FILA))
		precio.size = Vector2(56, ALTO_FILA)
		precio.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		precio.text = "%d m." % int(_articulos[i]["precio"])
	opciones.append("SALIR")
	lista.configurar(opciones, 1)
	lista.seleccion_cambiada.connect(func(_i: int) -> void: _actualizar())

	_panel_cantidad = _panel(Rect2(104, panel_lista.size.y + 6, ANCHO_LISTA, 22))
	_texto_cantidad = _etiqueta(_panel_cantidad, Vector2(8, 5))
	_texto_total = _etiqueta(_panel_cantidad, Vector2(40, 5))
	_texto_total.size = Vector2(86, ALTO_FILA)
	_texto_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_panel_cantidad.visible = false

	_panel_descripcion = _panel(Rect2(0, 112, 240, 48))
	_descripcion = _etiqueta(_panel_descripcion, Vector2(8, 9))
	_descripcion.size = Vector2(224, 32)
	_descripcion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _actualizar() -> void:
	_monedas.text = "Monedas: %d" % EstadoJuego.monedas
	var i: int = lista.indice
	if i < _articulos.size():
		var id: StringName = _articulos[i]["id"]
		_tienes.text = "Tienes: %d" % EstadoJuego.cantidad_objeto(id)
		_descripcion.text = Objetos.descripcion(id)
	else:
		_tienes.text = ""
		_descripcion.text = TEXTO_SALIR


func _comprar(articulo: Dictionary) -> void:
	var id: StringName = articulo["id"]
	var precio: int = int(articulo["precio"])
	if EstadoJuego.monedas < precio:
		await _decir(TEXTO_SIN_MONEDAS)
		return
	var maximo: int = mini(MAX_CANTIDAD, EstadoJuego.monedas / precio)
	var n: int = await _elegir_cantidad(precio, maximo)
	if n <= 0:
		return
	_panel_descripcion.visible = false
	var respuesta: int = await Dialogo.preguntar(TEXTO_CONFIRMAR % [Objetos.nombre(id), n, n * precio], SI_NO, true, vendedor)
	_panel_descripcion.visible = true
	if respuesta != 0:
		return
	for k: int in n:
		EstadoJuego.comprar(id, precio)
	Sonido.efecto(&"monedas")
	_actualizar()
	await _decir(TEXTO_GRACIAS)


## Devuelve la cantidad elegida, o 0 si se canceló. Las teclas se leen en `_process`.
func _elegir_cantidad(precio: int, maximo: int) -> int:
	cantidad = 1
	_precio = precio
	_maximo = maximo
	_cuadro_inicio = Engine.get_process_frames()
	_mostrar_cantidad()
	_panel_cantidad.visible = true
	eligiendo_cantidad = true
	var resultado: int = await cantidad_elegida
	_panel_cantidad.visible = false
	# La pulsación que cerró el selector no debe llegar a lo siguiente.
	await get_tree().process_frame
	return resultado


func _process(_delta: float) -> void:
	if not eligiendo_cantidad or Engine.get_process_frames() == _cuadro_inicio:
		return
	var anterior: int = cantidad
	if Input.is_action_just_pressed(&"mover_arriba"):
		cantidad = cantidad % _maximo + 1
	elif Input.is_action_just_pressed(&"mover_abajo"):
		cantidad = (cantidad - 2 + _maximo) % _maximo + 1
	elif Input.is_action_just_pressed(&"mover_derecha"):
		cantidad = mini(cantidad + 10, _maximo)
	elif Input.is_action_just_pressed(&"mover_izquierda"):
		cantidad = maxi(cantidad - 10, 1)
	elif Input.is_action_just_pressed(&"aceptar"):
		eligiendo_cantidad = false
		cantidad_elegida.emit(cantidad)
		return
	elif Input.is_action_just_pressed(&"cancelar"):
		eligiendo_cantidad = false
		cantidad_elegida.emit(0)
		return
	if cantidad != anterior:
		Sonido.efecto(&"cursor")
		_mostrar_cantidad()


func _mostrar_cantidad() -> void:
	_texto_cantidad.text = "×%02d" % cantidad
	_texto_total.text = "%d m." % (cantidad * _precio)


func _decir(texto: String) -> void:
	_panel_descripcion.visible = false
	await Dialogo.decir(texto, vendedor)
	_panel_descripcion.visible = true


func _panel(rect: Rect2) -> Panel:
	var panel: Panel = Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	add_child(panel)
	return panel


func _etiqueta(padre: Node, posicion: Vector2) -> Label:
	var etiqueta: Label = Label.new()
	etiqueta.position = posicion
	padre.add_child(etiqueta)
	return etiqueta
