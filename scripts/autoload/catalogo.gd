extends Node
## Autoload `Catalogo`: carga todas las especies y movimientos de res://data/.

const RUTA_ESPECIES: String = "res://data/especies/"
const RUTA_MOVIMIENTOS: String = "res://data/movimientos/"
const ID_FORCEJEO: StringName = &"forcejeo"

var _especies: Dictionary[StringName, DinoEspecie] = {}
var _movimientos: Dictionary[StringName, Movimiento] = {}


func _ready() -> void:
	cargar()


func cargar() -> void:
	_especies.clear()
	_movimientos.clear()
	for recurso: Resource in _cargar_carpeta(RUTA_MOVIMIENTOS):
		var movimiento: Movimiento = recurso as Movimiento
		if movimiento == null:
			push_error("Catalogo: %s no es un Movimiento" % recurso.resource_path)
			continue
		_movimientos[movimiento.id] = movimiento
	for recurso: Resource in _cargar_carpeta(RUTA_ESPECIES):
		var especie: DinoEspecie = recurso as DinoEspecie
		if especie == null:
			push_error("Catalogo: %s no es una DinoEspecie" % recurso.resource_path)
			continue
		_especies[especie.id] = especie


func obtener_especie(id: StringName) -> DinoEspecie:
	if not _especies.has(id):
		push_error("Catalogo: especie desconocida '%s'" % id)
		return null
	return _especies[id]


func obtener_movimiento(id: StringName) -> Movimiento:
	if not _movimientos.has(id):
		push_error("Catalogo: movimiento desconocido '%s'" % id)
		return null
	return _movimientos[id]


func existe_especie(id: StringName) -> bool:
	return _especies.has(id)


func ids_especies() -> Array[StringName]:
	var ids: Array[StringName] = _especies.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return ids


func ids_movimientos() -> Array[StringName]:
	var ids: Array[StringName] = _movimientos.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return ids


func especies_de_tipo(tipo: String) -> Array[DinoEspecie]:
	var lista: Array[DinoEspecie] = []
	for id: StringName in ids_especies():
		if _especies[id].tipo == tipo:
			lista.append(_especies[id])
	return lista


func movimiento_forcejeo() -> Movimiento:
	return obtener_movimiento(ID_FORCEJEO)


## Carga los .tres de una carpeta. ResourceLoader.list_directory también
## funciona en el juego exportado (donde los .tres se reasignan a binario).
func _cargar_carpeta(ruta: String) -> Array[Resource]:
	var recursos: Array[Resource] = []
	var archivos: PackedStringArray = ResourceLoader.list_directory(ruta)
	archivos.sort()
	for archivo: String in archivos:
		if not archivo.ends_with(".tres") and not archivo.ends_with(".res"):
			continue
		var recurso: Resource = load(ruta + archivo)
		if recurso != null:
			recursos.append(recurso)
	return recursos
