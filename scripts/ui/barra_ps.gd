class_name BarraPS
extends Control
## Barra de PS (GDD 6.1): verde > 50 %, amarilla > 20 %, roja ≤ 20 %. Baja o sube animada.

signal valor_mostrado(ps: int)

const COLOR_VERDE: Color = Color("#58A048")
const COLOR_AMARILLO: Color = Color("#E0B030")
const COLOR_ROJO: Color = Color("#C83C28")
const COLOR_VACIO: Color = Color("#4A3826")
const COLOR_BORDE: Color = Color("#2B1D12")
const UMBRAL_VERDE: float = 0.5
const UMBRAL_AMARILLO: float = 0.2
## Segundos que tarda la barra en recorrer el 100 %.
const SEGUNDOS_BARRA_COMPLETA: float = 1.2

var maximo: int = 1
var _valor: float = 1.0


func fijar(actual: int, p_maximo: int) -> void:
	maximo = maxi(1, p_maximo)
	_valor = actual
	valor_mostrado.emit(actual)
	queue_redraw()


## Anima la barra hasta `actual`. Se puede esperar con await.
func animar_a(actual: int, p_maximo: int) -> void:
	maximo = maxi(1, p_maximo)
	var diferencia: float = absf(actual - _valor)
	if diferencia < 0.5:
		fijar(actual, p_maximo)
		return
	var duracion: float = clampf(diferencia / maximo * SEGUNDOS_BARRA_COMPLETA, 0.15, SEGUNDOS_BARRA_COMPLETA)
	var tween: Tween = create_tween()
	tween.tween_method(_al_animar, _valor, float(actual), duracion)
	await tween.finished
	fijar(actual, p_maximo)


func _al_animar(valor: float) -> void:
	_valor = valor
	valor_mostrado.emit(roundi(valor))
	queue_redraw()


static func color_para(fraccion: float) -> Color:
	if fraccion > UMBRAL_VERDE:
		return COLOR_VERDE
	if fraccion > UMBRAL_AMARILLO:
		return COLOR_AMARILLO
	return COLOR_ROJO


func _draw() -> void:
	var fraccion: float = clampf(_valor / maximo, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_BORDE)
	var interior: Rect2 = Rect2(Vector2.ONE, size - Vector2(2, 2))
	draw_rect(interior, COLOR_VACIO)
	var ancho: float = ceilf(interior.size.x * fraccion) if _valor > 0.0 else 0.0
	if ancho > 0.0:
		draw_rect(Rect2(interior.position, Vector2(ancho, interior.size.y)), color_para(fraccion))
