class_name DinoFino
extends TextureRect
## Un dino en pequeño sin perder detalle: el sprite completo, con sus píxeles más finos que los del juego.
## Mientras haya alguno en pantalla, la ventana dibuja a su resolución real; lo demás se ve igual.

const ESCALA: float = 0.4
## Píxeles nítidos a cualquier tamaño: solo se mezclan los colores justo en el borde entre dos.
const SHADER: String = """
shader_type canvas_item;
varying vec4 tinte;
void vertex() {
	tinte = COLOR;
}
void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec2 f = fract(p);
	vec2 ancho = max(fwidth(p), vec2(0.0001));
	vec2 q = floor(p) + clamp(f / ancho, 0.0, 0.5) + clamp((f - 1.0) / ancho + 0.5, 0.0, 0.5);
	COLOR = texture(TEXTURE, q * TEXTURE_PIXEL_SIZE) * tinte;
}
"""

static var _material: ShaderMaterial
static var _en_pantalla: int = 0


func _enter_tree() -> void:
	con_detalle(get_window(), true)


func _exit_tree() -> void:
	con_detalle(get_window(), false)


## Quien muestre dinos achicados lo activa al entrar en pantalla y lo quita al salir.
static func con_detalle(ventana: Window, activo: bool) -> void:
	_en_pantalla += 1 if activo else -1
	ventana.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS if _en_pantalla > 0 else Window.CONTENT_SCALE_MODE_VIEWPORT


## `pies`: el centro de la base del dibujo. `caja`: lo llena sin pasar de su tamaño real; sin ella, todos van a ESCALA.
func mostrar(especie: DinoEspecie, pies: Vector2, caja: Vector2 = Vector2.ZERO) -> void:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = Shader.new()
		_material.shader.code = SHADER
	material = _material
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	texture = especie.sprite_frente
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var tamano: Vector2 = texture.get_size()
	size = tamano * (ESCALA if caja == Vector2.ZERO else minf(1.0, minf(caja.x / tamano.x, caja.y / tamano.y)))
	position = pies - Vector2(size.x / 2.0, size.y)
