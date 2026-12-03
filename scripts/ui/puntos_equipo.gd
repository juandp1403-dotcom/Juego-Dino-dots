class_name PuntosEquipo
extends Control
## Puntos del equipo en combate (GDD 6.1): uno por dino, lleno si puede luchar y vacío si
## está debilitado. Así se ve cuántos dinos le quedan a cada lado.

const COLOR_LLENO: Color = Color("#E0603A")
const COLOR_VACIO: Color = Color("#4A3826")
const COLOR_BORDE: Color = Color("#2B1D12")
const SEPARACION: float = 7.0
const RADIO: float = 2.5

var _estados: Array[bool] = []


func fijar(estados: Array[bool]) -> void:
	_estados = estados.duplicate()
	custom_minimum_size = Vector2(maxf(0.0, _estados.size() * SEPARACION - 1.0), RADIO * 2.0 + 1.0)
	size = custom_minimum_size
	queue_redraw()


func estados() -> Array[bool]:
	return _estados.duplicate()


func _draw() -> void:
	for i: int in _estados.size():
		var centro: Vector2 = Vector2(RADIO + i * SEPARACION, RADIO + 0.5)
		draw_circle(centro, RADIO + 0.5, COLOR_BORDE)
		draw_circle(centro, RADIO - 0.5, COLOR_LLENO if _estados[i] else COLOR_VACIO)
