class_name Luchador
extends RefCounted
## Un dino dentro de un combate: su DinoInstancia (PS y PA persistentes) más el estado
## temporal del combate (etapas, quemadura, recarga, retroceso, bloqueo no consecutivo).
## Al terminar el combate este objeto se descarta, así que las etapas se reinician y la
## quemadura se cura (GDD 10.4 y 10.8).

const STATS_CON_ETAPA: Array[String] = ["atq", "def", "atqe", "defe", "vel", "prec"]

var dino: DinoInstancia
var lado: int
## Nombre que se muestra en los mensajes ("T-REY" o "TRICE rival").
var etiqueta: String
## "prec" es la precisión de sus ataques. Puede cambiar de medio en medio punto.
var etapas: Dictionary[String, float] = {}
var quemadura_turnos: int = 0
var debe_recargar: bool = false
## Retrocedió: pierde este turno, si aún no actuó.
var retrocedio: bool = false
## Abrazo de oso: no puede moverse este turno.
var abrazado: bool = false
## Movimiento no consecutivo que no se puede elegir este turno.
var bloqueado: StringName = &""
## Movimiento no consecutivo usado en el turno en curso (pasa a `bloqueado` al final del turno).
var no_consecutivo_este_turno: StringName = &""
var debilitado_anunciado: bool = false


func _init(p_dino: DinoInstancia, p_lado: int, p_etiqueta: String) -> void:
	dino = p_dino
	lado = p_lado
	etiqueta = p_etiqueta
	for stat: String in STATS_CON_ETAPA:
		etapas[stat] = 0.0


## Multiplicador de una etapa (GDD 10.4): (2+n)/2 si sube y 2/(2−n) si baja.
static func multiplicador_etapa(etapa: float) -> float:
	if etapa >= 0:
		return (2.0 + etapa) / 2.0
	return 2.0 / (2.0 - etapa)


## Estadística con su etapa aplicada. "ps" no tiene etapas.
func stat_efectiva(stat: String) -> float:
	var base: float = dino.stats[stat]
	if etapas.has(stat):
		return base * multiplicador_etapa(etapas[stat])
	return base


func tipo() -> String:
	return dino.tipo()


func esta_debilitado() -> bool:
	return dino.esta_debilitado()


func esta_quemado() -> bool:
	return quemadura_turnos > 0


func ps_completos() -> bool:
	return dino.ps_actual >= dino.ps_max()
