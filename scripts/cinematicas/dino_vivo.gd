class_name DinoVivo
extends Sprite2D
## Un dino de las cinemáticas. Es un solo dibujo: el shader mueve sus píxeles para que respire,
## mueva el cuello, camine y se agache, sin cuadros de animación. `position` = donde apoya los pies.

const SHADER: String = """
shader_type canvas_item;
uniform float respira = 1.0;
uniform float cuello = 1.0;
uniform float pasos = 0.0;
uniform float agacha = 0.0;
uniform float hundido = 0.0;
uniform float fase = 0.0;
const float MARGEN = 10.0;
const float PATAS = 0.24;
varying vec4 tinte;
void vertex() {
	vec2 lado = sign(UV - 0.5);
	VERTEX += lado * MARGEN;
	UV += lado * MARGEN * TEXTURE_PIXEL_SIZE;
	tinte = COLOR;
}
void fragment() {
	vec2 tamano = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 real = UV * tamano;
	vec2 p = floor(real);
	// Nítido a cualquier tamaño: solo se mezclan los colores justo en el borde entre dos píxeles.
	vec2 f = real - p;
	vec2 ancho = max(fwidth(real), vec2(0.0001));
	vec2 nitido = clamp(f / ancho, 0.0, 0.5) + clamp((f - 1.0) / ancho + 0.5, 0.0, 0.5);
	bool bajo_el_agua = p.y >= tamano.y - hundido;
	float alto = 1.0 - (p.y + 0.5) / tamano.y;
	float t = TIME * 2.4 + fase;
	p.x -= round(cuello * sin(t * 0.8 + alto) * alto * alto);
	p.y -= round((agacha + respira * (0.5 - 0.5 * sin(t))) * clamp(alto * 1.2 - 0.1, 0.0, 1.0));
	if (pasos > 0.0 && alto < PATAS) {
		float giro = TIME * 9.0 + fase + step(tamano.x * 0.5, p.x) * PI;
		float baja = 1.0 - max(alto, 0.0) / PATAS;
		p.y += round(max(sin(giro), 0.0) * pasos * baja);
		p.x += round(cos(giro) * baja);
	}
	vec2 uv = (p + nitido) * TEXTURE_PIXEL_SIZE;
	COLOR = texture(TEXTURE, uv) * tinte;
	if (bajo_el_agua || uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		COLOR.a = 0.0;
	}
}
"""

static var _shader: Shader

## Píxeles que sube y baja al respirar.
var respira: float = 1.0:
	set(valor):
		respira = valor
		_material().set_shader_parameter(&"respira", valor)
## Píxeles que se mueve la cabeza de lado a lado.
var cuello: float = 1.0:
	set(valor):
		cuello = valor
		_material().set_shader_parameter(&"cuello", valor)
## Píxeles que levanta las patas al caminar (0 = quieto).
var pasos: float = 0.0:
	set(valor):
		pasos = valor
		_material().set_shader_parameter(&"pasos", valor)
## Píxeles que baja la cabeza.
var agacha: float = 0.0:
	set(valor):
		agacha = valor
		_material().set_shader_parameter(&"agacha", valor)

## Píxeles de abajo que tapa el agua; `position` queda en la superficie.
var hundido: float = 0.0:
	set(valor):
		hundido = valor
		offset.y = valor - texture.get_height()
		_material().set_shader_parameter(&"hundido", valor)


func _init(dibujo: Texture2D, pies: Vector2, a_la_derecha: bool = false) -> void:
	texture = dibujo
	centered = false
	offset = Vector2(-floorf(dibujo.get_width() / 2.0), -dibujo.get_height())
	position = pies
	scale.x = -1.0 if a_la_derecha else 1.0
	texture_filter = TEXTURE_FILTER_LINEAR
	_material().set_shader_parameter(&"fase", randf() * TAU)


## Lo achica para que quepa en `caja`, sin perder detalle (ver `DinoFino.con_detalle`).
func ajustar(caja: Vector2) -> void:
	var tamano: Vector2 = texture.get_size() - Vector2(0, hundido)
	scale = Vector2(signf(scale.x), 1.0) * minf(1.0, minf(caja.x / tamano.x, caja.y / tamano.y))


## Un punto del dibujo (en píxeles de su imagen), en las coordenadas de su capa.
func punto(x: float, y: float) -> Vector2:
	return position + (Vector2(x, y) + offset) * scale


func _material() -> ShaderMaterial:
	if material == null:
		if _shader == null:
			_shader = Shader.new()
			_shader.code = SHADER
		material = ShaderMaterial.new()
		(material as ShaderMaterial).shader = _shader
	return material
