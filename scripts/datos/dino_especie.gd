class_name DinoEspecie
extends Resource
## Datos fijos de una especie (GDD 8.2-8.4). Los valores viven en res://data/especies/*.tres.
## Las estadísticas concretas NO están aquí: se generan por partida (generador_stats.gd).

const STATS: Array[String] = ["ps", "atq", "def", "atqe", "defe", "vel"]
const NOMBRES_STATS: Dictionary[String, String] = {
	"ps": "PS", "atq": "Atq", "def": "Def", "atqe": "AtqE", "defe": "DefE", "vel": "Vel",
}
const CATEGORIA_ALTA: String = "alta"
const CATEGORIA_NORMAL: String = "normal"
const CATEGORIA_BAJA: String = "baja"
const MOVIMIENTOS_POR_ESPECIE: int = 4

@export var id: StringName
## Su id en la base de datos (despliegue/base_de_datos.sql). No cambiarlo: las partidas guardadas lo usan.
@export var numero: int = 0
@export var nombre: String
@export_enum("Fuego", "Agua", "Planta", "Tierra") var tipo: String = ""
@export var total_stats: int = 0
## Categoría de cada estadística: {"ps":"normal", "atq":"alta", ...}
@export var perfil: Dictionary[String, String] = {}
@export var movimientos: Array[Movimiento] = []
@export var es_inicial: bool = false
## Color usado por el arte provisional (cajas de color) hasta el Hito 10.
@export var color_principal: Color = Color.GRAY
@export var sprite_frente: Texture2D
@export var sprite_espalda: Texture2D


## Estadísticas de una categoría ("alta", "normal" o "baja"), en el orden de STATS.
func stats_de_categoria(categoria: String) -> Array[String]:
	var lista: Array[String] = []
	for stat: String in STATS:
		if perfil.get(stat, "") == categoria:
			lista.append(stat)
	return lista
