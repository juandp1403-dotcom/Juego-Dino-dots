class_name SpriteDino
extends Control
## Imagen de un dino en combate o en una carta. Dibuja `sprite_frente` a tamaño real,
## centrado y apoyado abajo (en las cartas, recortado a su ventana). `de_espaldas` = dino del jugador: usa `sprite_espalda` o, si
## no hay, el frente reflejado (mirando hacia el rival). Sin imagen, dibuja una caja con
## el color principal de la especie y su nombre.

const COLOR_BORDE: Color = Color("#2B1D12")
const COLOR_TEXTO_CLARO: Color = Color("#E8D9B5")
const COLOR_TEXTO_OSCURO: Color = Color("#2B1D12")

@export var de_espaldas: bool = false

var especie: DinoEspecie


func mostrar_especie(p_especie: DinoEspecie) -> void:
	especie = p_especie
	modulate = Color.WHITE
	visible = true
	queue_redraw()


func _draw() -> void:
	if especie == null:
		return
	var textura: Texture2D = especie.sprite_frente
	var reflejar: bool = de_espaldas
	if de_espaldas and especie.sprite_espalda != null:
		textura = especie.sprite_espalda
		reflejar = false
	if textura != null:
		var tam_tex: Vector2 = textura.get_size()
		var pos: Vector2 = Vector2(roundf((size.x - tam_tex.x) / 2.0), size.y - tam_tex.y)
		if clip_contents:   # en las cartas: si no cabe, se ve desde la cabeza
			pos = pos.max(Vector2.ZERO)
		if reflejar:
			# Con ancho negativo Godot refleja la textura sin moverla de sitio.
			draw_texture_rect(textura, Rect2(pos, Vector2(-tam_tex.x, tam_tex.y)), false)
		else:
			draw_texture_rect(textura, Rect2(pos, tam_tex), false)
		return
	var color: Color = especie.color_principal
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_BORDE)
	draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), color)
	# Un "ojo" para indicar hacia dónde mira (el rival mira a la izquierda; el jugador, de espaldas, no).
	if not de_espaldas:
		draw_rect(Rect2(Vector2(8, 10), Vector2(4, 4)), COLOR_BORDE)
	var fuente: Font = get_theme_default_font()
	var tam: int = get_theme_default_font_size()
	var texto: String = especie.nombre
	var claro: bool = color.get_luminance() < 0.5
	var ancho_texto: float = fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var pos: Vector2 = Vector2(roundf((size.x - ancho_texto) / 2.0), roundf(size.y / 2.0 + 3.0))
	draw_string(fuente, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, COLOR_TEXTO_CLARO if claro else COLOR_TEXTO_OSCURO)
