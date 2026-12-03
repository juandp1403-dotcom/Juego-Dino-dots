extends SceneTree
## Herramienta: genera el TileSet del prado y las escenas de los niveles a partir de sus
## mapas en texto.
## Uso (desde la raíz):  godot --headless --path . -s res://tests/herramientas/generar_niveles.gd
## OJO: sobrescribe assets/sprites/tiles/prado.tres y las escenas de scenes/niveles/
## (los cambios hechos a mano en el editor se pierden). Ejecutar antes:
##   python tests/herramientas/pintar_mapas.py   (pinta el fondo de cada nivel desde estos mapas)
##   godot --headless --import
## Las casillas solo ponen las colisiones: en el juego se ve el fondo pintado.

const RUTA_ATLAS: String = "res://assets/sprites/tiles/prado.png"
const RUTA_TILESET: String = "res://assets/sprites/tiles/prado.tres"
const RUTA_NIVEL_0: String = "res://scenes/niveles/nivel_0_prado.tscn"
const RUTA_NIVEL_1: String = "res://scenes/niveles/nivel_1_guanaco.tscn"
const RUTA_NIVEL_2: String = "res://scenes/niveles/nivel_2_tesos.tscn"
const RUTA_NIVEL_3: String = "res://scenes/niveles/nivel_3_ladera.tscn"
const RUTA_NIVEL_4: String = "res://scenes/niveles/nivel_4_cueva.tscn"
const RUTA_NIVEL_5: String = "res://scenes/niveles/nivel_5_cima.tscn"
const RUTA_NIVEL_5_POSTGAME: String = "res://scenes/niveles/nivel_5_postgame.tscn"
const ESCENA_JUGADOR: String = "res://scenes/entidades/jugador.tscn"
const ESCENA_NPC: String = "res://scenes/entidades/npc.tscn"
const SCRIPT_INTERACTUABLE: String = "res://scripts/entidades/interactuable.gd"
const SCRIPT_SALIDA: String = "res://scripts/entidades/salida.gd"
const SCRIPT_LLAMA: String = "res://scripts/entidades/llama.gd"
## Nombre que se ve al hablar, si no es el del nodo.
const NOMBRES: Dictionary[String, String] = {"Rosendo": "Jefe Rosendo", "Lucia": "Lucía", "Sekita": "Profesor Sekita"}
const RUTA_FONDOS: String = "res://assets/sprites/mapas/%s.png"
const T: int = 16
const COLUMNAS_ATLAS: int = 8
const CAPA_INTERACTUABLES: int = 1 << 3
const CAPA_SALIDAS: int = 1 << 4

## Casillas sueltas del atlas, en el orden de generar_sprites_mapa.py.
enum Casilla {
	PASTO, FLORES, PASTO_2, COPA, TRONCO, BOSQUE, ROCA, ARBUSTO, COSTILLAS, CRANEO, HUEVO,
	TIENDA_AI, TIENDA_AD, TIENDA_BI, TIENDA_BD, FOGATA,
}
## Camino y agua tienen 16 variantes con bordes: índice base + máscara de vecinos (N=1, E=2, S=4, O=8).
const CAMINO_BASE: int = 16
const AGUA_BASE: int = 32
const BLOQUEAN: Array[int] = [
	Casilla.COPA, Casilla.TRONCO, Casilla.BOSQUE, Casilla.ROCA,
	Casilla.ARBUSTO, Casilla.COSTILLAS, Casilla.CRANEO,
	Casilla.TIENDA_AI, Casilla.TIENDA_AD, Casilla.TIENDA_BI, Casilla.TIENDA_BD, Casilla.FOGATA,
]
const VECINOS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

