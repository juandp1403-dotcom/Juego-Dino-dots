class_name ElegirInicial
extends CanvasLayer
## Elección del dino inicial (GDD 7.1): las 3 cartas salen de la bolsa, el jugador
## mueve el cursor con izquierda/derecha y confirma ("¿Eliges a T-REY?"). No se puede
## cancelar ni cambiar después.
## Uso:  var pantalla: ElegirInicial = ESCENA.instantiate(); add_child(pantalla)
##       var id: StringName = await pantalla.elegir([&"trice", &"t_rey", &"mozza"])

signal elegido(id: StringName)

const SEPARACION: float = 6.0
const Y_CARTAS: float = 8.0
const SEGUNDOS_APARICION: float = 0.25
const SI_NO: PackedStringArray = ["SÍ", "NO"]

var indice: int = 0
var _cartas: Array[CartaDino] = []
var _especies: Array[DinoEspecie] = []
var _info: Label
var _caja_info: Panel
var _activo: bool = false


func _ready() -> void:
	layer = 12
	var velo: ColorRect = ColorRect.new()
	velo.color = Color(0.17, 0.11, 0.07, 0.55)
	velo.size = Vector2(240, 160)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(velo)
	_caja_info = Panel.new()
	_caja_info.position = Vector2(0, 112)
	_caja_info.size = Vector2(240, 48)
	add_child(_caja_info)
	_info = Label.new()
	_info.position = Vector2(8, 7)
	_info.size = Vector2(224, 36)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caja_info.add_child(_info)


## Muestra las cartas y devuelve el id de la especie confirmada.
func elegir(ids: Array[StringName]) -> StringName:
	_crear_cartas(ids)
	await _animar_aparicion()
	indice = clampi(indice, 0, _cartas.size() - 1)
	_actualizar()
	while true:
		_caja_info.visible = true
		_activo = true
		var confirmado: bool = await _esperar_aceptar()
		_activo = false
		if not confirmado:
			continue
		_caja_info.visible = false
		var especie: DinoEspecie = _especies[indice]
		var respuesta: int = await Dialogo.preguntar("¿Eliges a %s?" % especie.nombre.to_upper(), SI_NO)
		if respuesta == 0:
			for i: int in _cartas.size():
				_cartas[i].apagada = i != indice
			elegido.emit(especie.id)
			return especie.id
	return &""


func _crear_cartas(ids: Array[StringName]) -> void:
	var ancho_total: float = ids.size() * CartaDino.TAMANO.x + (ids.size() - 1) * SEPARACION
	var x0: float = roundf((240.0 - ancho_total) / 2.0)
	for i: int in ids.size():
		var especie: DinoEspecie = Catalogo.obtener_especie(ids[i])
		var carta: CartaDino = CartaDino.new()
		carta.position = Vector2(x0 + i * (CartaDino.TAMANO.x + SEPARACION), Y_CARTAS)
		add_child(carta)
		carta.mostrar(especie)
		_cartas.append(carta)
		_especies.append(especie)


## Las cartas salen una a una desde abajo (de la bolsa).
func _animar_aparicion() -> void:
	_caja_info.visible = false
	for carta: CartaDino in _cartas:
		carta.modulate.a = 0.0
	for carta: CartaDino in _cartas:
		var destino: float = carta.position.y
		carta.position.y = destino + 40.0
		var tween: Tween = create_tween().set_parallel()
		tween.tween_property(carta, "position:y", destino, SEGUNDOS_APARICION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(carta, "modulate:a", 1.0, SEGUNDOS_APARICION)
		await tween.finished


## Mueve el cursor hasta que se pulsa `aceptar` (true). Devuelve false si no hay cartas.
func _esperar_aceptar() -> bool:
	await get_tree().process_frame  # la pulsación que cerró el texto anterior no cuenta
	while true:
		await get_tree().process_frame
		if Input.is_action_just_pressed(&"mover_izquierda") and indice > 0:
			indice -= 1
			_actualizar()
		elif Input.is_action_just_pressed(&"mover_derecha") and indice < _cartas.size() - 1:
			indice += 1
			_actualizar()
		elif Input.is_action_just_pressed(&"aceptar"):
			Sonido.efecto(&"aceptar")
			return true
	return false


func _actualizar() -> void:
	if _activo:
		Sonido.efecto(&"cursor")
	for i: int in _cartas.size():
		_cartas[i].seleccionada = i == indice
	var especie: DinoEspecie = _especies[indice]
	_info.text = "%s, tipo %s. %s" % [especie.nombre.to_upper(), especie.tipo, descripcion_tipo(especie.tipo)]


## "Fuerte contra Agua. Débil contra Fuego." según la tabla de tipos (GDD 9.1).
static func descripcion_tipo(tipo: String) -> String:
	var fuerte: PackedStringArray = []
	var debil: PackedStringArray = []
	for otro: String in [Movimiento.TIPO_FUEGO, Movimiento.TIPO_AGUA, Movimiento.TIPO_PLANTA, Movimiento.TIPO_TIERRA]:
		if TablaTipos.es_muy_eficaz(TablaTipos.efectividad(tipo, otro)):
			fuerte.append(otro)
		if TablaTipos.es_muy_eficaz(TablaTipos.efectividad(otro, tipo)):
			debil.append(otro)
	var partes: PackedStringArray = []
	if not fuerte.is_empty():
		partes.append("Fuerte contra %s." % " y ".join(fuerte))
	if not debil.is_empty():
		partes.append("Débil contra %s." % " y ".join(debil))
	return " ".join(partes)
