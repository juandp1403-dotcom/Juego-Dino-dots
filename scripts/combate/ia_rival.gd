class_name IaRival
extends RefCounted
## IA de los rivales (GDD 10.7). Ninguna usa objetos.

const MODO_SUAVE: String = "suave"
const MODO_LIDER: String = "lider"
const MODO_AZAR: String = "azar"
## Entrenadores que no son líderes (subordinado, Alfi, Lucía): como el líder, pero 50 % / 50 %.
const MODO_ENTRENADOR: String = "entrenador"


## Devuelve el índice del movimiento elegido entre `disponibles`, o -1 si no hay ninguno
## (en ese caso el motor usa Forcejeo).
static func elegir(modo: String, propio: Luchador, oponente: Luchador, disponibles: Array[int], rng: RandomNumberGenerator) -> int:
	if disponibles.is_empty():
		return -1
	var candidatos: Array[int] = _sin_movimientos_inutiles(propio, oponente, disponibles)
	match modo:
		MODO_SUAVE:
			var de_dano: Array[int] = []
			for i: int in candidatos:
				if propio.dino.movimientos()[i].es_de_dano():
					de_dano.append(i)
			if not de_dano.is_empty() and rng.randf() < Balance.IA_SUAVE_PROB_MAS_DEBIL:
				return _extremo(de_dano, propio, oponente, false)
			return candidatos[rng.randi_range(0, candidatos.size() - 1)]
		MODO_LIDER, MODO_ENTRENADOR:
			var prob: float = Balance.IA_LIDER_PROB_MEJOR if modo == MODO_LIDER else Balance.IA_ENTRENADOR_PROB_MEJOR
			if rng.randf() < prob:
				return _extremo(candidatos, propio, oponente, true)
			return candidatos[rng.randi_range(0, candidatos.size() - 1)]
		_:
			return candidatos[rng.randi_range(0, candidatos.size() - 1)]


## Daño esperado = potencia × efectividad × precisión (× golpes promedio si es multigolpe).
static func dano_esperado(movimiento: Movimiento, oponente: Luchador) -> float:
	if not movimiento.es_de_dano():
		return 0.0
	var golpes: float = 1.0
	var multigolpe: Dictionary = movimiento.obtener_efecto(Movimiento.EFECTO_MULTIGOLPE)
	if not multigolpe.is_empty():
		golpes = (int(multigolpe["min"]) + int(multigolpe["max"])) / 2.0
	return movimiento.potencia * golpes * TablaTipos.efectividad(movimiento.tipo, oponente.tipo()) * movimiento.precision / 100.0


## El de mayor (o menor) daño esperado; los empates se resuelven por el primero.
static func _extremo(indices: Array[int], propio: Luchador, oponente: Luchador, mayor: bool) -> int:
	var elegido: int = indices[0]
	var mejor: float = dano_esperado(propio.dino.movimientos()[elegido], oponente)
	for i: int in indices:
		var valor: float = dano_esperado(propio.dino.movimientos()[i], oponente)
		if (mayor and valor > mejor) or (not mayor and valor < mejor):
			mejor = valor
			elegido = i
	return elegido


## Quita los movimientos de estado que ya no sirven (todas sus etapas en ±2 o más) y la
## curación con los PS llenos. Si no queda nada, devuelve la lista original.
static func _sin_movimientos_inutiles(propio: Luchador, oponente: Luchador, disponibles: Array[int]) -> Array[int]:
	var utiles: Array[int] = []
	for i: int in disponibles:
		var mov: Movimiento = propio.dino.movimientos()[i]
		if mov.categoria == Movimiento.CATEGORIA_CURACION and propio.ps_completos():
			continue
		if mov.categoria == Movimiento.CATEGORIA_ESTADO and _etapas_al_tope(mov, propio, oponente):
			continue
		utiles.append(i)
	return utiles if not utiles.is_empty() else disponibles


static func _etapas_al_tope(mov: Movimiento, propio: Luchador, oponente: Luchador) -> bool:
	var efectos: Array[Dictionary] = mov.obtener_efectos(Movimiento.EFECTO_ETAPA)
	if efectos.is_empty():
		return false
	for efecto: Dictionary in efectos:
		var cambio: float = float(efecto["cambio"])
		if efecto["objetivo"] == Movimiento.OBJETIVO_USUARIO:
			if cambio > 0 and propio.etapas[efecto["stat"]] < Balance.ETAPA_TOPE_IA:
				return false
		elif cambio < 0 and oponente.etapas[efecto["stat"]] > -Balance.ETAPA_TOPE_IA:
			return false
	return true