## Leyenda de los mapas (pantalla fija de 15x10 casillas = 240x160 px):
##   T bosque denso   A árbol (copa; el tronco va en la casilla de abajo, marcada con |)
##   . pasto   , flores   = camino   ~ agua   o roca   b arbusto
##   r costillas de dino   c cráneo de dino   e huevo roto (decorado, no bloquea)
##   P p / Q q  tienda de pieles de 2x2 (arriba izq./der., abajo izq./der.)   f fogata
##   R roble (tronco; la copa va sobre el bosque)   G roble grande (abajo a la izquierda) con sus casillas g
##   O montón de rocas   M muro de rocas   B arbusto quemado   h H matas de pasto (no bloquean)
##   L lava   X roca de 2x2 donde está una bestia
##   N U S  camino con salida o inicio (las salidas y los puntos se definen en NIVELES)
const CAMINO: String = "=NSU"
const SUELO: Dictionary = {",": Casilla.FLORES}
const OBSTACULOS: Dictionary = {
	"T": Casilla.BOSQUE, "M": Casilla.ROCA, "A": Casilla.COPA, "|": Casilla.TRONCO, "o": Casilla.ROCA, "b": Casilla.ARBUSTO,
	"r": Casilla.COSTILLAS, "c": Casilla.CRANEO, "e": Casilla.HUEVO,
	"P": Casilla.TIENDA_AI, "p": Casilla.TIENDA_AD, "Q": Casilla.TIENDA_BI, "q": Casilla.TIENDA_BD,
	"f": Casilla.FOGATA, "R": Casilla.TRONCO, "G": Casilla.TRONCO, "g": Casilla.COPA, "O": Casilla.ROCA, "B": Casilla.ARBUSTO, "L": Casilla.ROCA, "X": Casilla.ROCA,
}

