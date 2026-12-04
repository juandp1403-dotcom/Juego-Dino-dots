extends SceneTree
## Herramienta de UN SOLO USO: crea los .tres iniciales de res://data/ a partir de
## las tablas del GDD (secciones 8.2, 8.3, 8.4 y 10.6).
##
## A partir de su creación, la fuente de verdad son los .tres (se editan en el
## inspector de Godot). Si se vuelve a ejecutar, SOBRESCRIBE los .tres.
## Uso: godot --headless --path . -s res://tests/herramientas/generar_datos.gd

const MOVIMIENTOS: Array = [
	# [id, nombre, tipo, categoria, potencia, pa_max, precision, efectos]
	["aranazo", "Arañazo", "Normal", "Dano", 20, 15, 100, []],
	["meneo", "Meneo", "Normal", "Estado", 0, 10, 100,
		[{"efecto": "etapa", "objetivo": "rival", "stat": "def", "cambio": -1, "prob": 100}]],
	["bola_de_fuego", "Bola de fuego", "Fuego", "Dano", 35, 15, 100, [{"efecto": "quemar", "prob": 15}]],
	["explosion_de_almas", "Explosión de almas", "Fuego", "Dano", 90, 5, 80, []],
	["coletazo", "Coletazo", "Normal", "Dano", 15, 15, 100, []],
	["coletazo_marino", "Coletazo marino", "Normal", "Dano", 60, 7, 85, []],
	["salto_agil", "Salto ágil", "Normal", "Estado", 0, 10, 100,
		[{"efecto": "etapa", "objetivo": "usuario", "stat": "vel", "cambio": 1, "prob": 100}]],
	["mordisco_pirico", "Mordisco pírico", "Fuego", "Dano", 30, 12, 100, [{"efecto": "retroceso", "prob": 10}]],
	["corte_volcanico", "Corte volcánico", "Fuego", "Dano", 15, 10, 100, [{"efecto": "multigolpe", "min": 3, "max": 6}]],
	["garrazo", "Garrazo", "Normal", "Dano", 30, 10, 80, []],
	["embestida_de_calor", "Embestida de calor", "Fuego", "Dano", 75, 7, 100,
		[{"efecto": "etapa", "objetivo": "usuario", "stat": "atqe", "cambio": 1, "prob": 100}]],
	["grito_dragon", "Grito dragón", "Normal", "Estado", 0, 10, 100, [
		{"efecto": "etapa", "objetivo": "usuario", "stat": "atq", "cambio": 1, "prob": 100},
		{"efecto": "etapa", "objetivo": "usuario", "stat": "atqe", "cambio": 1, "prob": 100},
		{"efecto": "no_consecutivo"}]],
	["lanzallamas", "Lanzallamas", "Fuego", "Dano", 40, 10, 100, [{"efecto": "quemar", "prob": 20}]],
	["fragua_viva", "Fragua viva", "Fuego", "Dano", 90, 3, 75, [{"efecto": "recarga"}]],
	["mordisco", "Mordisco", "Normal", "Dano", 30, 10, 100, []],
	["chapoteo", "Chapoteo", "Normal", "Estado", 0, 10, 100,
		[{"efecto": "etapa", "objetivo": "rival", "stat": "atq", "cambio": -1, "prob": 100}]],
	["geiser", "Géiser", "Agua", "Dano", 45, 7, 100, [{"efecto": "quemar", "prob": 15}]],
	["agua_control", "Agua control", "Agua", "Dano", 35, 15, 100, []],
	["pulsochorro", "Pulsochorro", "Agua", "Dano", 70, 7, 75, []],
	["tsunami", "Tsunami", "Agua", "Dano", 30, 10, 100, []],
	["guillotina", "Guillotina", "Agua", "Dano", 80, 5, 70, [{"efecto": "retroceso", "prob": 100}]],
	["atadura", "Atadura", "Normal", "Dano", 15, 10, 100,
		[{"efecto": "etapa", "objetivo": "rival", "stat": "vel", "cambio": -1, "prob": 60}]],
	["octocontrol", "Octocontrol", "Normal", "Estado", 0, 10, 100, [
		{"efecto": "etapa", "objetivo": "usuario", "stat": "vel", "cambio": 1, "prob": 100},
		{"efecto": "etapa", "objetivo": "usuario", "stat": "def", "cambio": 1, "prob": 100},
		{"efecto": "no_consecutivo"}]],
	["embestida", "Embestida", "Normal", "Dano", 35, 15, 100, []],
	["fotosintesis", "Fotosíntesis", "Planta", "Curacion", 0, 10, 85, [{"efecto": "curar", "porcentaje": 50}]],
	["golpe_otonal", "Golpe otoñal", "Planta", "Dano", 40, 15, 100, []],
	["hojas_vibrantes", "Hojas vibrantes", "Planta", "Dano", 40, 15, 100, []],
	["llamado_aurora", "Llamado aurora", "Planta", "Dano", 55, 10, 100,
		[{"efecto": "etapa", "objetivo": "usuario", "stat": "atq", "cambio": 1, "prob": 20}]],
	["cuello_hoja", "Cuello hoja", "Planta", "Dano", 60, 10, 80, [{"efecto": "retroceso_al_fallar", "potencia": 30}]],
	["placas_vitales", "Placas vitales", "Planta", "Dano", 50, 10, 100, [{"efecto": "robo_vida", "porcentaje": 40}]],
	["sables_de_historia", "Sables de historia", "Tierra", "Dano", 30, 20, 100, [{"efecto": "robo_vida", "porcentaje": 20}]],
	["mordida_certera", "Mordida certera", "Tierra", "Dano", 90, 5, 75, [
		{"efecto": "robo_vida", "porcentaje": 30},
		{"efecto": "etapa", "objetivo": "usuario", "stat": "atq", "cambio": 1, "prob": 100}]],
	["trompada", "Trompada", "Normal", "Dano", 35, 10, 100, []],
	["plancha_terrestre", "Plancha terrestre", "Tierra", "Dano", 45, 10, 100,
		[{"efecto": "etapa", "objetivo": "rival", "stat": "vel", "cambio": -1, "prob": 100}]],
	["carga_pesada", "Carga pesada", "Tierra", "Dano", 100, 3, 75,
		[{"efecto": "etapa", "objetivo": "usuario", "stat": "def", "cambio": 1, "prob": 100}]],
	["forcejeo", "Forcejeo", "Normal", "Dano", 20, 0, 100, [{"efecto": "autodano", "fraccion": 0.25}]],
]

