extends PruebaBase
## Hito 1: el catálogo tiene las 15 especies con sus 4 movimientos y los 40 movimientos
## coinciden con el GDD (8.2, 8.3 y 10.6) y los cambios de balance del diseño (GDD 15.1).

# id: [tipo, categoria, potencia, pa_max, precision, efectos esperados]
const MOVIMIENTOS_GDD: Dictionary = {
	"aranazo": ["Normal", "Dano", 30, 15, 100, []],
	"meneo": ["Normal", "Estado", 0, 10, 100, ["etapa"]],
	"bola_de_fuego": ["Fuego", "Dano", 35, 15, 100, ["quemar"]],
	"explosion_de_almas": ["Fuego", "Dano", 90, 5, 80, []],
	"coletazo": ["Normal", "Dano", 30, 15, 100, []],
	"coletazo_marino": ["Normal", "Dano", 45, 7, 85, []],
	"salto_agil": ["Normal", "Estado", 0, 10, 100, ["etapa"]],
	"mordisco_pirico": ["Fuego", "Dano", 30, 12, 100, ["retroceso"]],
	"corte_volcanico": ["Fuego", "Dano", 15, 10, 100, ["multigolpe"]],
	"garrazo": ["Normal", "Dano", 30, 10, 80, []],
	"embestida_de_calor": ["Fuego", "Dano", 75, 5, 100, ["etapa"]],
	"grito_dragon": ["Normal", "Estado", 0, 10, 100, ["etapa", "etapa", "no_consecutivo"]],
	"lanzallamas": ["Fuego", "Dano", 40, 10, 100, ["quemar"]],
	"fragua_viva": ["Fuego", "Dano", 90, 3, 75, ["recarga"]],
	"mordisco": ["Normal", "Dano", 35, 10, 100, []],
	"chapoteo": ["Normal", "Estado", 0, 10, 100, ["etapa"]],
	"geiser": ["Agua", "Dano", 45, 7, 100, ["quemar"]],
	"tintazo": ["Agua", "Dano", 75, 10, 100, ["etapa"]],
	"agua_control": ["Agua", "Dano", 40, 15, 100, []],
	"pulsochorro": ["Agua", "Dano", 70, 7, 75, []],
	"tsunami": ["Agua", "Dano", 30, 10, 100, ["infalible"]],
	"guillotina": ["Agua", "Dano", 80, 5, 70, ["retroceso"]],
	"atadura": ["Normal", "Dano", 25, 10, 100, ["etapa"]],
	"octocontrol": ["Normal", "Estado", 0, 10, 100, ["etapa", "etapa", "no_consecutivo"]],
	"embestida": ["Normal", "Dano", 25, 15, 100, ["potencia_por_vida"]],
	"fotosintesis": ["Planta", "Curacion", 0, 10, 85, ["curar"]],
	"golpe_otonal": ["Planta", "Dano", 40, 15, 100, []],
	"hojas_vibrantes": ["Planta", "Dano", 40, 15, 100, []],
	"llamado_aurora": ["Planta", "Dano", 55, 10, 100, ["etapa"]],
	"cuello_hoja": ["Planta", "Dano", 80, 10, 80, ["retroceso_al_fallar"]],
	"placas_vitales": ["Planta", "Dano", 50, 10, 100, ["robo_vida"]],
	"sables_de_historia": ["Tierra", "Dano", 30, 20, 100, ["robo_vida"]],
	"mordida_certera": ["Tierra", "Dano", 90, 5, 75, ["robo_vida", "etapa"]],
	"trompada": ["Normal", "Dano", 30, 10, 100, []],
	"plancha_terrestre": ["Tierra", "Dano", 45, 10, 100, ["etapa"]],
	"carga_pesada": ["Tierra", "Dano", 100, 3, 75, ["etapa"]],
	"abrazo_de_oso": ["Normal", "Dano", 35, 10, 75, ["prioridad", "abrazo", "no_consecutivo"]],
	"rugido_del_oso": ["Tierra", "Dano", 45, 15, 100, ["etapa"]],
	"rompehuesos": ["Tierra", "Dano", 100, 7, 100, ["retroceso", "robo_vida"]],
	"forcejeo": ["Normal", "Dano", 20, 0, 100, ["autodano"]],
}

