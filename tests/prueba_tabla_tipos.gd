extends PruebaBase
## Hito 4: tabla de efectividad (GDD 9.1), estadística usada por cada tipo (9.2) y etapas (10.4).

const TABLA_GDD: Dictionary = {
	# atacante: [vs Fuego, vs Agua, vs Planta, vs Tierra]
	"Fuego": [1.0, 0.7, 1.5, 1.0],
	"Agua": [1.5, 1.0, 0.7, 1.0],
	"Planta": [0.7, 1.5, 1.0, 1.0],
	"Tierra": [1.0, 1.0, 1.0, 1.25],
	"Normal": [1.0, 1.0, 1.0, 0.8],
}
const DEFENSORES: Array[String] = ["Fuego", "Agua", "Planta", "Tierra"]


func ejecutar() -> void:
	# --- 9.1 Efectividad ---
	for atacante: String in TABLA_GDD:
		for i: int in DEFENSORES.size():
			var esperado: float = TABLA_GDD[atacante][i]
			var obtenido: float = TablaTipos.efectividad(atacante, DEFENSORES[i])
			comprobar(is_equal_approx(obtenido, esperado), "%s → %s: ×%s (esperado ×%s)" % [atacante, DEFENSORES[i], obtenido, esperado])

	# --- 9.2 Estadística usada por tipo (con NORMALIZAR_ATAQUES) ---
	var catalogo: Node = autoload("Catalogo")
	var stats: Dictionary[String, int] = {"ps": 60, "atq": 50, "def": 40, "atqe": 70, "defe": 30, "vel": 80}
	var luchador: Luchador = Luchador.new(DinoInstancia.crear(catalogo.obtener_especie(&"t_rey"), stats), 0, "PRUEBA")
	comprobar(Balance.NORMALIZAR_ATAQUES, "NORMALIZAR_ATAQUES activo por defecto")
	_igual(TablaTipos.ataque_efectivo("Normal", luchador), (50.0 + 80.0) / 4.0 * 0.02 * 90.0, "Normal usa (Atq + Vel) / 4 × 0.02 de los PS máximos")
	_igual(TablaTipos.defensa_efectiva("Normal", luchador), 40.0, "Normal se defiende con Def")
	_igual(TablaTipos.ataque_efectivo("Fuego", luchador), 70.0, "Fuego usa AtqE")
	_igual(TablaTipos.defensa_efectiva("Fuego", luchador), 30.0, "Fuego se defiende con DefE")
	_igual(TablaTipos.ataque_efectivo("Agua", luchador), (50.0 + 0.25 * 80.0) / 1.25, "Agua usa (Atq + 0.25·Vel) / 1.25")
	_igual(TablaTipos.defensa_efectiva("Agua", luchador), 40.0, "Agua se defiende con Def")
	_igual(TablaTipos.ataque_efectivo("Planta", luchador), (50.0 + 0.5 * 60.0) / 1.5, "Planta usa (Atq + 0.5·PS) / 1.5")
	_igual(TablaTipos.defensa_efectiva("Planta", luchador), 40.0, "Planta se defiende con Def")
	_igual(TablaTipos.ataque_efectivo("Tierra", luchador), 60.0, "Tierra usa (Atq + AtqE) / 2")
	_igual(TablaTipos.defensa_efectiva("Tierra", luchador), 35.0, "Tierra se defiende con (Def + DefE) / 2")

	# --- 10.4 Etapas ---
	var tabla_etapas: Dictionary = {-6: 0.25, -3: 0.4, -2: 0.5, -1: 2.0 / 3.0, 0: 1.0, 1: 1.5, 2: 2.0, 3: 2.5, 6: 4.0}
	for etapa: int in tabla_etapas:
		_igual(Luchador.multiplicador_etapa(etapa), tabla_etapas[etapa], "Multiplicador de la etapa %d" % etapa)
	luchador.etapas["atq"] = 1
	_igual(TablaTipos.ataque_efectivo("Normal", luchador), (75.0 + 80.0) / 4.0 * 0.02 * 90.0, "Atq +1 = ×1.5")
	luchador.etapas["def"] = -2
	_igual(TablaTipos.defensa_efectiva("Normal", luchador), 20.0, "Def −2 = ×0.5")
	_igual(luchador.stat_efectiva("ps"), 60.0, "PS no tiene etapas")


func _igual(obtenido: float, esperado: float, mensaje: String) -> void:
	comprobar(is_equal_approx(obtenido, esperado), "%s: %s (esperado %s)" % [mensaje, obtenido, esperado])