## Puntos: nombre → [casilla, dirección]. Salidas: nombre → [casilla, destino, punto de destino].
const NIVELES: Array[Dictionary] = [
	{
		"nombre": "Nivel0Prado",
		"escena": RUTA_NIVEL_0,
		"script": "res://scripts/niveles/nivel_0_prado.gd",
		"mapa": [
			"TTTTTTANATTTTTT",
			"TARAR,|=|R,ARAT",
			"T|.|.e.=...|.|T",
			"T.c....=....ObT",
			"T..,...=.....rT",
			"T.~~...=......T",
			"T~~~...=...eggT",
			"T.~~..,=..o.ggT",
			"T.....,S....GgT",
			"TTTTTTTTTTTTTTT",
		],
		"puntos": {
			"Inicio": [Vector2i(7, 8), Vector2i.UP],
			"Norte": [Vector2i(7, 1), Vector2i.DOWN],
		},
		"salidas": {
			"SalidaNorte": [Vector2i(7, 0), RUTA_NIVEL_1, "Sur"],
		},
	},
	{
		"nombre": "Nivel1Guanaco",
		"escena": RUTA_NIVEL_1,
		"script": "res://scripts/niveles/nivel_1_guanaco.gd",
		# Steller tapa la salida en (7,1) y al perder se aparta al hueco (6,1), cerrado por el
		# cráneo y la roca para que el jugador no pueda ocuparlo antes.
		"mapa": [
			"TTTTTTTNTTTTTTT",
			"TA.R.c.=..Rr.AT",
			"T|...,o=.....|T",
			"T.Pp...=...Pp.T",
			"TTQq...=...QqTT",
			"T..,=======.,.T",
			"T.b....=....e.T",
			"Tr..f..=..o.bTT",
			"TT,..o.=...,.TT",
			"TTTTTTTUTTTTTTT",
		],
		"puntos": {
			"Inicio": [Vector2i(7, 8), Vector2i.UP],
			"Sur": [Vector2i(7, 8), Vector2i.UP],
			"Norte": [Vector2i(7, 1), Vector2i.DOWN],
			"JuntoJosefina": [Vector2i(10, 5), Vector2i.UP],
		},
		"salidas": {
			"SalidaNorte": [Vector2i(7, 0), RUTA_NIVEL_2, "Sur"],
			"SalidaSur": [Vector2i(7, 9), RUTA_NIVEL_0, "Norte"],
		},
	},
	{
		"nombre": "Nivel2Tesos",
		"escena": RUTA_NIVEL_2,
		"script": "res://scripts/niveles/nivel_2_tesos.gd",
		# Los 5 subordinados tapan el hueco entre los árboles, (5..9, 1); Rosendo está en (7,2).
		# Por el camino de la izquierda llega y se va la contraparte.
		"mapa": [
			"TAAAANNNNNAAAAT",
			"T||||=====||||T",
			"T....o.=...c.bT",
			"T.Pp...=......T",
			"T.Qq...=......T",
			"========.....rT",
			"T.b....=..~~~.T",
			"T...f..=..~~~.T",
			"To.....=..~~~.T",
			"TTTTTTTUTTTTTTT",
		],
		"puntos": {
			"Inicio": [Vector2i(7, 8), Vector2i.UP],
			"Sur": [Vector2i(7, 8), Vector2i.UP],
			"Norte": [Vector2i(7, 1), Vector2i.DOWN],
			"JuntoJosefina": [Vector2i(4, 5), Vector2i.UP],
		},
		# Cuarto valor: ancho en casillas (centrada).
		"salidas": {
			"SalidaNorte": [Vector2i(7, 0), RUTA_NIVEL_3, "Sur", 5],
			"SalidaSur": [Vector2i(7, 9), RUTA_NIVEL_1, "Norte"],
			"SalidaOeste": [Vector2i(0, 5), "", ""],
		},
	},
	{
		"nombre": "Nivel3Ladera",
		"escena": RUTA_NIVEL_3,
		"script": "res://scripts/niveles/nivel_3_ladera.gd",
		# Ladera en tres escalones. La contraparte cierra el primer paso, (7,6); Lucía y Alfi, el
		# segundo, (6..8, 3). El fuego tapa (5..9, 1) hasta vencer a Kelvin.
		"mapa": [
			"MMMMMMMNMMMMMMM",
			"MAAAA..=..AAAAM",
			"M||||..=..||||M",
			"MMMMMM.=.MMMMMM",
			"M.Pp...=....A.M",
			"M.Qq...=..r.|.M",
			"MMMMMMM=MMMMMMM",
			"M~~~~B.=.h.o..M",
			"M~~~~H.=...c.OM",
			"MMMMMMMUMMMMMMM",
		],
		"puntos": {
			"Inicio": [Vector2i(7, 8), Vector2i.UP],
			"Sur": [Vector2i(7, 8), Vector2i.UP],
			"Norte": [Vector2i(7, 1), Vector2i.DOWN],
			"JuntoJosefina": [Vector2i(4, 5), Vector2i.UP],
		},
		"salidas": {
			"SalidaNorte": [Vector2i(7, 0), RUTA_NIVEL_4, "Sur"],
			"SalidaSur": [Vector2i(7, 9), RUTA_NIVEL_2, "Norte"],
		},
	},
	{
		"nombre": "Nivel4Cueva",
		"escena": RUTA_NIVEL_4,
		"script": "res://scripts/niveles/nivel_4_cueva.gd",
		# Cueva en zigzag, de sur a norte. Albeiro tapa la salida hacia la cima en (7,1).
		"mapa": [
			"MMMMMMMNMMMMMMM",
			"MLL.o..=..O.LLM",
			"MLLL...=...LLLM",
			"MMMM.o.======.M",
			"MMMMMMMMMMM.=.M",
			"Mo===========oM",
			"M.=.MMMMMMMMMMM",
			"Mo======.c.LLLM",
			"MM...o.=.oLLLLM",
			"MMMMMMMUMMMMMMM",
		],
		"puntos": {
			"Inicio": [Vector2i(7, 8), Vector2i.UP],
			"Sur": [Vector2i(7, 8), Vector2i.UP],
			"Norte": [Vector2i(7, 1), Vector2i.DOWN],
		},
		"salidas": {
			"SalidaNorte": [Vector2i(7, 0), RUTA_NIVEL_5, "Sur"],
			"SalidaSur": [Vector2i(7, 9), RUTA_NIVEL_3, "Norte"],
		},
	},
	{
		"nombre": "Nivel5Cima",
		"escena": RUTA_NIVEL_5,
		"script": "res://scripts/niveles/nivel_5_cima.gd",
		# La boca del volcán arriba, las bestias sobre dos rocas y Sekita en medio. Sin salidas.
		"mapa": [
			"MMMLLLLLLLLLMMM",
			"MMMLLLLLLLLLMMM",
			"M...LLLLLLL...M",
			"M.XX..LLL..XX.M",
			"M.XX...=...XX.M",
			"M......=......M",
			"Mo.....=.....rM",
			"MM.....=....OMM",
			"MMM....=...MMMM",
			"MMMMMMMUMMMMMMM",
		],
		"puntos": {
			"Inicio": [Vector2i(7, 8), Vector2i.UP],
			"Sur": [Vector2i(7, 8), Vector2i.UP],
		},
		"salidas": {},
	},
	# La cima otra vez, para el postgame: lo que no diga aquí es igual que en el nivel que copia.
	{
		"nombre": "Nivel5Postgame",
		"copia": "Nivel5Cima",
		"escena": RUTA_NIVEL_5_POSTGAME,
		"script": "res://scripts/niveles/nivel_5_postgame.gd",
		"salidas": {
			"SalidaSur": [Vector2i(7, 9), RUTA_NIVEL_4, "Norte"],
		},
	},
]


