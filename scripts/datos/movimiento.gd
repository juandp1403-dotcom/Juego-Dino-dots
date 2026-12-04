class_name Movimiento
extends Resource
## Datos de un movimiento (GDD 10.6). Los valores viven en res://data/movimientos/*.tres.
##
## Formato de `efectos` (cada efecto es un Dictionary con la clave "efecto"):
##   {"efecto":"quemar", "prob":15}
##   {"efecto":"etapa", "objetivo":"rival"|"usuario", "stat":"def", "cambio":-1, "prob":100}
##   {"efecto":"retroceso", "prob":10}             (el rival pierde este turno, si aún no actuó)
##   {"efecto":"robo_vida", "porcentaje":40}
##   {"efecto":"multigolpe", "min":3, "max":6}
##   {"efecto":"recarga"}
##   {"efecto":"no_consecutivo"}
##   {"efecto":"retroceso_al_fallar", "potencia":30}
##   {"efecto":"curar", "porcentaje":50}           (parte de los PS máximos)
##   {"efecto":"infalible"}                        (nunca falla)
##   {"efecto":"potencia_por_vida", "porcentaje":15}  (suma a la potencia esa parte de los PS máximos del usuario)
##   {"efecto":"prioridad"}                        (actúa antes, sin importar la Velocidad)
##   {"efecto":"abrazo"}                           (el rival no puede moverse este turno)
##   {"efecto":"autodano", "fraccion":0.25}        (Forcejeo: el usuario recibe esa fracción del daño causado)

const TIPO_NORMAL: String = "Normal"
const TIPO_FUEGO: String = "Fuego"
const TIPO_AGUA: String = "Agua"
const TIPO_PLANTA: String = "Planta"
const TIPO_TIERRA: String = "Tierra"

const CATEGORIA_DANO: String = "Dano"
const CATEGORIA_ESTADO: String = "Estado"
const CATEGORIA_CURACION: String = "Curacion"

const EFECTO_QUEMAR: String = "quemar"
const EFECTO_ETAPA: String = "etapa"
const EFECTO_RETROCESO: String = "retroceso"
const EFECTO_ROBO_VIDA: String = "robo_vida"
const EFECTO_MULTIGOLPE: String = "multigolpe"
const EFECTO_RECARGA: String = "recarga"
const EFECTO_NO_CONSECUTIVO: String = "no_consecutivo"
const EFECTO_RETROCESO_AL_FALLAR: String = "retroceso_al_fallar"
const EFECTO_CURAR: String = "curar"
const EFECTO_PRIORIDAD: String = "prioridad"
const EFECTO_ABRAZO: String = "abrazo"
const EFECTO_AUTODANO: String = "autodano"
const EFECTO_INFALIBLE: String = "infalible"
const EFECTO_POTENCIA_POR_VIDA: String = "potencia_por_vida"

const OBJETIVO_RIVAL: String = "rival"
const OBJETIVO_USUARIO: String = "usuario"

@export var id: StringName
@export var nombre: String
@export_enum("Normal", "Fuego", "Agua", "Planta", "Tierra") var tipo: String = ""
@export_enum("Dano", "Estado", "Curacion") var categoria: String = ""
@export var potencia: int = 0
## PA máximos. 0 significa PA infinitos (solo Forcejeo).
@export var pa_max: int = 10
@export_range(1, 100) var precision: int = 100
@export var efectos: Array[Dictionary] = []


## Nombre de cada estadística en las descripciones.
const NOMBRES_STAT: Dictionary[String, String] = {
	"atq": "el Ataque", "def": "la Defensa", "atqe": "el Ataque especial", "defe": "la Defensa especial", "vel": "la Velocidad",
	"prec": "la Precisión",
}


## Lo que hace el ataque, en palabras ("Daña al rival. Puede quemarlo (15 %).").
func describir() -> String:
	var frases: PackedStringArray = []
	if es_de_dano():
		frases.append("Daña al rival.")
	for e: Dictionary in efectos:
		match e.get("efecto", ""):
			EFECTO_QUEMAR:
				frases.append("Puede quemarlo (%d %%)." % int(e["prob"]))
			EFECTO_ETAPA:
				var cambio: float = float(e["cambio"])
				var frase: String = "%s %s punto%s %s%s" % ["Sube" if cambio > 0 else "Baja", str(snappedf(absf(cambio), 0.1)).trim_suffix(".0").replace(".", ","), "" if absf(cambio) <= 1.0 else "s",
						NOMBRES_STAT.get(e["stat"], ""), " del rival" if e["objetivo"] == OBJETIVO_RIVAL else " de tu dino"]
				frases.append(frase + (" (%d %%)." % int(e["prob"]) if int(e.get("prob", 100)) < 100 else "."))
			EFECTO_RETROCESO:
				frases.append("Si aún no atacó, pierde su turno." if int(e["prob"]) >= 100 \
						else "Si aún no atacó, puede perder su turno (%d %%)." % int(e["prob"]))
			EFECTO_PRIORIDAD:
				frases.append("Actúa primero.")
			EFECTO_ABRAZO:
				frases.append("El rival no puede moverse este turno.")
			EFECTO_ROBO_VIDA:
				frases.append("Tu dino recupera el %d %% del daño." % int(e["porcentaje"]))
			EFECTO_MULTIGOLPE:
				frases.append("Golpea de %d a %d veces." % [int(e["min"]), int(e["max"])])
			EFECTO_RECARGA:
				frases.append("Si acierta, tu dino descansa un turno.")
			EFECTO_NO_CONSECUTIVO:
				frases.append("Si acierta, no se puede usar seguido.")
			EFECTO_RETROCESO_AL_FALLAR:
				frases.append("Si falla, tu dino se hace daño.")
			EFECTO_INFALIBLE:
				frases.append("Nunca falla.")
			EFECTO_POTENCIA_POR_VIDA:
				frases.append("Suma a su potencia el %d %% de la vida total de tu dino." % int(e["porcentaje"]))
			EFECTO_CURAR:
				frases.append("Tu dino recupera el %d %% de su vida total." % int(e["porcentaje"]))
	return " ".join(frases)


func es_de_dano() -> bool:
	return categoria == CATEGORIA_DANO


## Daño o cambios de estadística al rival (no curas ni mejoras propias).
func apunta_al_rival() -> bool:
	return es_de_dano() or efectos.any(func(e: Dictionary) -> bool: return e.get("objetivo", "") == OBJETIVO_RIVAL)


func tiene_efecto(nombre_efecto: String) -> bool:
	return not obtener_efecto(nombre_efecto).is_empty()


## Devuelve el primer efecto con ese nombre, o un Dictionary vacío.
func obtener_efecto(nombre_efecto: String) -> Dictionary:
	for efecto: Dictionary in efectos:
		if efecto.get("efecto", "") == nombre_efecto:
			return efecto
	return {}


## Devuelve todos los efectos con ese nombre (p. ej. varias etapas).
func obtener_efectos(nombre_efecto: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for efecto: Dictionary in efectos:
		if efecto.get("efecto", "") == nombre_efecto:
			lista.append(efecto)
	return lista
