class_name Nivel
extends Node2D
## Base de los niveles del mapa. Estructura esperada de la escena:
##   Suelo (TileMapLayer)        pasto, camino y agua
##   Obstaculos (TileMapLayer)   árboles, rocas, huesos… (capa 1, Muros)
##   Entidades (Node2D, y_sort)  Jugador y objetos/NPC
##   Puntos (Node2D)             Marker2D de aparición (meta "direccion": Vector2i)
## Coloca al jugador, ajusta la cámara y atiende interacciones, salidas y el menú de pausa.

const ESCENA_MENU_PAUSA: PackedScene = preload("res://scenes/ui/menu_pausa.tscn")
const PUNTO_INICIO: StringName = &"Inicio"
const TEXTO_PROXIMAMENTE: String = "Próximamente…"

var menu_abierto: bool = false

@onready var suelo: TileMapLayer = $Suelo
@onready var jugador: Jugador = $Entidades/Jugador
@onready var puntos: Node2D = $Puntos


func _ready() -> void:
	var punto: StringName = EstadoJuego.punto_entrada
	EstadoJuego.punto_entrada = &""
	if punto == &"" and EstadoJuego.escena_actual == scene_file_path:
		jugador.colocar(EstadoJuego.posicion_jugador, EstadoJuego.direccion_jugador)
	else:
		var marcador: Marker2D = puntos.get_node_or_null(String(punto)) as Marker2D
		if marcador == null:
			marcador = puntos.get_node(String(PUNTO_INICIO)) as Marker2D
		jugador.colocar(Jugador.a_casilla(marcador.position), marcador.get_meta(&"direccion", Vector2i.UP))
	EstadoJuego.escena_actual = scene_file_path
	_guardar_posicion()

	var rect: Rect2i = suelo.get_used_rect()
	jugador.limites = rect
	jugador.ajustar_camara(Rect2i(rect.position * Jugador.TAM_CASILLA, rect.size * Jugador.TAM_CASILLA))
	jugador.paso_terminado.connect(_al_terminar_paso)
	jugador.interaccion_pedida.connect(_al_pedir_interaccion)
	jugador.salida_pisada.connect(_al_pisar_salida)
	jugador.menu_pedido.connect(abrir_menu_pausa)


func _guardar_posicion() -> void:
	EstadoJuego.posicion_jugador = jugador.casilla
	EstadoJuego.direccion_jugador = jugador.direccion


func _al_terminar_paso(_casilla: Vector2i) -> void:
	_guardar_posicion()


func _al_pedir_interaccion(objeto: Node) -> void:
	jugador.bloqueado = true
	_guardar_posicion()
	await objeto.interactuar(jugador)
	jugador.bloqueado = false


func _al_pisar_salida(salida: Node) -> void:
	jugador.bloqueado = true
	if not salida.activa:
		if not salida.mensaje_bloqueada.is_empty():
			await Dialogo.decir(salida.mensaje_bloqueada)
		await jugador.paso_forzado(-jugador.direccion)
		jugador.bloqueado = false
		return
	if salida.destino.is_empty():
		await Dialogo.decir(TEXTO_PROXIMAMENTE)
		jugador.bloqueado = false
		return
	EstadoJuego.punto_entrada = salida.punto_destino
	await Transicion.cambiar_escena(salida.destino)


func abrir_menu_pausa() -> void:
	if menu_abierto:
		return
	menu_abierto = true
	jugador.bloqueado = true
	_guardar_posicion()
	var menu: MenuPausa = ESCENA_MENU_PAUSA.instantiate()
	add_child(menu)
	await menu.abrir()
	if is_instance_valid(menu):
		menu.queue_free()
	menu_abierto = false
	jugador.bloqueado = false
