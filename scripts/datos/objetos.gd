class_name Objetos
extends RefCounted
## Objetos de la mochila (GDD 11.2).

const POCION: StringName = &"pocion"
const SUPERPOCION: StringName = &"superpocion"

## Orden en que se muestran en la mochila.
const ORDEN: Array[StringName] = [POCION, SUPERPOCION]

const DATOS: Dictionary = {
	POCION: {"nombre": "Poción", "cura": Balance.CURA_POCION, "descripcion": "Cura 20 PS."},
	SUPERPOCION: {"nombre": "Superpoción", "cura": Balance.CURA_SUPERPOCION, "descripcion": "Cura 40 PS."},
}


static func nombre(id: StringName) -> String:
	return DATOS[id]["nombre"]


static func cura(id: StringName) -> int:
	return DATOS[id]["cura"]


static func descripcion(id: StringName) -> String:
	return DATOS[id]["descripcion"]
