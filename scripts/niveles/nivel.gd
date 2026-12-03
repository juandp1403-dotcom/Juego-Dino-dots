class_name Nivel
extends Node2D
## Base de los niveles del mapa. Estructura esperada de la escena:
##   Fondo (Sprite2D)            el nivel pintado (tests/herramientas/pintar_mapas.py)
##   Suelo (TileMapLayer)        pasto, camino y agua; oculta, solo colisiones
##   Obstaculos (TileMapLayer)   árboles, rocas, huesos… (capa 1, Muros); oculta, solo colisiones
##   Entidades (Node2D, y_sort)  Jugador y objetos/NPC
##   Puntos (Node2D)             Marker2D de aparición (meta "direccion": Vector2i)
## Coloca al jugador, ajusta la cámara y atiende interacciones, salidas y el menú de pausa.

const ESCENA_MENU_PAUSA: PackedScene = preload("res://scenes/ui/menu_pausa.tscn")
const ESCENA_COMBATE: PackedScene = preload("res://scenes/combate/pantalla_combate.tscn")
const PUNTO_INICIO: StringName = &"Inicio"
const TEXTO_PROXIMAMENTE: String = "Próximamente…"

var menu_abierto: bool = false

@onready var suelo: TileMapLayer = $Suelo
@onready var jugador: Jugador = $Entidades/Jugador
@onready var puntos: Node2D = $Puntos


func _ready() -> void:
	Sonido.escena(scene_file_path.get_file().get_basename())
	var punto: StringName = EstadoJuego.punto_entrada
	EstadoJuego.punto_entrada = &""
	if punto == &"" and EstadoJuego.escena_actual == scene_file_path and not _bloqueada(EstadoJuego.posicion_jugador):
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


## Una partida guardada antes de un cambio del mapa puede quedar sobre un obstáculo nuevo.
func _bloqueada(casilla: Vector2i) -> bool:
	var datos: TileData = ($Obstaculos as TileMapLayer).get_cell_tile_data(casilla)
	return datos != null and datos.get_collision_polygons_count(0) > 0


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
	Sonido.efecto(&"paso")
	await Transicion.cambiar_escena(salida.destino)


## Muestra el combate y devuelve su resultado. Si el jugador pierde, la pantalla se queda en
## negro: el nivel decide qué mostrar después.
func _combatir(rivales: Array[DinoInstancia], opciones: Dictionary) -> int:
	var pantalla: PantallaCombate = ESCENA_COMBATE.instantiate()
	add_child(pantalla)
	var resultado: int = await pantalla.combatir(EstadoJuego.equipo, rivales, opciones)
	if resultado != MotorCombate.Resultado.VICTORIA:
		await Transicion.a_negro(0.0)
	pantalla.queue_free()
	return resultado


func _caminar(npc: Npc, direccion: Vector2i, casillas: int) -> void:
	for i: int in casillas:
		await npc.caminar(direccion)


func abrir_menu_pausa() -> void:
	if menu_abierto:
		return
	menu_abierto = true
	jugador.bloqueado = true
	_guardar_posicion()
	Sonido.efecto(&"menu")
	var menu: MenuPausa = ESCENA_MENU_PAUSA.instantiate()
	add_child(menu)
	await menu.abrir()
	if is_instance_valid(menu):
		menu.queue_free()
	menu_abierto = false
	jugador.bloqueado = false