# id: [tipo, total, altas, normales, bajas, movimientos, inicial]
const ESPECIES_GDD: Dictionary = {
	"t_rey": ["Fuego", 300, ["atqe", "vel", "atq"], ["ps", "def"], ["defe"],
		["aranazo", "meneo", "bola_de_fuego", "explosion_de_almas"], true],
	"veloraz": ["Fuego", 280, ["atqe", "vel"], ["ps", "atq"], ["defe", "def"],
		["coletazo", "salto_agil", "mordisco_pirico", "corte_volcanico"], false],
	"carnivex": ["Fuego", 320, ["atqe", "atq"], ["ps", "vel"], ["defe", "def"],
		["garrazo", "meneo", "mordisco_pirico", "embestida_de_calor"], false],
	"dracobeast": ["Fuego", 360, ["atqe", "ps", "atq"], ["def", "vel"], ["defe"],
		["garrazo", "grito_dragon", "lanzallamas", "fragua_viva"], false],
	"mozza": ["Agua", 300, ["atq", "def", "vel"], ["ps", "defe"], ["atqe"],
		["mordisco", "chapoteo", "geiser", "agua_control"], true],
	"ictiorey": ["Agua", 320, ["atq", "def", "defe"], ["ps", "vel"], ["atqe"],
		["coletazo_marino", "chapoteo", "pulsochorro", "tsunami"], false],
	"dunkletipus": ["Agua", 300, ["atq", "def", "vel"], ["ps", "defe"], ["atqe"],
		["mordisco", "meneo", "pulsochorro", "guillotina"], false],
	"spirokraken": ["Agua", 360, ["atq", "def", "vel"], ["ps", "defe"], ["atqe"],
		["atadura", "octocontrol", "tintazo", "geiser"], false],
	"trice": ["Planta", 300, ["ps", "def", "vel"], ["atq", "defe"], ["atqe"],
		["embestida", "meneo", "fotosintesis", "golpe_otonal"], true],
	"parasiphon": ["Planta", 320, ["atq", "def", "vel"], ["ps"], ["atqe", "defe"],
		["coletazo", "salto_agil", "hojas_vibrantes", "llamado_aurora"], false],
	"brontopress": ["Planta", 330, ["atq", "def", "ps"], ["atqe", "defe"], ["vel"],
		["meneo", "coletazo", "cuello_hoja", "hojas_vibrantes"], false],
	"estegostrius": ["Planta", 360, ["atq", "def", "defe"], ["ps", "vel"], ["atqe"],
		["coletazo", "meneo", "placas_vitales", "golpe_otonal"], false],
	"saberbeast": ["Tierra", 360, ["atq", "atqe", "vel"], ["ps", "defe"], ["def"],
		["garrazo", "salto_agil", "sables_de_historia", "mordida_certera"], false],
	"mamuthus": ["Tierra", 360, ["atq", "def", "ps"], ["atqe", "defe"], ["vel"],
		["trompada", "meneo", "plancha_terrestre", "carga_pesada"], false],
	"arctodus": ["Tierra", 360, ["atq", "atqe", "ps"], ["vel", "defe"], ["def"],
		["abrazo_de_oso", "garrazo", "rugido_del_oso", "rompehuesos"], false],
}


