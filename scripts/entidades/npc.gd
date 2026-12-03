class_name Npc
extends Interactuable
## Personaje del mapa con quien se habla (capa 3, NPC). Usa una hoja de 3 cuadros x 4
## direcciones como la del jugador (filas: abajo, arriba, izquierda, derecha).
## Al hablarle se gira hacia el jugador; luego hace su `accion` o dice sus `textos`.
## Con `decir`, la caja muestra su nombre y, la primera vez que habla, antes se presenta.
## `caminar` lo mueve una casilla (por ejemplo, Steller al apartarse de la salida).

const TAM_CASILLA: int = 16
const SEGUNDOS_POR_CASILLA: float = 0.25
const FILA_DIRECCION: Dictionary[Vector2i, int] = {
	Vector2i.DOWN: 0, Vector2i.UP: 1, Vector2i.LEFT: 2, Vector2i.RIGHT: 3,
}

@export var textura: Texture2D
@export var direccion: Vector2i = Vector2i.DOWN
## Si es false, no se gira al hablarle.
@export var mirar_al_jugador: bool = true
## Quién habla en la caja de texto.
@export var nombre: String = ""
## Lo primero que dice en toda la partida (vacío = no se presenta).
@export var presentacion: String = ""

var casilla: Vector2i = Vector2i.ZERO
var caminando: bool = false
var _pasos: int = 0

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	if textura != null:
		sprite.texture = textura
	casilla = Vector2i((position / TAM_CASILLA).floor())
	_mostrar_cuadro(0)


func colocar(p_casilla: Vector2i, p_direccion: Vector2i) -> void:
	casilla = p_casilla
	position = _a_posicion(casilla)
	mirar(p_direccion)


func mirar(p_direccion: Vector2i) -> void:
	if FILA_DIRECCION.has(p_direccion):
		direccion = p_direccion
	_mostrar_cuadro(0)


## Camina una casilla hacia `p_direccion` (no revisa obstáculos: lo usan las escenas).
func caminar(p_direccion: Vector2i) -> void:
	mirar(p_direccion)
	caminando = true
	casilla += p_direccion
	_pasos += 1
	_mostrar_cuadro(1 if _pasos % 2 == 1 else 2)
	var tween: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "position", _a_posicion(casilla), SEGUNDOS_POR_CASILLA)
	tween.parallel().tween_callback(_mostrar_cuadro.bind(0)).set_delay(SEGUNDOS_POR_CASILLA * 0.5)
	await tween.finished
	position = _a_posicion(casilla)
	caminando = false


## Saltito para que se note quién habla.
func saltar() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(sprite, "position:y", -4.0, 0.09)
	tween.tween_property(sprite, "position:y", 0.0, 0.09)


func interactuar(jugador: Node) -> void:
	if mirar_al_jugador and jugador != null and "direccion" in jugador:
		mirar(-(jugador.direccion as Vector2i))
	revisado.emit(jugador)
	if accion.is_valid():
		await accion.call(jugador)
	elif not textos.is_empty():
		await decir(Array(textos))


func decir(lineas: Variant) -> void:
	await presentarse()
	await Dialogo.decir(lineas, nombre)


func preguntar(texto: String, opciones: PackedStringArray) -> int:
	await presentarse()
	return await Dialogo.preguntar(texto, opciones, true, nombre)


## Dice su presentación si todavía no lo ha hecho en esta partida. True si la dijo ahora.
func presentarse() -> bool:
	var bandera: StringName = StringName("presentado_" + nombre.to_lower())
	if presentacion.is_empty() or EstadoJuego.bandera(bandera):
		return false
	EstadoJuego.poner_bandera(bandera)
	await Dialogo.decir(presentacion, nombre)
	return true


func _a_posicion(c: Vector2i) -> Vector2:
	return Vector2(c * TAM_CASILLA) + Vector2.ONE * (TAM_CASILLA / 2.0)


func _mostrar_cuadro(columna: int) -> void:
	if sprite != null:
		sprite.frame = FILA_DIRECCION.get(direccion, 0) * 3 + columna
