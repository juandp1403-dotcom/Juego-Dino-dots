extends SceneTree
## Herramienta: genera el TileSet del prado y la escena del Nivel 0 a partir del mapa en texto.
## Uso (desde la raíz):  godot --headless --path . -s res://tests/herramientas/generar_nivel_0.gd
## OJO: sobrescribe assets/sprites/tiles/prado.tres y scenes/niveles/nivel_0_prado.tscn
## (los cambios hechos a mano en el editor se pierden). Ejecutar antes:  godot --headless --import

const RUTA_ATLAS: String = "res://assets/sprites/tiles/prado.png"
const RUTA_TILESET: String = "res://assets/sprites/tiles/prado.tres"
const RUTA_ESCENA: String = "res://scenes/niveles/nivel_0_prado.tscn"
const RUTA_SCRIPT: String = "res://scripts/niveles/nivel_0_prado.gd"
const T: int = 16
const COLUMNAS_ATLAS: int = 8

## Casillas sueltas del atlas, en el orden de generar_sprites_mapa.py.
enum Casilla { PASTO, FLORES, PASTO_2, COPA, TRONCO, BOSQUE, ROCA, ARBUSTO, COSTILLAS, CRANEO, HUEVO }
## Camino y agua tienen 16 variantes con bordes: índice base + máscara de vecinos (N=1, E=2, S=4, O=8).
const CAMINO_BASE: int = 16
const AGUA_BASE: int = 32
const BLOQUEAN: Array[int] = [
	Casilla.COPA, Casilla.TRONCO, Casilla.BOSQUE, Casilla.ROCA,
	Casilla.ARBUSTO, Casilla.COSTILLAS, Casilla.CRANEO,
]
const VECINOS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

## Pantalla fija como en los RPG de GBA: el mapa mide 15x10 casillas (= 240x160 px).
## Leyenda del mapa:
##   T bosque denso   A árbol (copa; el tronco va en la casilla de abajo, marcada con |)
##   . pasto   , flores   = camino   ~ agua   o roca   b arbusto
##   r costillas de dino   c cráneo de dino   e huevo roto (decorado, no bloquea)
##   S inicio del jugador (camino)   N salida norte (camino)
##   E esqueleto con la bolsa (ocupa E y la casilla X de su derecha)
const MAPA: PackedStringArray = [
	"TTTTTTANATTTTTT",
	"TA.A.,|=|.,A.AT",
	"T|.|.e.=...|.|T",
	"T.c....=.....bT",
	"T..,...=.....rT",
	"T.~~...=EX....T",
	"T~~~...=...e..T",
	"T.~~..,=..o...T",
	"T.....,S......T",
	"TTTTTTTTTTTTTTT",
]
const CAMINO: String = "=NS"
const SUELO: Dictionary = {",": Casilla.FLORES}
const OBSTACULOS: Dictionary = {
	"T": Casilla.BOSQUE, "A": Casilla.COPA, "|": Casilla.TRONCO, "o": Casilla.ROCA, "b": Casilla.ARBUSTO,
	"r": Casilla.COSTILLAS, "c": Casilla.CRANEO, "e": Casilla.HUEVO,
}


func _initialize() -> void:
	await process_frame
	if not _comprobar_mapa():
		quit(1)
		return
	var tileset: TileSet = _crear_tileset()
	var escena: PackedScene = PackedScene.new()
	var raiz: Node2D = _crear_nivel(tileset)
	var error: Error = escena.pack(raiz)
	if error == OK:
		error = ResourceSaver.save(escena, RUTA_ESCENA)
	print("Escena %s: %s" % [RUTA_ESCENA, error_string(error)])
	raiz.free()
	quit(0 if error == OK else 1)


func _comprobar_mapa() -> bool:
	var ok: bool = true
	for y: int in MAPA.size():
		if MAPA[y].length() != MAPA[0].length():
			printerr("Fila %d: mide %d y no %d" % [y, MAPA[y].length(), MAPA[0].length()])
			ok = false
		for x: int in MAPA[y].length():
			var c: String = MAPA[y][x]
			var abajo: String = MAPA[y + 1][x] if y + 1 < MAPA.size() else ""
			if c == "A" and abajo != "|":
				printerr("Árbol en (%d,%d) sin tronco debajo" % [x, y])
				ok = false
	return ok


func _crear_tileset() -> TileSet:
	var tileset: TileSet = TileSet.new()
	tileset.tile_size = Vector2i(T, T)
	tileset.add_physics_layer()
	tileset.set_physics_layer_collision_layer(0, 1)  # capa 1: Muros
	tileset.set_physics_layer_collision_mask(0, 0)
	var fuente: TileSetAtlasSource = TileSetAtlasSource.new()
	fuente.texture = load(RUTA_ATLAS)
	fuente.texture_region_size = Vector2i(T, T)
	tileset.add_source(fuente, 0)
	var mitad: float = T / 2.0
	var cuadrado: PackedVector2Array = [
		Vector2(-mitad, -mitad), Vector2(mitad, -mitad), Vector2(mitad, mitad), Vector2(-mitad, mitad),
	]
	var indices: Array[int] = []
	for i: int in Casilla.size():
		indices.append(i)
	for i: int in 16:
		indices.append(CAMINO_BASE + i)
		indices.append(AGUA_BASE + i)
	for i: int in indices:
		var coords: Vector2i = _coords_atlas(i)
		fuente.create_tile(coords)
		if i in BLOQUEAN or i >= AGUA_BASE:
			var datos: TileData = fuente.get_tile_data(coords, 0)
			datos.add_collision_polygon(0)
			datos.set_collision_polygon_points(0, 0, cuadrado)
	var error: Error = ResourceSaver.save(tileset, RUTA_TILESET)
	print("TileSet %s: %s" % [RUTA_TILESET, error_string(error)])
	return load(RUTA_TILESET)