func _initialize() -> void:
	await process_frame
	var tileset: TileSet = _crear_tileset()
	var codigo: int = 0
	for propios: Dictionary in NIVELES:
		var datos: Dictionary = propios
		for otro: Dictionary in NIVELES:
			if otro["nombre"] == propios.get("copia"):
				datos = otro.merged({"fondo": otro["escena"]}).merged(propios, true)
		var mapa: PackedStringArray = datos["mapa"]
		if not _comprobar_mapa(mapa, datos["nombre"]):
			codigo = 1
			continue
		var raiz: Node2D = _crear_nivel(datos, tileset)
		var escena: PackedScene = PackedScene.new()
		var error: Error = escena.pack(raiz)
		if error == OK:
			error = ResourceSaver.save(escena, datos["escena"])
		print("Escena %s: %s" % [datos["escena"], error_string(error)])
		raiz.free()
		if error != OK:
			codigo = 1
	quit(codigo)


func _comprobar_mapa(mapa: PackedStringArray, nombre: String) -> bool:
	var ok: bool = true
	for y: int in mapa.size():
		if mapa[y].length() != mapa[0].length():
			printerr("%s, fila %d: mide %d y no %d" % [nombre, y, mapa[y].length(), mapa[0].length()])
			ok = false
		for x: int in mapa[y].length():
			var c: String = mapa[y][x]
			if c == "A" and _letra(mapa, Vector2i(x, y + 1)) != "|":
				printerr("%s: árbol en (%d,%d) sin tronco debajo" % [nombre, x, y])
				ok = false
			if c == "P" and (_letra(mapa, Vector2i(x + 1, y)) != "p" or _letra(mapa, Vector2i(x, y + 1)) != "Q" \
					or _letra(mapa, Vector2i(x + 1, y + 1)) != "q"):
				printerr("%s: tienda incompleta en (%d,%d) (debe ser Pp / Qq)" % [nombre, x, y])
				ok = false
	return ok


func _letra(mapa: PackedStringArray, celda: Vector2i) -> String:
	if celda.y < 0 or celda.y >= mapa.size() or celda.x < 0 or celda.x >= mapa[celda.y].length():
		return ""
	return mapa[celda.y][celda.x]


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


