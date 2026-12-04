class_name TablaTipos
extends RefCounted
## Reglas de tipos (GDD 9): efectividad y qué estadística usa cada tipo de movimiento.

## Multiplicadores distintos de ×1 (tipo del movimiento → tipo del defensor).
const TABLA: Dictionary = {
	"Fuego": {"Agua": 0.7, "Planta": 1.5},
	"Agua": {"Fuego": 1.5, "Planta": 0.7},
	"Planta": {"Fuego": 0.7, "Agua": 1.5},
	"Tierra": {"Tierra": 1.25},
	"Normal": {"Tierra": 0.8},
}


static func efectividad(tipo_movimiento: String, tipo_defensor: String) -> float:
	var fila: Dictionary = TABLA.get(tipo_movimiento, {})
	return fila.get(tipo_defensor, 1.0)


## El tipo al que más daño le hace (cada tipo tiene uno).
static func fuerte_contra(tipo: String) -> String:
	for otro: String in TABLA:
		if es_muy_eficaz(efectividad(tipo, otro)):
			return otro
	return ""


## El tipo que más daño le hace.
static func debil_contra(tipo: String) -> String:
	for otro: String in TABLA:
		if es_muy_eficaz(efectividad(otro, tipo)):
			return otro
	return ""


static func es_muy_eficaz(multiplicador: float) -> bool:
	return multiplicador > 1.0


static func es_poco_eficaz(multiplicador: float) -> bool:
	return multiplicador < 1.0


## Ataque efectivo (A) del atacante para un movimiento de ese tipo (GDD 9.2), con etapas.
static func ataque_efectivo(tipo_movimiento: String, atacante: Luchador) -> float:
	match tipo_movimiento:
		Movimiento.TIPO_FUEGO:
			return atacante.stat_efectiva("atqe")
		Movimiento.TIPO_AGUA:
			var valor: float = atacante.stat_efectiva("atq") + Balance.FACTOR_VEL_AGUA * atacante.stat_efectiva("vel")
			return valor / (1.0 + Balance.FACTOR_VEL_AGUA) if Balance.NORMALIZAR_ATAQUES else valor
		Movimiento.TIPO_PLANTA:
			var valor: float = atacante.stat_efectiva("atq") + Balance.FACTOR_PS_PLANTA * atacante.stat_efectiva("ps")
			return valor / (1.0 + Balance.FACTOR_PS_PLANTA) if Balance.NORMALIZAR_ATAQUES else valor
		Movimiento.TIPO_TIERRA:
			return (atacante.stat_efectiva("atq") + atacante.stat_efectiva("atqe")) / 2.0
		_:
			return (atacante.stat_efectiva("atq") + atacante.stat_efectiva("vel")) / Balance.DIVISOR_NORMAL 					* Balance.FACTOR_PS_NORMAL * atacante.dino.ps_max()


## Defensa efectiva (D) del defensor contra un movimiento de ese tipo (GDD 9.2), con etapas.
static func defensa_efectiva(tipo_movimiento: String, defensor: Luchador) -> float:
	match tipo_movimiento:
		Movimiento.TIPO_FUEGO:
			return defensor.stat_efectiva("defe")
		Movimiento.TIPO_TIERRA:
			return (defensor.stat_efectiva("def") + defensor.stat_efectiva("defe")) / 2.0
		_:
			return defensor.stat_efectiva("def")
