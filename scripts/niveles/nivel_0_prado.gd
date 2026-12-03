extends Nivel
## Nivel 0 — Prado inicial (GDD 7.1). El jugador aparece al sur; a pocos pasos está
## el esqueleto humano con la bolsa.
## Hito 6: mapa, movimiento y revisar el esqueleto. El evento de la bolsa, la elección
## del inicial y el combate tutorial llegan en el Hito 7.

## Texto provisional hasta el Hito 7 (no es un diálogo de la historia).
const TEXTO_ESQUELETO_PROVISIONAL: String = "Es un esqueleto humano. A su lado hay una bolsa de piel."

@onready var esqueleto: Interactuable = $Entidades/Esqueleto


func _ready() -> void:
	super()
	esqueleto.accion = _revisar_esqueleto


func _revisar_esqueleto(_jugador: Node) -> void:
	await Dialogo.decir(TEXTO_ESQUELETO_PROVISIONAL)