func _crear_nivel(datos: Dictionary, tileset: TileSet) -> Node2D:
	var mapa: PackedStringArray = datos["mapa"]
	var raiz: Node2D = Node2D.new()
	raiz.name = datos["nombre"]
	raiz.set_script(load(datos["script"]))

	var dibujo: String = String(datos.get("fondo", datos["escena"])).get_file().get_basename()
	if "L" in "".join(mapa):
		_lava(raiz, dibujo)
	var fondo: Sprite2D = Sprite2D.new()
	fondo.texture = load(RUTA_FONDOS % dibujo)
	fondo.centered = false
	_hijo(raiz, fondo, "Fondo", raiz)
	var suelo: TileMapLayer = _capa(raiz, "Suelo", tileset)
	var obstaculos: TileMapLayer = _capa(raiz, "Obstaculos", tileset)
	var entidades: Node2D = _hijo(raiz, Node2D.new(), "Entidades", raiz)
	entidades.y_sort_enabled = true
	var puntos: Node2D = _hijo(raiz, Node2D.new(), "Puntos", raiz)
	var salidas: Node2D = _hijo(raiz, Node2D.new(), "Salidas", raiz)

	for y: int in mapa.size():
		for x: int in mapa[y].length():
			var c: String = mapa[y][x]
			var celda: Vector2i = Vector2i(x, y)
			suelo.set_cell(celda, 0, _coords_atlas(_casilla_suelo(mapa, celda)))
			if OBSTACULOS.has(c):
				obstaculos.set_cell(celda, 0, _coords_atlas(OBSTACULOS[c]))

	var jugador: Node2D = (load(ESCENA_JUGADOR) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_hijo(entidades, jugador, "Jugador", raiz)
	jugador.position = _centro(datos["puntos"]["Inicio"][0])

	for nombre: String in datos["puntos"]:
		var punto: Array = datos["puntos"][nombre]
		var marcador: Marker2D = _hijo(puntos, Marker2D.new(), nombre, raiz)
		marcador.position = _centro(punto[0])
		marcador.set_meta(&"direccion", punto[1])

	for nombre: String in datos["salidas"]:
		var datos_salida: Array = datos["salidas"][nombre]
		var salida: Area2D = Area2D.new()
		salida.set_script(load(SCRIPT_SALIDA))
		salida.collision_layer = CAPA_SALIDAS
		salida.collision_mask = 0
		salida.monitoring = false
		_hijo(salidas, salida, nombre, raiz)
		salida.position = _centro(datos_salida[0])
		salida.set(&"destino", datos_salida[1])
		salida.set(&"punto_destino", StringName(datos_salida[2]))
		var ancho: int = datos_salida[3] if datos_salida.size() > 3 else 1
		_forma(salida, Vector2(T * ancho - 2, T - 2), raiz)

	match datos["nombre"]:
		"Nivel0Prado":
			_entidades_nivel_0(entidades, raiz)
		"Nivel1Guanaco":
			_entidades_nivel_1(entidades, raiz)
		"Nivel2Tesos":
			_entidades_nivel_2(entidades, raiz)
		"Nivel3Ladera":
			_entidades_nivel_3(entidades, mapa, raiz)
		"Nivel4Cueva":
			_npc(entidades, "Albeiro", Vector2i(7, 1), "res://assets/sprites/personajes/albeiro.png", raiz)
			_brasas(raiz)
		"Nivel5Cima", "Nivel5Postgame":
			_entidades_nivel_5(entidades, raiz)
			_brasas(raiz)
	return raiz


## Nivel 0: el esqueleto con la bolsa, tendido junto al camino (ocupa 2 casillas).
func _entidades_nivel_0(entidades: Node2D, raiz: Node) -> void:
	var esqueleto: StaticBody2D = _interactuable(entidades, "Esqueleto", Vector2i(8, 5), raiz)
	esqueleto.position += Vector2(T / 2.0, 0)  # entre sus dos casillas
	_forma(esqueleto, Vector2(T * 2 - 2, T - 2), raiz)
	# 32x24: la base del dibujo queda en el borde inferior de la casilla.
	_sprite(esqueleto, "res://assets/sprites/mapas/objetos/esqueleto_bolsa.png", Vector2(0, -4), raiz)


## Nivel 1: Arthur y Josefina junto a sus tiendas, Steller en la salida norte y un cartel.
func _entidades_nivel_1(entidades: Node2D, raiz: Node) -> void:
	_npc(entidades, "Arthur", Vector2i(4, 4), "res://assets/sprites/personajes/arthur.png", raiz)
	_npc(entidades, "Josefina", Vector2i(10, 4), "res://assets/sprites/personajes/josefina.png", raiz)
	_npc(entidades, "Steller", Vector2i(7, 1), "res://assets/sprites/personajes/steller.png", raiz)
	var cartel: StaticBody2D = _interactuable(entidades, "Cartel", Vector2i(8, 1), raiz)
	_forma(cartel, Vector2(T - 2, T - 2), raiz)
	_sprite(cartel, "res://assets/sprites/mapas/objetos/cartel.png", Vector2(0, -0.5), raiz)


## Nivel 2: Josefina junto a su tienda, Albeiro junto a la charca, el Jefe Rosendo delante de
## sus 5 subordinados y la contraparte (escondida: su sprite depende del personaje elegido).
func _entidades_nivel_2(entidades: Node2D, raiz: Node) -> void:
	_npc(entidades, "Josefina", Vector2i(4, 4), "res://assets/sprites/personajes/josefina.png", raiz)
	_npc(entidades, "Albeiro", Vector2i(11, 4), "res://assets/sprites/personajes/albeiro.png", raiz)
	_npc(entidades, "Rosendo", Vector2i(7, 2), "res://assets/sprites/personajes/rosendo.png", raiz)
	for i: int in 5:
		_npc(entidades, "Subordinado%d" % (i + 1), Vector2i(5 + i, 1), "res://assets/sprites/personajes/subordinado.png", raiz)
	_npc(entidades, "Contraparte", Vector2i(-2, 5), "res://assets/sprites/personajes/mujer.png", raiz)


## Nivel 3: la contraparte y los amigos de Kelvin cierran los pasos; Kelvin y su Dracobeast
## están frente al fuego, que tapa el camino (nodo Fuego: las llamas y su muro).
func _entidades_nivel_3(entidades: Node2D, mapa: PackedStringArray, raiz: Node) -> void:
	_npc(entidades, "Josefina", Vector2i(4, 4), "res://assets/sprites/personajes/josefina.png", raiz)
	_npc(entidades, "Contraparte", Vector2i(7, 5), "res://assets/sprites/personajes/mujer.png", raiz)
	_npc(entidades, "Arthur", Vector2i(-2, 4), "res://assets/sprites/personajes/arthur.png", raiz)   # solo en el postgame
	_npc(entidades, "Lucia", Vector2i(6, 3), "res://assets/sprites/personajes/lucia.png", raiz)
	_npc(entidades, "Alfi", Vector2i(7, 3), "res://assets/sprites/personajes/alfi.png", raiz)
	_npc(entidades, "Kelvin", Vector2i(7, 2), "res://assets/sprites/personajes/kelvin.png", raiz)
	var dracobeast: StaticBody2D = _interactuable(entidades, "Dracobeast", Vector2i(8, 2), raiz)
	dracobeast.position += Vector2(T / 2.0, 0)  # entre sus dos casillas
	_forma(dracobeast, Vector2(T * 2 - 2, T - 2), raiz)
	_sprite(dracobeast, "res://assets/sprites/mapas/efectos/dracobeast.png", Vector2(2, -14), raiz)

	var fuego: Node2D = _hijo(entidades, Node2D.new(), "Fuego", raiz)
	fuego.y_sort_enabled = true
	var muro: StaticBody2D = _hijo(fuego, StaticBody2D.new(), "Muro", raiz)
	muro.collision_layer = 1
	muro.collision_mask = 0
	muro.position = _centro(Vector2i(7, 1))
	_forma(muro, Vector2(T * 5 - 2, T - 2), raiz)
	var llamas: Array[Vector2] = []
	for x: int in range(5, 10):
		llamas.append(Vector2(x * T + 4, 28))
		llamas.append(Vector2(x * T + 12, 31))
	for y: int in mapa.size():
		for x: int in mapa[y].length():
			if mapa[y][x] == "A":
				llamas.append_array([Vector2(x * T + 4, y * T + 13), Vector2(x * T + 11, y * T + 8), Vector2(x * T + 9, y * T + 20)])
	for objeto: Array in [["hoguera", Vector2(96, 32)], ["tronco_ardiendo", Vector2(146, 32)]]:
		var arde: Sprite2D = Sprite2D.new()
		arde.set_script(load(SCRIPT_LLAMA))
		arde.texture = load("res://assets/sprites/mapas/objetos/%s.png" % objeto[0])
		arde.offset = Vector2(0, -arde.texture.get_height() / 2.0)
		_hijo(fuego, arde, String(objeto[0]).to_pascal_case(), raiz)
		arde.position = objeto[1]
	for i: int in llamas.size():
		var llama: Sprite2D = Sprite2D.new()
		llama.set_script(load(SCRIPT_LLAMA))
		llama.texture = load("res://assets/sprites/mapas/efectos/llama.png")
		llama.hframes = 4
		llama.frame = i % 4
		llama.offset = Vector2(0, -8)
		_hijo(fuego, llama, "Llama%d" % (i + 1), raiz)
		llama.position = llamas[i]


## Nivel 5: SaberBeast y Mamuthus sobre sus rocas y Sekita mirándolos.
func _entidades_nivel_5(entidades: Node2D, raiz: Node) -> void:
	_npc(entidades, "Sekita", Vector2i(7, 4), "res://assets/sprites/personajes/sekita.png", raiz)
	for datos: Array in [["Saberbeast", Vector2(48, 64), true], ["Mamuthus", Vector2(192, 64), false]]:
		var bestia: Sprite2D = Sprite2D.new()
		bestia.texture = load("res://assets/sprites/mapas/efectos/%s.png" % String(datos[0]).to_lower())
		bestia.offset = Vector2(0, -bestia.texture.get_height() / 2.0)
		bestia.flip_h = datos[2]   # las dos miran hacia el camino
		_hijo(entidades, bestia, datos[0], raiz)
		bestia.position = datos[1]


## Lava animada: se ve por los huecos transparentes del fondo.
func _lava(raiz: Node, escena: String) -> void:
	var lava: Sprite2D = Sprite2D.new()
	lava.set_script(load(SCRIPT_LLAMA))
	lava.set(&"segundos_cuadro", 0.2)
	lava.texture = load("res://assets/sprites/mapas/efectos/lava_%s.png" % escena)
	lava.hframes = 8
	lava.centered = false
	_hijo(raiz, lava, "Lava", raiz)


## Chispas que suben despacio por toda la pantalla.
func _brasas(raiz: Node) -> void:
	var brasas: CPUParticles2D = CPUParticles2D.new()
	brasas.amount = 22
	brasas.lifetime = 5.0
	brasas.preprocess = 5.0
	brasas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	brasas.emission_rect_extents = Vector2(120, 70)
	brasas.direction = Vector2.UP
	brasas.spread = 25.0
	brasas.gravity = Vector2.ZERO
	brasas.initial_velocity_min = 6.0
	brasas.initial_velocity_max = 14.0
	brasas.color = Color("#FFA03C")
	_hijo(raiz, brasas, "Brasas", raiz)
	brasas.position = Vector2(120, 100)


func _npc(entidades: Node2D, nombre: String, celda: Vector2i, textura: String, raiz: Node) -> void:
	var npc: Node2D = (load(ESCENA_NPC) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_hijo(entidades, npc, nombre, raiz)
	npc.position = _centro(celda)
	npc.set(&"textura", load(textura))
	npc.set(&"direccion", Vector2i.DOWN)
	var quien: String = nombre.rstrip("12345")
	npc.set(&"nombre", NOMBRES.get(quien, quien))
	# También en el Sprite, para que el NPC se vea en el editor.
	(npc.get_node("Sprite") as Sprite2D).texture = load(textura)


func _interactuable(entidades: Node2D, nombre: String, celda: Vector2i, raiz: Node) -> StaticBody2D:
	var cuerpo: StaticBody2D = StaticBody2D.new()
	cuerpo.set_script(load(SCRIPT_INTERACTUABLE))
	cuerpo.collision_layer = CAPA_INTERACTUABLES
	cuerpo.collision_mask = 0
	_hijo(entidades, cuerpo, nombre, raiz)
	cuerpo.position = _centro(celda)
	return cuerpo


func _sprite(padre: Node, textura: String, desplazamiento: Vector2, raiz: Node) -> void:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = load(textura)
	sprite.offset = desplazamiento
	_hijo(padre, sprite, "Sprite", raiz)


## Casilla de suelo: camino y agua eligen la variante según sus vecinos; el pasto alterna 2 dibujos.
func _casilla_suelo(mapa: PackedStringArray, celda: Vector2i) -> int:
	var c: String = mapa[celda.y][celda.x]
	if c in CAMINO:
		return CAMINO_BASE + _mascara(mapa, celda, CAMINO, true)
	if c == "~":
		return AGUA_BASE + _mascara(mapa, celda, "~", false)
	if SUELO.has(c):
		return SUELO[c]
	return Casilla.PASTO if (celda.x * 7 + celda.y * 13) % 5 != 0 else Casilla.PASTO_2


## Bits de los vecinos del mismo tipo. Fuera del mapa cuenta como `fuera` (el camino sigue).
func _mascara(mapa: PackedStringArray, celda: Vector2i, tipos: String, fuera: bool) -> int:
	var mascara: int = 0
	for i: int in VECINOS.size():
		var letra: String = _letra(mapa, celda + VECINOS[i])
		var igual: bool = fuera if letra == "" else letra in tipos
		if igual:
			mascara |= 1 << i
	return mascara


func _capa(raiz: Node, nombre: String, tileset: TileSet) -> TileMapLayer:
	var capa: TileMapLayer = TileMapLayer.new()
	capa.tile_set = tileset
	capa.visible = false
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
