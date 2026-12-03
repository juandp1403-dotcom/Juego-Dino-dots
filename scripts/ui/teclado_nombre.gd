class_name TecladoNombre
extends Panel
## Teclado en pantalla para escribir el nombre, como en los RPG de GBA.
## `aceptar` escribe la letra, `cancelar` borra (con el nombre vacío, vuelve atrás).
## Uso:  var nombre: String = await teclado.escribir("Kum", textura)   # "" si se vuelve atrás

signal terminado(nombre: String)

const TAMANO: Vector2 = Vector2(204, 98)
const FILAS: Array[String] = ["ABCDEFGHI", "JKLMNÑOPQ", "RSTUVWXYZ"]
const BORRAR: String = "BORRAR"
const LISTO: String = "LISTO"
const ORIGEN: Vector2 = Vector2(16, 40)
const PASO: Vector2 = Vector2(20, 13)
const ANCHO_LETRA_NOMBRE: float = 9.0
const SEGUNDOS_PASO: float = 0.22

var nombre: String = ""
## Tecla señalada, como [columna, fila]; la última fila es BORRAR y LISTO.
var columna: int = 1
var fila: int = 3
var _activo: bool = false
var _cuadro_activacion: int = -1
var _cursor: Label
var _letras: Array[Label] = []
var _personaje: Sprite2D
var _tiempo: float = 0.0


func _ready() -> void:
	theme_type_variation = &"Marco"
	size = TAMANO
	_etiqueta("¿Cómo te llamas?", Vector2(38, 5))
	for i: int in EstadoJuego.LARGO_MAX_NOMBRE:
		var letra: Label = _etiqueta("_", Vector2(38 + i * ANCHO_LETRA_NOMBRE, 20))
		_letras.append(letra)
	for y: int in FILAS.size():
		for x: int in FILAS[y].length():
			_etiqueta(FILAS[y][x], _posicion(x, y))
	_etiqueta(BORRAR, _posicion(0, FILAS.size()))
	_etiqueta(LISTO, _posicion(1, FILAS.size()))
	_cursor = _etiqueta(MenuOpciones.CURSOR, Vector2.ZERO)
	_personaje = Sprite2D.new()
	_personaje.hframes = 3
	_personaje.vframes = 4
	_personaje.position = Vector2(22, 18)
	add_child(_personaje)
	visible = false


func escribir(inicial: String, textura: Texture2D) -> String:
	nombre = inicial
	columna = 1
	fila = FILAS.size()
	_personaje.texture = textura
	_actualizar()
	visible = true
	_cuadro_activacion = Engine.get_process_frames()
	_activo = true
	var resultado: String = await terminado
	visible = false
	return resultado


func _process(delta: float) -> void:
	_tiempo += delta
	if not _activo:
		return
	_personaje.frame = [0, 1, 0, 2][int(_tiempo / SEGUNDOS_PASO) % 4]
	if Engine.get_process_frames() == _cuadro_activacion:
		return
	if Input.is_action_just_pressed(&"mover_arriba"):
		_mover(0, -1)
	elif Input.is_action_just_pressed(&"mover_abajo"):
		_mover(0, 1)
	elif Input.is_action_just_pressed(&"mover_izquierda"):
		_mover(-1, 0)
	elif Input.is_action_just_pressed(&"mover_derecha"):
		_mover(1, 0)
	elif Input.is_action_just_pressed(&"aceptar"):
		_pulsar()
	elif Input.is_action_just_pressed(&"cancelar"):
		if nombre.is_empty():
			_terminar("")
		else:
			Sonido.efecto(&"cancelar")
			_borrar()


func _mover(dx: int, dy: int) -> void:
	Sonido.efecto(&"cursor")
	var x: float = _posicion(columna, fila).x
	fila = posmod(fila + dy, FILAS.size() + 1)
	if dy != 0:
		# La tecla más cercana en horizontal de la fila nueva.
		var mejor: int = 0
		for i: int in _columnas(fila):
			if absf(_posicion(i, fila).x - x) < absf(_posicion(mejor, fila).x - x):
				mejor = i
		columna = mejor
	columna = posmod(columna + dx, _columnas(fila))
	_actualizar()


func _pulsar() -> void:
	Sonido.efecto(&"aceptar")
	if fila < FILAS.size():
		if nombre.length() < EstadoJuego.LARGO_MAX_NOMBRE:
			var letra: String = FILAS[fila][columna]
			nombre += letra if nombre.is_empty() else letra.to_lower()
			if nombre.length() == EstadoJuego.LARGO_MAX_NOMBRE:   # lleno: directo a LISTO
				fila = FILAS.size()
				columna = 1
	elif columna == 0:
		_borrar()
	elif not nombre.is_empty():
		_terminar(nombre)
		return
	_actualizar()


func _borrar() -> void:
	nombre = nombre.left(-1)
	_actualizar()


func _terminar(resultado: String) -> void:
	_activo = false
	terminado.emit(resultado)


func _actualizar() -> void:
	for i: int in _letras.size():
		_letras[i].text = nombre[i] if i < nombre.length() else "_"
	_cursor.position = _posicion(columna, fila) - Vector2(MenuOpciones.ANCHO_CURSOR, 0)


func _columnas(p_fila: int) -> int:
	return FILAS[p_fila].length() if p_fila < FILAS.size() else 2


func _posicion(x: int, y: int) -> Vector2:
	if y == FILAS.size():
		return ORIGEN + Vector2(20 if x == 0 else 120, y * PASO.y + 2)
	return ORIGEN + Vector2(x, y) * PASO


func _etiqueta(texto: String, posicion: Vector2) -> Label:
	var etiqueta: Label = Label.new()
	etiqueta.text = texto
	etiqueta.position = posicion
	add_child(etiqueta)
	return etiqueta
