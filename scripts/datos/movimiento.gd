class_name Movimiento
extends Resource
## Datos de un movimiento (GDD 10.6). Los valores viven en res://data/movimientos/*.tres.
##
## Formato de `efectos` (cada efecto es un Dictionary con la clave "efecto"):
##   {"efecto":"quemar", "prob":15}
##   {"efecto":"etapa", "objetivo":"rival"|"usuario", "stat":"def", "cambio":-1, "prob":100}
##   {"efecto":"retroceso", "prob":10}             (el rival pierde su acción si el usuario actuó primero)
##   {"efecto":"robo_vida", "porcentaje":40}
##   {"efecto":"multigolpe", "min":3, "max":6}
##   {"efecto":"recarga"}
##   {"efecto":"no_consecutivo"}
##   {"efecto":"retroceso_al_fallar", "potencia":30}
##   {"efecto":"curar", "cantidad":40}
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
const EFECTO_AUTODANO: String = "autodano"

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


func es_de_dano() -> bool:
	return categoria == CATEGORIA_DANO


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
