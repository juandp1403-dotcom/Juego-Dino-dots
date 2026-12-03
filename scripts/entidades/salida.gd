class_name Salida
extends Area2D
## Casilla de salida (capa 5). Al terminar un paso sobre ella, el nivel hace un fundido
## y carga `destino`, colocando al jugador en el marcador `punto_destino` (GDD 3).
## Sin destino, muestra "Próximamente". Si no está activa, muestra `mensaje_bloqueada`
## y el jugador retrocede una casilla.

@export_file("*.tscn") var destino: String = ""
@export var punto_destino: StringName = &""
@export var activa: bool = true
@export var mensaje_bloqueada: String = ""
