class_name GeneradorStats
extends RefCounted
## Genera las estadísticas aleatorias de una especie (GDD 8.1).
## Se ejecuta una vez por especie al empezar una partida nueva, y el resultado se guarda.


## Devuelve {"ps":int, "atq":int, "def":int, "atqe":int, "defe":int, "vel":int}.
## Si no logra un resultado válido tras MAX_INTENTOS_GENERACION, devuelve un Dictionary vacío.
static func generar(especie: DinoEspecie, rng: RandomNumberGenerator) -> Dictionary[String, int]:
	for _intento: int in Balance.MAX_INTENTOS_GENERACION:
		var stats: Dictionary[String, int] = _sortear(especie, rng)
		if es_valido(especie, stats):
			return stats
	push_error("GeneradorStats: no se pudo generar %s" % especie.id)
	return {}


## Genera las stats de todas las especies del catálogo: {id_especie: {stat: valor}}.
static func generar_todas(especies: Array[DinoEspecie], rng: RandomNumberGenerator) -> Dictionary:
	var resultado: Dictionary = {}
	for especie: DinoEspecie in especies:
		resultado[String(especie.id)] = generar(especie, rng)
	return resultado


## Comprueba suma exacta, mínimo y orden Alta > Normal > Baja.
static func es_valido(especie: DinoEspecie, stats: Dictionary[String, int]) -> bool:
	if stats.size() != DinoEspecie.STATS.size():
		return false
	var suma: int = 0
	for stat: String in DinoEspecie.STATS:
		if not stats.has(stat) or stats[stat] < Balance.STAT_MINIMA:
			return false
		suma += stats[stat]
	if suma != especie.total_stats:
		return false
	return cumple_perfil(especie, stats)


## Toda "alta" es mayor que cualquier "normal", y toda "normal" mayor que cualquier "baja".
## Si un perfil no tiene "normal", las altas deben superar a las bajas.
static func cumple_perfil(especie: DinoEspecie, stats: Dictionary[String, int]) -> bool:
	var orden: Array[String] = [DinoEspecie.CATEGORIA_ALTA, DinoEspecie.CATEGORIA_NORMAL, DinoEspecie.CATEGORIA_BAJA]
	for i: int in orden.size():
		for j: int in range(i + 1, orden.size()):
			for superior: String in especie.stats_de_categoria(orden[i]):
				for inferior: String in especie.stats_de_categoria(orden[j]):
					if stats[superior] <= stats[inferior]:
						return false
	return true


static func _sortear(especie: DinoEspecie, rng: RandomNumberGenerator) -> Dictionary[String, int]:
	# Pasos 1 y 2: peso por categoría, multiplicado por un azar.
	var pesos: Dictionary[String, float] = {}
	var suma_pesos: float = 0.0
	for stat: String in DinoEspecie.STATS:
		var categoria: String = especie.perfil[stat]
		var peso: float = Balance.PESO_POR_CATEGORIA[categoria] * rng.randf_range(Balance.AZAR_PESO_MIN, Balance.AZAR_PESO_MAX)
		pesos[stat] = peso
		suma_pesos += peso

	# Paso 3: stat = total × peso / suma.
	# Paso 4: redondeo por "mayor resto" para que la suma dé exactamente el total.
	var stats: Dictionary[String, int] = {}
	var restos: Array = []  # [resto, stat]
	var suma: int = 0
	for stat: String in DinoEspecie.STATS:
		var exacto: float = especie.total_stats * pesos[stat] / suma_pesos
		var entero: int = floori(exacto)
		stats[stat] = entero
		suma += entero
		restos.append([exacto - entero, stat])
	restos.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var faltan: int = especie.total_stats - suma
	for i: int in faltan:
		stats[restos[i][1]] += 1
	return stats


## PS máximos en combate (GDD 8.1).
static func ps_maximos(stats: Dictionary) -> int:
	return int(stats["ps"]) + Balance.BONO_PS
