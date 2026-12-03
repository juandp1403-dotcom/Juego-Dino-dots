class_name MenuOpciones
extends Control
## Menú de opciones en cuadrícula con cursor ▶ (acciones de combate, tienda, Sí/No…).
## Uso:  menu.configurar(["LUCHAR", "MOCHILA", "HUIR"], 2)
##       var i: int = await menu.elegir()   # -1 si se cancela

signal elegido(indice: int)
signal cancelado
signal seleccion_cambiada(indice: int)

const CURSOR: String = "▶"
const ANCHO_CURSOR: float = 7.0
const SIN_RESULTADO: int = -2
const COLOR_DESHABILITADO: Color = Color(1, 1, 1, 0.45)

@export var columnas: int = 1
@export var ancho_columna: float = 60.0
@export var alto_fila: float = 13.0
@export var permite_cancelar: bool = true

var indice: int = 0
var activo: bool = false
var _opciones: PackedStringArray = []
var _habilitadas: Array[bool] = []
var _etiquetas: Array[Label] = []
var _cursor: Label
var _resultado: int = SIN_RESULTADO
## Cuadro en que se activó: la pulsación que cerró el texto anterior no debe elegir nada.
var _cuadro_activacion: int = -1


func _ready() -> void:
	_cursor = Label.new()
	_cursor.text = CURSOR
	add_child(_cursor)
	_cursor.visible = false


## `habilitadas` (opcional) marca en gris las opciones no disponibles (siguen siendo elegibles:
## quien usa el menú decide qué hacer con ellas).
func configurar(opciones: PackedStringArray, p_columnas: int = -1, habilitadas: Array[bool] = []) -> void:
	if p_columnas > 0:
		columnas = p_columnas
	_opciones = opciones
	_habilitadas = habilitadas
	for etiqueta: Label in _etiquetas:
		etiqueta.queue_free()
	_etiquetas.clear()
	for i: int in _opciones.size():
		var etiqueta: Label = Label.new()
		etiqueta.text = _opciones[i]
		etiqueta.position = _posicion(i) + Vector2(ANCHO_CURSOR, 0)
		if i < _habilitadas.size() and not _habilitadas[i]:
			etiqueta.modulate = COLOR_DESHABILITADO
		add_child(etiqueta)
		_etiquetas.append(etiqueta)
	indice = clampi(indice, 0, maxi(0, _opciones.size() - 1))
	_actualizar_cursor()


func cambiar_texto(i: int, texto: String) -> void:
	_etiquetas[i].text = texto


## Activa el menú y espera una elección. Devuelve el índice o -1 si se canceló.
func elegir() -> int:
	_resultado = SIN_RESULTADO
	activar()
	while _resultado == SIN_RESULTADO:
		await get_tree().process_frame
	return _resultado


func activar() -> void:
	activo = true
	_cuadro_activacion = Engine.get_process_frames()
	_cursor.visible = true
	_actualizar_cursor()
	seleccion_cambiada.emit(indice)


func desactivar() -> void:
	activo = false


## Cancela desde fuera (p. ej. la tecla `menu` cierra el menú de pausa).
func cancelar() -> void:
	if activo:
		activo = false
		_resultado = -1
		cancelado.emit()


func _process(_delta: float) -> void:
	if not activo or _opciones.is_empty() or Engine.get_process_frames() == _cuadro_activacion:
		return
	var nuevo: int = indice
	var filas: int = ceili(float(_opciones.size()) / columnas)
	var fila: int = indice / columnas
	var columna: int = indice % columnas
	if Input.is_action_just_pressed(&"mover_arriba") and fila > 0:
		nuevo = indice - columnas
	elif Input.is_action_just_pressed(&"mover_abajo") and fila < filas - 1:
		nuevo = mini(indice + columnas, _opciones.size() - 1)
	elif Input.is_action_just_pressed(&"mover_izquierda") and columna > 0:
		nuevo = indice - 1
	elif Input.is_action_just_pressed(&"mover_derecha") and columna < columnas - 1 and indice + 1 < _opciones.size():
		nuevo = indice + 1
	elif Input.is_action_just_pressed(&"aceptar"):
		activo = false
		_resultado = indice
		Sonido.efecto(&"aceptar")
		elegido.emit(indice)
		return
	elif Input.is_action_just_pressed(&"cancelar") and permite_cancelar:
		activo = false
		_resultado = -1
		Sonido.efecto(&"cancelar")
		cancelado.emit()
		return
	if nuevo != indice:
		indice = nuevo
		Sonido.efecto(&"cursor")
		_actualizar_cursor()
		seleccion_cambiada.emit(indice)


func _posicion(i: int) -> Vector2:
	return Vector2((i % columnas) * ancho_columna, (i / columnas) * alto_fila)


func _actualizar_cursor() -> void:
	if _cursor != null:
		_cursor.position = _posicion(indice)