func _coords_atlas(casilla: int) -> Vector2i:
	return Vector2i(casilla % COLUMNAS_ATLAS, casilla / COLUMNAS_ATLAS)


func _crear_nivel(tileset: TileSet) -> Node2D:
	var raiz: Node2D = Node2D.new()
	raiz.name = "Nivel0Prado"
	raiz.set_script(load(RUTA_SCRIPT))

	var suelo: TileMapLayer = _capa(raiz, "Suelo", tileset)
	var obstaculos: TileMapLayer = _capa(raiz, "Obstaculos", tileset)
	var entidades: Node2D = _hijo(raiz, Node2D.new(), "Entidades", raiz)
	entidades.y_sort_enabled = true
	var puntos: Node2D = _hijo(raiz, Node2D.new(), "Puntos", raiz)
	var salidas: Node2D = _hijo(raiz, Node2D.new(), "Salidas", raiz)

	var inicio: Vector2i = Vector2i.ZERO
	var esqueleto: Vector2i = Vector2i.ZERO
	var salida_norte: Array[Vector2i] = []
	for y: int in MAPA.size():
		for x: int in MAPA[y].length():
			var c: String = MAPA[y][x]
			var celda: Vector2i = Vector2i(x, y)
			suelo.set_cell(celda, 0, _coords_atlas(_casilla_suelo(celda)))
			if OBSTACULOS.has(c):
				obstaculos.set_cell(celda, 0, _coords_atlas(OBSTACULOS[c]))
			match c:
				"S":
					inicio = celda
				"E":
					esqueleto = celda
				"N":
					salida_norte.append(celda)

	var jugador: Node2D = (load("res://scenes/entidades/jugador.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_hijo(entidades, jugador, "Jugador", raiz)
	jugador.position = _centro(inicio)

	var cuerpo: StaticBody2D = StaticBody2D.new()
	cuerpo.set_script(load("res://scripts/entidades/interactuable.gd"))
	cuerpo.collision_layer = 1 << 3  # capa 4: Interactuables
	cuerpo.collision_mask = 0
	_hijo(entidades, cuerpo, "Esqueleto", raiz)
	cuerpo.position = _centro(esqueleto) + Vector2(T / 2.0, 0)  # entre sus dos casillas
	_forma(cuerpo, Vector2(T * 2 - 2, T - 2), raiz)
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = load("res://assets/sprites/tiles/esqueleto_bolsa.png")
	sprite.offset = Vector2(0, -2)
	_hijo(cuerpo, sprite, "Sprite", raiz)

	var marcador_inicio: Marker2D = _hijo(puntos, Marker2D.new(), "Inicio", raiz)
	marcador_inicio.position = _centro(inicio)
	marcador_inicio.set_meta(&"direccion", Vector2i.UP)
	var marcador_norte: Marker2D = _hijo(puntos, Marker2D.new(), "Norte", raiz)
	marcador_norte.position = _centro(salida_norte[0] + Vector2i.DOWN)
	marcador_norte.set_meta(&"direccion", Vector2i.DOWN)

	var salida: Area2D = Area2D.new()
	salida.set_script(load("res://scripts/entidades/salida.gd"))
	salida.collision_layer = 1 << 4  # capa 5: Salidas
	salida.collision_mask = 0
	salida.monitoring = false
	_hijo(salidas, salida, "SalidaNorte", raiz)
	salida.position = (_centro(salida_norte[0]) + _centro(salida_norte[-1])) / 2.0
	_forma(salida, Vector2(T * salida_norte.size() - 2, T - 2), raiz)
	return raiz


## Casilla de suelo: camino y agua eligen la variante según sus vecinos; el pasto alterna 2 dibujos.
func _casilla_suelo(celda: Vector2i) -> int:
	var c: String = MAPA[celda.y][celda.x]
	if c in CAMINO:
		return CAMINO_BASE + _mascara(celda, CAMINO, true)
	if c == "~":
		return AGUA_BASE + _mascara(celda, "~", false)
	if SUELO.has(c):
		return SUELO[c]
	return Casilla.PASTO if (celda.x * 7 + celda.y * 13) % 5 != 0 else Casilla.PASTO_2


## Bits de los vecinos del mismo tipo. Fuera del mapa cuenta como `fuera` (el camino sigue).
func _mascara(celda: Vector2i, tipos: String, fuera: bool) -> int:
	var mascara: int = 0
	for i: int in VECINOS.size():
		var v: Vector2i = celda + VECINOS[i]
		var igual: bool = fuera
		if v.y >= 0 and v.y < MAPA.size() and v.x >= 0 and v.x < MAPA[v.y].length():
			igual = MAPA[v.y][v.x] in tipos
		if igual:
			mascara |= 1 << i
	return mascara


func _capa(raiz: Node, nombre: String, tileset: TileSet) -> TileMapLayer:
	var capa: TileMapLayer = TileMapLayer.new()
	capa.tile_set = tileset
	return _hijo(raiz, capa, nombre, raiz)


func _forma(padre: Node, tam: Vector2, raiz: Node) -> void:
	var forma: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = tam
	forma.shape = rect
	_hijo(padre, forma, "Forma", raiz)


func _hijo(padre: Node, nodo: Node, nombre: String, raiz: Node) -> Node:
	nodo.name = nombre
	padre.add_child(nodo)
	nodo.owner = raiz
	return nodo


func _centro(celda: Vector2i) -> Vector2:
	return Vector2(celda * T) + Vector2.ONE * (T / 2.0)
