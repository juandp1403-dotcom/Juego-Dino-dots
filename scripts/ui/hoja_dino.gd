class_name HojaDino
extends Panel
## Hoja de datos de un dino (DATOS en la pantalla del equipo): carta, nivel, tipo, PS,
## estadísticas y ataques con sus PA. Se cierra con `aceptar` o `cancelar`.
## Uso:  var hoja: HojaDino = HojaDino.new(); padre.add_child(hoja); hoja.mostrar(dino)
##       await hoja.cerrada; hoja.queue_free()

signal cerrada

const ESTADISTICAS: Array[String] = ["atq", "def", "atqe", "defe", "vel"]

## Cuadro en que se abrió: la pulsación que la abrió no debe cerrarla.
var _cuadro_apertura: int = 0
var _abierta: bool = false


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(240, 160)


func mostrar(dino: DinoInstancia) -> void:
	for hijo: Node in get_children():
		hijo.queue_free()
	# Fuera del combate, los dinos se ven como cartas.
	var carta: CartaDino = CartaDino.new()
	carta.position = Vector2(162, 6)
	add_child(carta)
	carta.mostrar(dino.especie)
	_etiqueta("%s  Nv%d" % [dino.nombre_mayusculas(), dino.nivel], Vector2(8, 5))
	_etiqueta("Tipo: %s" % dino.tipo(), Vector2(8, 18))
	_etiqueta("PS %d/%d" % [dino.ps_actual, dino.ps_max()], Vector2(8, 31))
	var barra: BarraPS = BarraPS.new()
	barra.position = Vector2(70, 35)
	barra.size = Vector2(84, 5)
	add_child(barra)
	barra.fijar(dino.ps_actual, dino.ps_max())
	for i: int in ESTADISTICAS.size():
		var stat: String = ESTADISTICAS[i]
		var texto: String = "%s %d" % [DinoEspecie.NOMBRES_STATS[stat], dino.stats.get(stat, 0)]
		_etiqueta(texto, Vector2(8 + (i % 2) * 72, 45 + (i / 2) * 12))
	_etiqueta("Ataques (Z o X: volver)", Vector2(8, 93))
	var movimientos: Array[Movimiento] = dino.movimientos()
	for i: int in movimientos.size():
		var mov: Movimiento = movimientos[i]
		var y: float = 108 + i * 12
		_etiqueta("· " + mov.nombre, Vector2(8, y))
		_etiqueta(mov.tipo, Vector2(124, y))
		var pa: String = "PA --" if mov.pa_max <= 0 else "PA %d/%d" % [dino.pa_actuales[i], mov.pa_max]
		_etiqueta(pa, Vector2(174, y))
	_cuadro_apertura = Engine.get_process_frames()
	_abierta = true


func esta_abierta() -> bool:
	return _abierta


func _process(_delta: float) -> void:
	if not _abierta or Engine.get_process_frames() == _cuadro_apertura:
		return
	if Input.is_action_just_pressed(&"aceptar") or Input.is_action_just_pressed(&"cancelar"):
		_abierta = false
		cerrada.emit()


func _etiqueta(texto: String, posicion: Vector2) -> Label:
	var etiqueta: Label = Label.new()
	etiqueta.text = texto
	etiqueta.position = posicion
	add_child(etiqueta)
	return etiqueta
