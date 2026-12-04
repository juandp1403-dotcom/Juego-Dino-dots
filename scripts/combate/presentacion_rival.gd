class_name PresentacionRival
extends Control
## Cinemática corta antes del combate: se abre una franja, entra el rival y se lee
## "Lucharás contra …". `aceptar` la adelanta.
## Uso:  await presentacion.mostrar("Steller", retrato)

const TAMANO: Vector2 = Vector2(240, 160)
const SEGUNDOS_ENTRADA: float = 0.35
const SEGUNDOS_PAUSA: float = 1.8
const SEGUNDOS_SALIDA: float = 0.3
const TEXTO: String = "Lucharás contra"
const COLOR_VELO: Color = Color(0.09, 0.05, 0.04, 0.55)
const COLOR_FRANJA: Color = Color("#8A2A1C")
const COLOR_RAYAS: Color = Color("#B8452A")
const COLOR_BORDE: Color = Color("#E8D9B5")
const COLOR_CONTORNO: Color = Color("#2B1D12")
const COLOR_NOMBRE: Color = Color("#FFE07A")
const COLOR_TEXTO: Color = Color("#F4EAD8")
## Centro y medio alto de la franja; a la derecha es más alta que a la izquierda.
const CENTRO_FRANJA: float = 78.0
const MEDIO_ALTO: Vector2 = Vector2(34, 46)
const SUELO: float = 122.0
const CENTRO_RIVAL: float = 188.0
const X_TEXTO: float = 12.0
const ANCHO_TEXTO: float = 136.0
const VELOCIDAD_RAYAS: float = 260.0
const RAYAS: int = 16

var _apertura: float = 0.0
var _tiempo: float = 0.0


func mostrar(nombre: String, imagen: Texture2D) -> void:
	size = TAMANO
	var rival: TextureRect = TextureRect.new()
	rival.texture = imagen
	var x_rival: float = roundf(minf(CENTRO_RIVAL - imagen.get_width() / 2.0, TAMANO.x - imagen.get_width() - 4.0))
	rival.position = Vector2(TAMANO.x, SUELO - imagen.get_height())
	add_child(rival)
	var textos: Control = Control.new()
	textos.position.x = -ANCHO_TEXTO - X_TEXTO
	add_child(textos)
	var titulo: Label = _letrero(nombre.to_upper(), 2, COLOR_NOMBRE)
	textos.add_child(titulo)
	var alto: float = titulo.get_minimum_size().y * 2.0
	titulo.position.y = roundf(CENTRO_FRANJA - alto / 2.0 + 6.0)
	var encabezado: Label = _letrero(TEXTO, 1, COLOR_TEXTO)
	encabezado.position.y = titulo.position.y - 13.0
	textos.add_child(encabezado)

	Sonido.efecto(&"golpe_fuerte")
	var entrada: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	entrada.tween_property(self, "_apertura", 1.0, SEGUNDOS_ENTRADA)
	entrada.tween_property(rival, "position:x", x_rival, SEGUNDOS_ENTRADA).set_delay(SEGUNDOS_ENTRADA / 2.0)
	entrada.tween_property(textos, "position:x", X_TEXTO, SEGUNDOS_ENTRADA).set_delay(SEGUNDOS_ENTRADA / 2.0)
	await entrada.finished
	var espera: float = 0.0
	while espera < SEGUNDOS_PAUSA and not Input.is_action_just_pressed(&"aceptar"):
		await get_tree().process_frame
		espera += get_process_delta_time()
	var salida: Tween = create_tween()
	salida.tween_property(self, "modulate:a", 0.0, SEGUNDOS_SALIDA)
	await salida.finished


func _letrero(texto: String, escala: int, color: Color) -> Label:
	var letrero: Label = Label.new()
	letrero.scale = Vector2(escala, escala)
	letrero.autowrap_mode = TextServer.AUTOWRAP_WORD
	letrero.custom_minimum_size.x = ANCHO_TEXTO / escala
	letrero.size.x = ANCHO_TEXTO / escala
	letrero.text = texto
	letrero.add_theme_color_override(&"font_color", color)
	letrero.add_theme_color_override(&"font_shadow_color", COLOR_CONTORNO)
	letrero.add_theme_constant_override(&"shadow_offset_x", 1)
	letrero.add_theme_constant_override(&"shadow_offset_y", 1)
	letrero.add_theme_constant_override(&"line_spacing", -2 if escala > 1 else 1)
	return letrero


func _process(delta: float) -> void:
	_tiempo += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, TAMANO), COLOR_VELO)
	var medio: Vector2 = MEDIO_ALTO * _apertura
	if medio.x < 1.0:
		return
	_franja(medio + Vector2(4, 4), COLOR_CONTORNO)
	_franja(medio + Vector2(3, 3), COLOR_BORDE)
	_franja(medio + Vector2(1, 1), COLOR_CONTORNO)
	_franja(medio, COLOR_FRANJA)
	# Rayas de velocidad, a distintas alturas y ritmos.
	for i: int in RAYAS:
		var largo: float = 24.0 + (i * 37) % 50
		var recorrido: float = TAMANO.x + largo
		var x: float = roundf(TAMANO.x - fmod(_tiempo * VELOCIDAD_RAYAS * (0.6 + (i * 7 % 5) * 0.15) + i * 61.0, recorrido))
		var y: float = roundf(CENTRO_FRANJA + (float(i * 5 % RAYAS) / (RAYAS - 1) * 2.0 - 1.0) * (medio.x - 3.0))
		draw_rect(Rect2(x, y, largo, 1 + i % 2), COLOR_RAYAS)


func _franja(medio: Vector2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, CENTRO_FRANJA - medio.x), Vector2(TAMANO.x, CENTRO_FRANJA - medio.y),
		Vector2(TAMANO.x, CENTRO_FRANJA + medio.y), Vector2(0, CENTRO_FRANJA + medio.x)]), color)
