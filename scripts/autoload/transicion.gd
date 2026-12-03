extends CanvasLayer
## Autoload Transicion: fundido a negro y cambio de escena (GDD 3 y 12.1).
## Uso:  await Transicion.cambiar_escena("res://scenes/niveles/nivel_1_guanaco.tscn")

signal escena_cambiada(ruta: String)

const DURACION: float = 0.3

var _cortina: ColorRect
var ocupada: bool = false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cortina = ColorRect.new()
	_cortina.color = Color.BLACK
	_cortina.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cortina.modulate.a = 0.0
	add_child(_cortina)


func a_negro(duracion: float = DURACION) -> void:
	await _fundir(1.0, duracion)


func desde_negro(duracion: float = DURACION) -> void:
	await _fundir(0.0, duracion)


## Funde a negro, cambia de escena y vuelve a mostrar la imagen.
func cambiar_escena(ruta: String) -> void:
	if ocupada:
		return
	ocupada = true
	await a_negro()
	var error: Error = get_tree().change_scene_to_file(ruta)
	if error != OK:
		push_error("Transicion: no se pudo cargar %s (%s)" % [ruta, error_string(error)])
	# change_scene_to_file sustituye la escena al final del cuadro.
	await get_tree().process_frame
	await get_tree().process_frame
	escena_cambiada.emit(ruta)
	await desde_negro()
	ocupada = false


func esta_en_negro() -> bool:
	return _cortina.modulate.a >= 1.0


func _fundir(alfa: float, duracion: float) -> void:
	if duracion <= 0.0:
		_cortina.modulate.a = alfa
		return
	var tween: Tween = create_tween()
	tween.tween_property(_cortina, "modulate:a", alfa, duracion)
	await tween.finished
