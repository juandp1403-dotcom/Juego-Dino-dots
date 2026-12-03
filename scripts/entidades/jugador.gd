class_name Jugador
extends CharacterBody2D
## Jugador en el mapa (GDD 12.4): se mueve por casillas de 16 px con un Tween y
## nunca cambia de dirección a mitad de casilla. Antes de moverse revisa la casilla
## destino con una consulta de física (capas Muros, NPC e Interactuables).
## Una pulsación corta solo gira al personaje; mantener la tecla lo hace caminar.
## `aceptar` revisa la casilla de enfrente; `menu` pide el menú de pausa.

signal paso_terminado(casilla: Vector2i)
signal interaccion_pedida(objeto: Node)
signal salida_pisada(salida: Node)
signal menu_pedido

const TAM_CASILLA: int = 16
const SEGUNDOS_POR_CASILLA: float = 0.2
## Si la tecla se suelta antes de este tiempo, el jugador solo gira.
const SEGUNDOS_GIRO: float = 0.09
const SEGUNDOS_CHOQUE: float = 0.25

const CAPA_MUROS: int = 1 << 0
const CAPA_NPC: int = 1 << 2
const CAPA_INTERACTUABLES: int = 1 << 3
const CAPA_SALIDAS: int = 1 << 4
const MASCARA_BLOQUEO: int = CAPA_MUROS | CAPA_NPC | CAPA_INTERACTUABLES
const MASCARA_INTERACCION: int = CAPA_NPC | CAPA_INTERACTUABLES

const TEXTURAS: Dictionary[String, Texture2D] = {
	"hombre": preload("res://assets/sprites/personajes/hombre.png"),
	"mujer": preload("res://assets/sprites/personajes/mujer.png"),
}
## Fila de la hoja de sprites para cada dirección (columnas: quieto, paso A, paso B).
const FILA_DIRECCION: Dictionary[Vector2i, int] = {
	Vector2i.DOWN: 0, Vector2i.UP: 1, Vector2i.LEFT: 2, Vector2i.RIGHT: 3,
}
const ACCIONES: Array = [
	[&"mover_arriba", Vector2i.UP], [&"mover_abajo", Vector2i.DOWN],
	[&"mover_izquierda", Vector2i.LEFT], [&"mover_derecha", Vector2i.RIGHT],
]

var casilla: Vector2i = Vector2i.ZERO
var direccion: Vector2i = Vector2i.DOWN
var moviendo: bool = false
## Lo pone el nivel durante diálogos, menús y combates.
var bloqueado: bool = false
## Casillas del mapa; fuera de ellas no se puede caminar (vacío = sin límite).
var limites: Rect2i = Rect2i()

var _tiempo_pulsado: float = 0.0
var _girando: bool = false
var _seguir_caminando: bool = false
var _pasos: int = 0
var _ignorar_pulsaciones: bool = false

@onready var sprite: Sprite2D = $Sprite
@onready var camara: Camera2D = $Camara


func _ready() -> void:
	sprite.texture = TEXTURAS.get(EstadoJuego.personaje_visible(), TEXTURAS["hombre"])
	_mostrar_cuadro(0)


static func a_posicion(c: Vector2i) -> Vector2:
	return Vector2(c * TAM_CASILLA) + Vector2.ONE * (TAM_CASILLA / 2.0)


static func a_casilla(p: Vector2) -> Vector2i:
	return Vector2i((p / TAM_CASILLA).floor())


func colocar(p_casilla: Vector2i, p_direccion: Vector2i = Vector2i.DOWN) -> void:
	casilla = p_casilla
	position = a_posicion(casilla)
	if FILA_DIRECCION.has(p_direccion):
		direccion = p_direccion
	_mostrar_cuadro(0)
	camara.reset_smoothing()


## Ajusta los límites de la cámara al rectángulo del mapa (en píxeles).
func ajustar_camara(rect: Rect2i) -> void:
	camara.limit_left = rect.position.x
	camara.limit_top = rect.position.y
	camara.limit_right = rect.end.x
	camara.limit_bottom = rect.end.y
	camara.reset_smoothing()


func puede_actuar() -> bool:
	return not (moviendo or bloqueado or Dialogo.activo or Transicion.ocupada)


