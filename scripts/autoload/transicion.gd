extends CanvasLayer
## Autoload Transicion: fundido a negro y cambio de escena (GDD 3 y 12.1).
## De un escenario a otro, la pantalla se cierra en un círculo sobre el jugador y se vuelve a abrir.
## Uso:  await Transicion.cambiar_escena("res://scenes/niveles/nivel_1_guanaco.tscn")

signal escena_cambiada(ruta: String)

const DURACION: float = 0.3
const DURACION_CIRCULO: float = 0.45
## El primer cuadro de un nivel tarda más: se espera en negro para que la apertura se vea entera.
const CUADROS_DE_CARGA: int = 5
const TAMANO: Vector2 = Vector2(240, 160)
const RUTA_JUGADOR: NodePath = ^"Entidades/Jugador"
const CENTRO_JUGADOR: Vector2 = Vector2(0, -10)
const SHADER: String = """
shader_type canvas_item;
uniform vec2 centro;
uniform float radio = 0.0;
void fragment() {
	COLOR.a *= step(radio, distance(floor(UV * vec2(240.0, 160.0)) + 0.5, centro));
}
"""

var _cortina: ColorRect
var _material: ShaderMaterial
var ocupada: bool = false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_material = ShaderMaterial.new()
	_material.shader = Shader.new()
	_material.shader.code = SHADER
	_fijar_radio(0.0)
	_cortina = ColorRect.new()
	_cortina.color = Color.BLACK
	_cortina.size = TAMANO
	_cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cortina.modulate.a = 0.0
	_cortina.material = _material
	add_child(_cortina)


func a_negro(duracion: float = DURACION) -> void:
	await _fundir(1.0, duracion)


func desde_negro(duracion: float = DURACION) -> void:
	await _fundir(0.0, duracion)


## Cierra la pantalla, cambia de escena y la vuelve a abrir. `resumen` (opcional) se lee sobre la escena nueva.
func cambiar_escena(ruta: String, resumen: String = "") -> void:
	if ocupada:
		return
	ocupada = true
	if not esta_en_negro():
		await _cerrar_o_abrir(false)
	var error: Error = get_tree().change_scene_to_file(ruta)
	if error != OK:
		push_error("Transicion: no se pudo cargar %s (%s)" % [ruta, error_string(error)])
	# change_scene_to_file sustituye la escena al final del cuadro.
	for i: int in CUADROS_DE_CARGA:
		await get_tree().process_frame
	escena_cambiada.emit(ruta)
	await _cerrar_o_abrir(true)
	if not resumen.is_empty():
		await Dialogo.subtitulo(resumen)
	ocupada = false


func esta_en_negro() -> bool:
	return _cortina.modulate.a >= 1.0


## Con un jugador en la escena, en círculo sobre él; si no, con un fundido.
func _cerrar_o_abrir(abrir: bool) -> void:
	var escena: Node = get_tree().current_scene
	var jugador: Node2D = escena.get_node_or_null(RUTA_JUGADOR) as Node2D if escena != null else null
	if jugador == null:
		await _fundir(0.0 if abrir else 1.0, DURACION)
		return
	var centro: Vector2 = (jugador.get_global_transform_with_canvas().origin + CENTRO_JUGADOR).clamp(Vector2.ZERO, TAMANO)
	_material.set_shader_parameter(&"centro", centro)
	# Hasta la esquina más lejana.
	var radio: float = centro.distance_to(Vector2(0.0 if centro.x > TAMANO.x / 2.0 else TAMANO.x, 0.0 if centro.y > TAMANO.y / 2.0 else TAMANO.y))
	_fijar_radio(0.0 if abrir else radio)
	_cortina.modulate.a = 1.0
	var tween: Tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if abrir else Tween.EASE_OUT)
	tween.tween_method(_fijar_radio, 0.0 if abrir else radio, radio if abrir else 0.0, DURACION_CIRCULO)
	await tween.finished
	if abrir:
		_cortina.modulate.a = 0.0
	_fijar_radio(0.0)


func _fijar_radio(radio: float) -> void:
	_material.set_shader_parameter(&"radio", radio)


func _fundir(alfa: float, duracion: float) -> void:
	if duracion <= 0.0:
		_cortina.modulate.a = alfa
		return
	var tween: Tween = create_tween()
	tween.tween_property(_cortina, "modulate:a", alfa, duracion)
	await tween.finished