const A: String = "alta"
const N: String = "normal"
const B: String = "baja"

const ESPECIES: Array = [
	# [id, nombre, tipo, total, {perfil}, [movimientos], es_inicial, color]
	["t_rey", "T-Rey", "Fuego", 300, {"atqe": A, "vel": A, "atq": A, "ps": N, "def": N, "defe": B},
		["aranazo", "meneo", "bola_de_fuego", "explosion_de_almas"], true, "#C8402A"],
	["veloraz", "Veloraz", "Fuego", 280, {"atqe": A, "vel": A, "ps": N, "atq": N, "defe": B, "def": B},
		["coletazo", "salto_agil", "mordisco_pirico", "corte_volcanico"], false, "#2F6FD6"],
	["carnivex", "Carnivex", "Fuego", 320, {"atqe": A, "atq": A, "ps": N, "vel": N, "defe": B, "def": B},
		["garrazo", "meneo", "mordisco_pirico", "embestida_de_calor"], false, "#2B4C9B"],
	["dracobeast", "Dracobeast", "Fuego", 360, {"atqe": A, "ps": A, "atq": A, "def": N, "vel": N, "defe": B},
		["garrazo", "grito_dragon", "lanzallamas", "fragua_viva"], false, "#231C1C"],
	["mozza", "Mozza", "Agua", 300, {"atq": A, "def": A, "vel": A, "ps": N, "defe": N, "atqe": B},
		["mordisco", "chapoteo", "geiser", "agua_control"], true, "#6EC6F0"],
	["ictiorey", "Ictiorey", "Agua", 320, {"atq": A, "def": A, "defe": A, "ps": N, "vel": N, "atqe": B},
		["coletazo_marino", "chapoteo", "pulsochorro", "tsunami"], false, "#2E8B7A"],
	["dunkletipus", "Dunkletipus", "Agua", 300, {"atq": A, "def": A, "vel": A, "ps": N, "defe": N, "atqe": B},
		["mordisco", "meneo", "pulsochorro", "guillotina"], false, "#7D8590"],
	["spirokraken", "Spirokraken", "Agua", 360, {"atq": A, "def": A, "vel": A, "ps": N, "defe": N, "atqe": B},
		["atadura", "octocontrol", "agua_control", "geiser"], false, "#7B3FA0"],
	["trice", "Trice", "Planta", 300, {"ps": A, "def": A, "vel": A, "atq": N, "defe": N, "atqe": B},
		["embestida", "meneo", "fotosintesis", "golpe_otonal"], true, "#5E9A3A"],
	["parasiphon", "Parasiphon", "Planta", 320, {"atq": A, "def": A, "vel": A, "ps": N, "atqe": B, "defe": B},
		["coletazo", "salto_agil", "hojas_vibrantes", "llamado_aurora"], false, "#3FA07A"],
	["brontopress", "Brontopress", "Planta", 330, {"atq": A, "def": A, "ps": A, "atqe": N, "defe": N, "vel": B},
		["meneo", "coletazo", "cuello_hoja", "hojas_vibrantes"], false, "#2F4F2A"],
	["estegostrius", "Estegostrius", "Planta", 360, {"atq": A, "def": A, "defe": A, "ps": N, "vel": N, "atqe": B},
		["coletazo", "meneo", "placas_vitales", "golpe_otonal"], false, "#2ECC71"],
	["saberbeast", "Saberbeast", "Tierra", 360, {"atq": A, "atqe": A, "vel": A, "ps": N, "defe": N, "def": B},
		["garrazo", "salto_agil", "sables_de_historia", "mordida_certera"], false, "#C8963E"],
	["mamuthus", "Mamuthus", "Tierra", 360, {"atq": A, "def": A, "ps": A, "atqe": N, "defe": N, "vel": B},
		["trompada", "meneo", "plancha_terrestre", "carga_pesada"], false, "#8B4A2B"],
]


