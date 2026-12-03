class_name PanelTipos
extends Panel
## Tabla de tipos (GDD 9.1): contra quién es fuerte y contra quién es débil cada tipo.
## La usan el tutorial (con `resaltar`) y el menú de pausa.

const TIPOS: Array[String] = [Movimiento.TIPO_FUEGO, Movimiento.TIPO_AGUA, Movimiento.TIPO_PLANTA, Movimiento.TIPO_TIERRA]
const COLUMNAS: Array[float] = [10.0, 86.0, 164.0]
const TITULOS: PackedStringArray = ["TIPO", "FUERTE ANTE", "DÉBIL ANTE"]
const ALTO_FILA: float = 20.0
const ANCHO_INSIGNIA: float = 62.0
const COLOR_APAGADO: Color = Color(1, 1, 1, 0.3)

var _filas: Array[Control] = []


func _ready() -> void:
	size = Vector2(240, 112)
	for i: int in TITULOS.size():
		var titulo: Label = Label.new()
		titulo.text = TITULOS[i]
		titulo.position = Vector2(COLUMNAS[i] - 4.0, 7)
		titulo.size = Vector2(ANCHO_INSIGNIA + 8.0, 13)
		titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(titulo)
	for i: int in TIPOS.size():
		var fila: Control = Control.new()
		fila.position = Vector2(0, 26 + i * ALTO_FILA)
		add_child(fila)
		_filas.append(fila)
		HojaDino.insignia(fila, TIPOS[i], Vector2(COLUMNAS[0], 0), ANCHO_INSIGNIA)
		HojaDino.insignia(fila, TablaTipos.fuerte_contra(TIPOS[i]), Vector2(COLUMNAS[1], 0), ANCHO_INSIGNIA)
		HojaDino.insignia(fila, TablaTipos.debil_contra(TIPOS[i]), Vector2(COLUMNAS[2], 0), ANCHO_INSIGNIA)


## Deja encendida solo la fila de ese tipo ("" = todas).
func resaltar(tipo: String) -> void:
	for i: int in TIPOS.size():
		_filas[i].modulate = Color.WHITE if tipo.is_empty() or TIPOS[i] == tipo else COLOR_APAGADO
