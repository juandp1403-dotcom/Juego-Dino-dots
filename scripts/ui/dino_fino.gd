class_name DinoFino
extends TextureRect
## Un dino en pequeño sin perder detalle: el sprite completo, con sus píxeles más finos que los del juego.
## Necesita que la ventana dibuje a su resolución real (`DinoFino.detalle(ventana, true)`).

const ESCALA: float = 0.4
## Píxeles nítidos a cualquier tamaño: solo se mezclan los colores justo en el borde entre dos.
const SHADER: String = """
shader_type canvas_item;
void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec2 f = fract(p);
	vec2 ancho = max(fwidth(p), vec2(0.0001));
	vec2 q = floor(p) + clamp(f / ancho, 0.0, 0.5) + clamp((f - 1.0) / ancho + 0.5, 0.0, 0.5);
	COLOR = texture(TEXTURE, q * TEXTURE_PIXEL_SIZE);
}
"""

static var _material: ShaderMaterial


## El resto de la pantalla se ve igual con o sin detalle.
static func detalle(ventana: Window, activo: bool) -> void:
	ventana.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS if activo else Window.CONTENT_SCALE_MODE_VIEWPORT


## `pies`: el centro de la base del dibujo.
func mostrar(especie: DinoEspecie, pies: Vector2) -> void:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = Shader.new()
		_material.shader.code = SHADER
	material = _material
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	texture = especie.sprite_frente
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	size = texture.get_size() * ESCALA
	position = pies - Vector2(size.x / 2.0, size.y)