func ejecutar() -> void:
	var catalogo: Node = autoload("Catalogo")
	if not comprobar(catalogo != null, "El autoload Catalogo no está cargado"):
		return

	# --- Movimientos ---
	var ids_mov: Array[StringName] = catalogo.ids_movimientos()
	comprobar(ids_mov.size() == 40, "Se esperaban 40 movimientos, hay %d" % ids_mov.size())
	for id: String in MOVIMIENTOS_GDD:
		var mov: Movimiento = catalogo.obtener_movimiento(StringName(id))
		if not comprobar(mov != null, "Falta el movimiento '%s'" % id):
			continue
		var e: Array = MOVIMIENTOS_GDD[id]
		comprobar(mov.tipo == e[0], "%s: tipo %s != %s" % [id, mov.tipo, e[0]])
		comprobar(mov.categoria == e[1], "%s: categoría %s != %s" % [id, mov.categoria, e[1]])
		comprobar(mov.potencia == e[2], "%s: potencia %d != %d" % [id, mov.potencia, e[2]])
		comprobar(mov.pa_max == e[3], "%s: PA %d != %d" % [id, mov.pa_max, e[3]])
		comprobar(mov.precision == e[4], "%s: precisión %d != %d" % [id, mov.precision, e[4]])
		var nombres_efectos: Array = mov.efectos.map(func(ef: Dictionary) -> String: return ef.get("efecto", ""))
		comprobar(nombres_efectos == e[5], "%s: efectos %s != %s" % [id, nombres_efectos, e[5]])
		comprobar(not mov.nombre.is_empty(), "%s: sin nombre" % id)

	# --- Especies ---
	var ids_esp: Array[StringName] = catalogo.ids_especies()
	comprobar(ids_esp.size() == 15, "Se esperaban 15 especies, hay %d" % ids_esp.size())
	var sql: String = FileAccess.get_file_as_string("res://despliegue/base_de_datos.sql")
	for id: StringName in ids_esp:
		var especie: DinoEspecie = catalogo.obtener_especie(id)
		comprobar("(%d, '%s', '%s')" % [especie.numero, especie.nombre, especie.tipo] in sql, "%s: su número (%d) no es el de la base de datos" % [id, especie.numero])
	for id: String in ESPECIES_GDD:
		var esp: DinoEspecie = catalogo.obtener_especie(StringName(id))
		if not comprobar(esp != null, "Falta la especie '%s'" % id):
			continue
		var e: Array = ESPECIES_GDD[id]
		comprobar(esp.tipo == e[0], "%s: tipo %s != %s" % [id, esp.tipo, e[0]])
		comprobar(esp.total_stats == e[1], "%s: total %d != %d" % [id, esp.total_stats, e[1]])
		comprobar(_ordenado(esp.stats_de_categoria("alta")) == _ordenado(e[2]), "%s: altas no coinciden" % id)
		comprobar(_ordenado(esp.stats_de_categoria("normal")) == _ordenado(e[3]), "%s: normales no coinciden" % id)
		comprobar(_ordenado(esp.stats_de_categoria("baja")) == _ordenado(e[4]), "%s: bajas no coinciden" % id)
		comprobar(esp.perfil.size() == 6, "%s: el perfil debe tener 6 stats" % id)
		comprobar(esp.es_inicial == e[6], "%s: es_inicial incorrecto" % id)
		comprobar(esp.movimientos.size() == DinoEspecie.MOVIMIENTOS_POR_ESPECIE, "%s: no tiene 4 movimientos" % id)
		var ids_movs: Array = esp.movimientos.map(func(m: Movimiento) -> String: return String(m.id) if m else "<null>")
		comprobar(ids_movs == e[5], "%s: movimientos %s != %s" % [id, ids_movs, e[5]])

	# Cantidad de especies por tipo según el GDD.
	comprobar(catalogo.especies_de_tipo("Fuego").size() == 4, "Fuego debe tener 4 especies")
	comprobar(catalogo.especies_de_tipo("Agua").size() == 4, "Agua debe tener 4 especies")
	comprobar(catalogo.especies_de_tipo("Planta").size() == 4, "Planta debe tener 4 especies")
	comprobar(catalogo.especies_de_tipo("Tierra").size() == 3, "Tierra debe tener 3 especies")
	comprobar(catalogo.movimiento_forcejeo() != null, "Forcejeo debe existir")

	_imprimir(catalogo)


func _imprimir(catalogo: Node) -> void:
	print("")
	for id: StringName in catalogo.ids_especies():
		var esp: DinoEspecie = catalogo.obtener_especie(id)
		print("%-13s %-6s total %d%s" % [esp.nombre, esp.tipo, esp.total_stats, "  [inicial]" if esp.es_inicial else ""])
		for mov: Movimiento in esp.movimientos:
			print("    - %s (%s, %s, Pot %d, PA %d, %d%%)" % [mov.nombre, mov.tipo, mov.categoria, mov.potencia, mov.pa_max, mov.precision])
	print("")


func _ordenado(lista: Array) -> Array:
	var copia: Array = lista.duplicate()
	copia.sort()
	return copia
