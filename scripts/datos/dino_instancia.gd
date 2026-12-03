class_name DinoInstancia
extends RefCounted
## Un dino concreto (el del jugador o uno de un rival): especie, stats generadas,
## PS y PA actuales. Los datos temporales del combate (etapas, quemadura…) NO van
## aquí, sino en el luchador del motor de combate.

var especie: DinoEspecie
var stats: Dictionary[String, int] = {}
var ps_actual: int = 0
var pa_actuales: Array[int] = []


static func crear(p_especie: DinoEspecie, p_stats: Dictionary[String, int]) -> DinoInstancia:
	var dino: DinoInstancia = DinoInstancia.new()
	dino.especie = p_especie
	dino.stats = p_stats.duplicate()
	dino.curar_todo()
	return dino


func nombre() -> String:
	return especie.nombre


func nombre_mayusculas() -> String:
	return especie.nombre.to_upper()


func tipo() -> String:
	return especie.tipo


func ps_max() -> int:
	return GeneradorStats.ps_maximos(stats)


func movimientos() -> Array[Movimiento]:
	return especie.movimientos


func esta_debilitado() -> bool:
	return ps_actual <= 0


## Restaura PS y PA al máximo.
func curar_todo() -> void:
	ps_actual = ps_max()
	pa_actuales.clear()
	for mov: Movimiento in especie.movimientos:
		pa_actuales.append(mov.pa_max)


## Cura PS sin pasar del máximo. Devuelve los PS realmente curados.
func curar_ps(cantidad: int) -> int:
	var antes: int = ps_actual
	ps_actual = mini(ps_max(), ps_actual + cantidad)
	return ps_actual - antes


func faltan_pa(indice: int = -1) -> bool:
	if indice >= 0:
		return pa_actuales[indice] < especie.movimientos[indice].pa_max
	for i: int in pa_actuales.size():
		if faltan_pa(i):
			return true
	return false


func restaurar_pa(indice: int) -> void:
	pa_actuales[indice] = especie.movimientos[indice].pa_max


func a_diccionario() -> Dictionary:
	return {
		"especie": String(especie.id),
		"stats": stats.duplicate(),
		"ps_actual": ps_actual,
		"pa_actuales": pa_actuales.duplicate(),
	}


## Reconstruye un dino desde un Dictionary (por ejemplo leído de JSON, donde los
## números llegan como float). Devuelve null si los datos no son válidos.
static func desde_diccionario(datos: Dictionary, p_especie: DinoEspecie) -> DinoInstancia:
	if p_especie == null:
		return null
	var dino: DinoInstancia = DinoInstancia.new()
	dino.especie = p_especie
	var stats_leidas: Dictionary = datos.get("stats", {})
	for stat: String in DinoEspecie.STATS:
		if not stats_leidas.has(stat):
			return null
		dino.stats[stat] = int(stats_leidas[stat])
	dino.ps_actual = clampi(int(datos.get("ps_actual", dino.ps_max())), 0, dino.ps_max())
	var pa_leidos: Array = datos.get("pa_actuales", [])
	for i: int in p_especie.movimientos.size():
		var pa_max: int = p_especie.movimientos[i].pa_max
		dino.pa_actuales.append(clampi(int(pa_leidos[i]), 0, pa_max) if i < pa_leidos.size() else pa_max)
	return dino