func _initialize() -> void:
	var errores: int = 0
	for datos: Array in MOVIMIENTOS:
		var mov: Movimiento = Movimiento.new()
		mov.id = StringName(datos[0])
		mov.nombre = datos[1]
		mov.tipo = datos[2]
		mov.categoria = datos[3]
		mov.potencia = datos[4]
		mov.pa_max = datos[5]
		mov.precision = datos[6]
		var efectos: Array[Dictionary] = []
		for efecto: Dictionary in datos[7]:
			efectos.append(efecto.duplicate())
		mov.efectos = efectos
		errores += _guardar(mov, "res://data/movimientos/%s.tres" % datos[0])

	for datos: Array in ESPECIES:
		var esp: DinoEspecie = DinoEspecie.new()
		esp.id = StringName(datos[0])
		esp.nombre = datos[1]
		esp.tipo = datos[2]
		esp.total_stats = datos[3]
		var perfil: Dictionary[String, String] = {}
		for stat: String in DinoEspecie.STATS:
			perfil[stat] = (datos[4] as Dictionary)[stat]
		esp.perfil = perfil
		var movs: Array[Movimiento] = []
		for id_mov: String in datos[5]:
			movs.append(load("res://data/movimientos/%s.tres" % id_mov) as Movimiento)
		esp.movimientos = movs
		esp.es_inicial = datos[6]
		esp.color_principal = Color(datos[7])
		errores += _guardar(esp, "res://data/especies/%s.tres" % datos[0])

	print("Generados %d movimientos y %d especies (errores: %d)" % [MOVIMIENTOS.size(), ESPECIES.size(), errores])
	quit(1 if errores > 0 else 0)


func _guardar(recurso: Resource, ruta: String) -> int:
	var err: Error = ResourceSaver.save(recurso, ruta)
	if err != OK:
		push_error("No se pudo guardar %s (%s)" % [ruta, error_string(err)])
		return 1
	return 0
