class_name Interactuable
extends StaticBody2D
## Objeto del mapa que bloquea el paso y se revisa con `aceptar` desde la casilla de
## enfrente (capa 4, Interactuables). El nivel puede asignar `accion` (una corrutina
## que recibe al jugador) para eventos; si no, se muestran los `textos`.

signal revisado(jugador: Node)

@export var textos: PackedStringArray = []

var accion: Callable


func interactuar(jugador: Node) -> void:
	revisado.emit(jugador)
	if accion.is_valid():
		await accion.call(jugador)
	elif not textos.is_empty():
		await Dialogo.decir(Array(textos))
