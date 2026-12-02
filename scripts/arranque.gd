extends Node2D
## Escena de arranque provisional (Hito 0).
## Dibuja el borde del área base (240×160) para comprobar la resolución.

const COLOR_FONDO: Color = Color("#E6C88A")
const COLOR_BORDE: Color = Color("#2B1D12")


func _ready() -> void:
	var tam: Vector2i = Vector2i(
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"))
	print("Dino-dots: resolución base %dx%d" % [tam.x, tam.y])


func _draw() -> void:
	var area: Rect2 = get_viewport_rect()
	draw_rect(area, COLOR_FONDO)
	draw_rect(area.grow(-0.5), COLOR_BORDE, false, 1.0)
	# Cuadrícula de 16 px para ver la escala de las casillas.
	for x: int in range(16, int(area.size.x), 16):
		draw_line(Vector2(x, 0), Vector2(x, area.size.y), Color(COLOR_BORDE, 0.15))
	for y: int in range(16, int(area.size.y), 16):
		draw_line(Vector2(0, y), Vector2(area.size.x, y), Color(COLOR_BORDE, 0.15))