func _physics_process(delta: float) -> void:
	if bloqueado or Dialogo.activo or Transicion.ocupada:
		_ignorar_pulsaciones = true
		return
	if moviendo:
		return
	# Primer cuadro de física tras un texto, un menú o un cambio de escena: si la pantalla va
	# más rápido que la física (p. ej. a 144 Hz), la tecla que cerró el texto todavía cuenta
	# como "recién pulsada" aquí y volvería a hablar con el NPC. Se ignora.
	var ignorar: bool = _ignorar_pulsaciones
	_ignorar_pulsaciones = false
	if not ignorar and Input.is_action_just_pressed(&"menu"):
		_seguir_caminando = false
		menu_pedido.emit()
		return
	if not ignorar and Input.is_action_just_pressed(&"aceptar"):
		_seguir_caminando = false
		_interactuar()
		return
	var dir: Vector2i = _direccion_pulsada()
	if dir == Vector2i.ZERO:
		_girando = false
		_seguir_caminando = false
		return
	if dir != direccion and not _seguir_caminando:
		# Pulsación nueva hacia otro lado: primero gira; si se mantiene, caminará.
		direccion = dir
		_tiempo_pulsado = 0.0
		_girando = true
		_mostrar_cuadro(0)
		return
	if _girando:
		_tiempo_pulsado += delta
		if _tiempo_pulsado < SEGUNDOS_GIRO:
			return
		_girando = false
	direccion = dir
	_intentar_paso()


func _direccion_pulsada() -> Vector2i:
	# Si ya camina en una dirección y sigue pulsada, se mantiene (evita zigzag).
	for par: Array in ACCIONES:
		if par[1] == direccion and Input.is_action_pressed(par[0]):
			return direccion
	for par: Array in ACCIONES:
		if Input.is_action_pressed(par[0]):
			return par[1]
	return Vector2i.ZERO


## True si se puede caminar a la casilla: dentro del mapa y sin muros, NPC ni objetos.
func casilla_libre(destino: Vector2i) -> bool:
	if limites.has_area() and not limites.has_point(destino):
		return false
	return _consultar(destino, MASCARA_BLOQUEO, true, false) == null


func casilla_de_enfrente() -> Vector2i:
	return casilla + direccion


## Paso dado por el juego (escenas): ignora las teclas. Devuelve false si estaba bloqueado.
func paso_forzado(p_direccion: Vector2i) -> bool:
	direccion = p_direccion
	_seguir_caminando = false
	if moviendo or not casilla_libre(casilla + direccion):
		_mostrar_cuadro(0)
		return false
	await _avanzar(false)
	return true


func _intentar_paso() -> void:
	var destino: Vector2i = casilla + direccion
	if not casilla_libre(destino):
		await _chocar()
		return
	await _avanzar(true)


func _avanzar(revisar_salidas: bool) -> void:
	var destino: Vector2i = casilla + direccion
	moviendo = true
	casilla = destino
	_pasos += 1
	var paso: int = 1 if _pasos % 2 == 1 else 2
	_mostrar_cuadro(paso)
	var tween: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "position", a_posicion(destino), SEGUNDOS_POR_CASILLA)
	tween.parallel().tween_callback(_mostrar_cuadro.bind(0)).set_delay(SEGUNDOS_POR_CASILLA * 0.5)
	await tween.finished
	position = a_posicion(casilla)
	moviendo = false
	_seguir_caminando = revisar_salidas
	paso_terminado.emit(casilla)
	if not revisar_salidas:
		return
	var salida: Object = _consultar(casilla, CAPA_SALIDAS, false, true)
	if salida != null:
		_seguir_caminando = false
		salida_pisada.emit(salida)


## Choque contra un obstáculo: anda en el sitio un momento (sin moverse de casilla).
func _chocar() -> void:
	moviendo = true
	_pasos += 1
	_mostrar_cuadro(1 if _pasos % 2 == 1 else 2)
	await get_tree().create_timer(SEGUNDOS_CHOQUE * 0.5, true, true).timeout
	_mostrar_cuadro(0)
	await get_tree().create_timer(SEGUNDOS_CHOQUE * 0.5, true, true).timeout
	moviendo = false


func _interactuar() -> void:
	var objeto: Object = _consultar(casilla_de_enfrente(), MASCARA_INTERACCION, true, true)
	if objeto != null and objeto.has_method(&"interactuar"):
		interaccion_pedida.emit(objeto)


## Devuelve el primer cuerpo o área que ocupa el centro de la casilla (o null).
func _consultar(c: Vector2i, mascara: int, cuerpos: bool, areas: bool) -> Object:
	var parametros: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
	parametros.position = a_posicion(c)
	parametros.collision_mask = mascara
	parametros.collide_with_bodies = cuerpos
	parametros.collide_with_areas = areas
	parametros.exclude = [get_rid()]
	var resultado: Array[Dictionary] = get_world_2d().direct_space_state.intersect_point(parametros, 1)
	return null if resultado.is_empty() else resultado[0]["collider"]


func _mostrar_cuadro(columna: int) -> void:
	if sprite != null:
		sprite.frame = FILA_DIRECCION.get(direccion, 0) * 3 + columna
