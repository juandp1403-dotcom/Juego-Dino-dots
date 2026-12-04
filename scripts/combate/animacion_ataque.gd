class_name AnimacionAtaque
extends Node2D
## Anima lo que dice el nombre de cada ataque: un mordisco muerde, un coletazo barre y un tsunami
## cruza la pantalla. Hay un método por ataque (su id con "_" delante) y todos se arman con las
## mismas piezas (pintar_ataques.py). Cada uno tiene su sonido: efectos/ataque_<id>.wav.
## Uso:  await animacion.animar(&"tsunami", sprite_usuario, sprite_objetivo)

const RUTA: String = "res://assets/sprites/ui/ataques/%s.png"
const CUADROS: Dictionary[String, int] = {
	"tajo": 3, "tajo_lava": 3, "tajo_tierra": 3, "barrido": 3, "barrido_agua": 3, "barrido_hoja": 3,
	"fuego": 2, "bola": 2, "alma": 2, "explosion": 5, "explosion_alma": 5, "explosion_agua": 5,
	"explosion_polvo": 5, "explosion_tinta": 5, "mancha": 3, "aro": 4, "aro_tierra": 4, "aro_blanco": 4, "columna": 4, "columna_lava": 4,
	"ola": 3, "tentaculo": 3, "polvo": 3, "brillo": 2, "aurora": 3,
}
## Se animan en cada golpe, no una sola vez.
const POR_GOLPE: Array[StringName] = [&"corte_volcanico"]
const ESCENARIO: Vector2 = Vector2(240, 160)
const Y_SUELO: float = 4.0
const FUEGO: Color = Color(1.6, 0.8, 0.45)

var _usuario: SpriteDino
var _objetivo: SpriteDino
## Centro de cada dino y hacia dónde ataca el usuario (1 = derecha).
var _yo: Vector2
var _rival: Vector2
var _dir: float = 1.0
var _sitios: Dictionary[SpriteDino, Vector2] = {}
var _tweens: Array[Tween] = []
var _detras: Array[CanvasItem] = []


func animar(id: StringName, usuario: SpriteDino, objetivo: SpriteDino) -> void:
	_usuario = usuario
	_objetivo = objetivo
	_yo = _centro(usuario)
	_rival = _centro(objetivo)
	_dir = signf(_rival.x - _yo.x)
	_sitios = {usuario: usuario.position, objetivo: objetivo.position}
	Sonido.efecto("ataque_" + id)
	await call("_" + id)
	for tween: Tween in _tweens:
		tween.kill()
	_tweens.clear()
	_fondo().position.y = 0.0
	for sprite: SpriteDino in _sitios:
		sprite.position = _sitios[sprite]
		sprite.modulate = Color.WHITE
	for pieza: Node in get_children() + _detras:
		pieza.queue_free()
	_detras.clear()


# ------------------------------------------------------------------ garras, colas y mordiscos

func _aranazo() -> void:
	_embestir(0.2, 0.1, 0.2)
	await _espera(0.08)
	await _tajos("tajo", 3, 12.0)


func _garrazo() -> void:
	_embestir(0.3, 0.12, 0.25)
	await _espera(0.1)
	_sacudir(_objetivo, 0.4)
	await _tajos("tajo", 4, 12.0, 0.05)


func _corte_volcanico() -> void:
	_embestir(0.15, 0.06, 0.1)
	var corte: Sprite2D = _pieza("tajo_lava", _rival + Vector2(randf_range(-12, 12), randf_range(-10, 10)))
	corte.flip_h = randf() < 0.5
	_saltan("lava", _rival, 4, 26.0)
	await _pasar_cuadros(corte, 0.16)


func _sables_de_historia() -> void:
	# Dos sables enormes caen en cruz.
	_embestir(0.25, 0.2, 0.3)
	for lado: float in [-1.0, 1.0]:
		var sable: Sprite2D = _pieza("sable", _rival + Vector2(lado * 26, -44))
		sable.flip_h = lado > 0.0
		_volar(sable, _rival + Vector2(-lado * 8, 6), 0.26)
	await _espera(0.26)
	_sacudir(_objetivo, 0.3)
	for lado: float in [-1.0, 1.0]:
		var corte: Sprite2D = _pieza("tajo_tierra", _rival)
		corte.flip_h = lado > 0.0
		_pasar_cuadros(corte, 0.22)
	await _espera(0.28)
	await _absorber()


func _guillotina() -> void:
	# La cuchilla sube, se detiene y cae sobre el rival.
	var arriba: float = maxf(16.0, _rival.y - 50.0)
	var hoja: Sprite2D = _pieza("cuchilla", Vector2(_rival.x, arriba - 34))
	_embestir(0.15, 0.3, 0.3)
	await _volar(hoja, Vector2(_rival.x, arriba), 0.35)
	_saltan("burbuja", _rival + Vector2(0, -30), 6, 20.0)
	await _espera(0.1)
	await _volar(hoja, _rival + Vector2(0, 12), 0.09)
	_terremoto(0.3)
	_estallar("explosion_agua", _rival + Vector2(0, 12))
	await _espera(0.35)


func _mordisco() -> void:
	await _morder("mandibula")


func _mordisco_pirico() -> void:
	_tenir(_usuario, FUEGO, 0.5)
	await _morder("mandibula_fuego")
	_saltan("fuego", _rival, 8, 36.0, -60.0)
	await _espera(0.3)


func _mordida_certera() -> void:
	# Primero apunta y luego no falla.
	var mira: Sprite2D = _pieza("mira", _rival + Vector2(-_dir * 34, -16))
	await _volar(mira, _rival + Vector2(_dir * 10, 8), 0.2)
	await _volar(mira, _rival, 0.14)
	await _parpadeo(mira, 2)
	await _morder("mandibula_tierra")
	await _absorber()


func _rompehuesos() -> void:
	# El oso se abalanza, muerde, aprieta y el hueso se parte entre sus colmillos.
	await _ir(_usuario, (_rival - _yo) * 0.42, 0.2)
	var dientes: Array[Sprite2D] = []
	for lado: float in [-1.0, 1.0]:
		var mandibula: Sprite2D = _pieza("mandibula_oso", _rival + Vector2(0, lado * 50))
		mandibula.flip_v = lado > 0.0
		dientes.append(mandibula)
	var femur: Sprite2D = _pieza("femur", _rival)
	await _espera(0.12)
	for apreton: int in 3:
		_cerrar_boca(dientes, 18.0 - apreton * 2.0, 0.07)
		await _espera(0.07)
		_terremoto(0.1)
		_sacudir(_objetivo, 0.12)
		await _espera(0.14)
		if apreton < 2:
			_cerrar_boca(dientes, 30.0 - apreton * 3.0, 0.07)
			await _espera(0.07)
	# ¡Crac!
	femur.visible = false
	_cerrar_boca(dientes, 11.0, 0.05)
	for lado: float in [-1.0, 1.0]:
		var mitad: Sprite2D = _pieza("femur_roto", _rival)
		mitad.flip_h = lado > 0.0
		mitad.create_tween().tween_property(mitad, "rotation", lado * 2.4, 0.4)
		_volar(mitad, _rival + Vector2(lado * 52, 26), 0.4, 30.0, true)
	_saltan("hueso", _rival, 9, 85.0, 200.0, 500.0)
	_terremoto(0.35)
	await _espera(0.4)
	for mandibula: Sprite2D in dientes:
		mandibula.visible = false
	_volver(0.25)
	await _absorber()


func _cerrar_boca(dientes: Array[Sprite2D], abertura: float, segundos: float) -> void:
	for i: int in dientes.size():
		_volar(dientes[i], _rival + Vector2(0, abertura * (i * 2 - 1)), segundos)


func _coletazo() -> void:
	await _barrer("barrido")


func _coletazo_marino() -> void:
	await _barrer("barrido_agua")
	_estallar("explosion_agua", _rival)
	_saltan("burbuja", _rival, 12, 70.0, 180.0)
	await _espera(0.35)


func _cuello_hoja() -> void:
	# Levanta el cuello y lo baja como una hoja afilada.
	await _ir(_usuario, Vector2(-_dir * 6, -10), 0.2)
	_embestir(0.35, 0.1, 0.3)
	await _espera(0.08)
	for i: int in 2:
		_pasar_cuadros(_pieza("barrido_hoja", _rival + Vector2(-_dir * (4 + i * 10), 0)), 0.18)
		await _espera(0.07)
	_sacudir(_objetivo, 0.3)
	_saltan("hoja", _rival, 9, 60.0, 60.0, 400.0)
	await _espera(0.35)


func _trompada() -> void:
	_embestir(0.4, 0.22, 0.25)
	# La trompa sale de la cabeza del mamut, se levanta y cae sobre el rival.
	var trompa: Sprite2D = _pieza("trompa", _yo)
	trompa.offset.x = _dir * 20
	trompa.rotation = _dir * 0.9
	var girar: Tween = _tween()
	girar.tween_property(trompa, "rotation", -_dir * 0.9, 0.16)
	girar.tween_property(trompa, "rotation", _dir * 0.35, 0.08)
	var seguir: Callable = func(_t: float) -> void:
		trompa.position = (_centro(_usuario) + Vector2(_dir * 26, -6)).round()
	_tween().tween_method(seguir, 0.0, 1.0, 0.5)
	await _espera(0.23)
	_golpe_seco()
	await _espera(0.25)


# ------------------------------------------------------------------ con el cuerpo

func _embestida() -> void:
	await _ir(_usuario, Vector2(-_dir * 10, 0), 0.16)
	_polvareda(_usuario)
	await _ir(_usuario, (_rival - _yo) * 0.6, 0.14)
	_golpe_seco()
	await _volver(0.25)


func _embestida_de_calor() -> void:
	_usuario.modulate = FUEGO
	await _subir("fuego", _usuario, 8, 0.3)
	for i: int in 5:
		var llama: Sprite2D = _pieza("fuego", _yo + (_rival - _yo) * 0.12 * i + Vector2(0, 14))
		_apagar(llama, 0.5)
	await _ir(_usuario, (_rival - _yo) * 0.62, 0.15)
	_estallar("explosion", _rival)
	_sacudir(_objetivo, 0.35)
	await _volver(0.3)


func _carga_pesada() -> void:
	# El mamut escarba el suelo, carga con los colmillos por delante y levanta al rival con ellos.
	var colmillos: Sprite2D = _pieza("colmillos", _yo)
	colmillos.visible = false   # solo se ven al embestir
	var cabeceo: Array[Vector2] = [Vector2.ZERO]   # lo cambian los tweens: por eso va en una lista
	var seguir: Callable = func(_t: float) -> void:
		colmillos.position = (_centro(_usuario) + Vector2(_dir * 46, 6) + cabeceo[0]).round()
	seguir.call(0.0)
	_tween().tween_method(seguir, 0.0, 1.0, 3.0)
	for i: int in 2:
		await _ir(_usuario, Vector2(-_dir * 8, 0), 0.12)
		_polvareda(_usuario)
		_terremoto(0.1)
		await _ir(_usuario, Vector2(-_dir * 3, 0), 0.08)
	await _ir(_usuario, Vector2(-_dir * 12, 2), 0.16)
	_polvareda(_usuario)
	colmillos.visible = true
	await _ir(_usuario, (_rival - _yo) * 0.5, 0.17)
	# Clava los colmillos y los alza.
	_terremoto(0.5)
	_estallar("explosion_polvo", _rival + Vector2(0, 10))
	colmillos.create_tween().tween_property(colmillos, "rotation", -_dir * 0.6, 0.12)
	create_tween().tween_method(func(y: float) -> void: cabeceo[0] = Vector2(0, y), 0.0, -14.0, 0.12)
	await _ir(_objetivo, Vector2(_dir * 8, -26), 0.14)
	_saltan("polvo", _rival + Vector2(0, 20), 8, 70.0, 60.0)
	await _espera(0.1)
	await _ir(_objetivo, Vector2.ZERO, 0.14)
	_terremoto(0.25)
	_polvareda(_objetivo)
	_apagar(colmillos, 0.12)
	await _espera(0.12)
	await _volver(0.3)


func _plancha_terrestre() -> void:
	# Salta y cae con todo su peso.
	await _ir(_usuario, (_rival - _yo) * 0.45 + Vector2(0, -60), 0.28)
	await _ir(_usuario, (_rival - _yo) * 0.72, 0.1)
	_terremoto(0.45)
	for lado: float in [-1.0, 1.0]:
		_volar(_pieza("polvo", _pies(_objetivo)), _pies(_objetivo) + Vector2(lado * 44, 0), 0.35)
	_saltan("polvo", _pies(_objetivo), 8, 70.0, 150.0)
	await _espera(0.25)
	await _volver(0.3)


func _forcejeo() -> void:
	for i: int in 3:
		await _ir(_usuario, (_rival - _yo) * (0.15 + i * 0.08), 0.07)
		await _ir(_usuario, (_rival - _yo) * 0.05, 0.07)
	_golpe_seco()
	await _volver(0.15)


func _abrazo_de_oso() -> void:
	await _ir(_usuario, (_rival - _yo) * 0.5, 0.2)
	var brazos: Array[Sprite2D] = []
	for lado: float in [-1.0, 1.0]:
		var brazo: Sprite2D = _pieza("zarpa", _rival + Vector2(lado * 66, 4))
		brazo.flip_h = lado > 0.0
		_volar(brazo, _rival + Vector2(lado * 38, 4), 0.2)
		brazos.append(brazo)
	await _espera(0.2)
	for apreton: int in 3:
		for brazo: Sprite2D in brazos:
			brazo.position.x += signf(_rival.x - brazo.position.x) * 4.0
		_sacudir(_objetivo, 0.1)
		await _espera(0.13)
	await _volver(0.2)


func _atadura() -> void:
	# Los tentáculos lo rodean de abajo arriba y aprietan.
	var lazos: Array[Sprite2D] = []
	for i: int in 3:
		var lazo: Sprite2D = _pieza("lazo", _rival + Vector2(_dir * -40, 18 - i * 15))
		_volar(lazo, _rival + Vector2(0, 18 - i * 15), 0.12)
		lazos.append(lazo)
		await _espera(0.13)
	for apreton: int in 2:
		for lazo: Sprite2D in lazos:
			lazo.scale.x = 0.82
		_sacudir(_objetivo, 0.1)
		await _espera(0.12)
		for lazo: Sprite2D in lazos:
			lazo.scale.x = 1.0
		await _espera(0.08)


func _octocontrol() -> void:
	# Ocho tentáculos se alzan a su alrededor.
	var brazos: Array[Sprite2D] = []
	for i: int in 8:
		var x: float = (i - 3.5) * 11.0
		var brazo: Sprite2D = _pieza("tentaculo", Vector2(_yo.x + x, _pies(_usuario).y + 24))
		brazo.flip_h = x > 0.0
		_volar(brazo, brazo.position - Vector2(0, 46 - absf(x) * 0.35), 0.2)
		brazos.append(brazo)
		await _espera(0.03)
	for paso: int in 8:
		for i: int in brazos.size():
			brazos[i].frame = (paso + i) % CUADROS["tentaculo"]
		await _espera(0.08)


func _meneo() -> void:
	for i: int in 4:
		var lado: float = 1.0 if i % 2 == 0 else -1.0
		var raya: Sprite2D = _pieza("meneo", _yo + Vector2(lado * 42, 0))
		raya.flip_h = lado < 0.0
		_apagar(raya, 0.25)
		await _ir(_usuario, Vector2(lado * 8, 0), 0.1)
	await _volver(0.08)


func _salto_agil() -> void:
	for i: int in 2:
		_polvareda(_usuario)
		await _ir(_usuario, Vector2(_dir * (12 - i * 12), -24 + i * 8), 0.13)
		await _ir(_usuario, Vector2(_dir * (18 - i * 18), 0), 0.11)
	_polvareda(_usuario)
	await _espera(0.1)


func _chapoteo() -> void:
	for i: int in 2:
		await _ir(_usuario, Vector2(0, -12), 0.1)
		await _ir(_usuario, Vector2.ZERO, 0.08)
		_saltan("burbuja", _pies(_usuario), 12, 80.0, 190.0)
		_estallar("explosion_agua", _pies(_usuario) + Vector2(0, 10))
		_rafaga("burbuja", 5, 0.3, 0.02, 14.0, 24.0)
		await _espera(0.2)


# ------------------------------------------------------------------ gritos

func _grito_dragon() -> void:
	await _rugir("aro")
	await _subir("fuego", _usuario, 8, 0.3)


func _rugido_del_oso() -> void:
	_terremoto(0.7)
	await _rugir("aro_tierra")
	_sacudir(_objetivo, 0.3)
	_saltan("polvo", _pies(_objetivo), 8, 60.0, 120.0)
	await _espera(0.3)


# ------------------------------------------------------------------ fuego

func _bola_de_fuego() -> void:
	var bola: Sprite2D = _pieza("bola", _boca())
	_animada(bola, 0.06)
	bola.scale = Vector2(0.5, 0.5)
	await _espera(0.14)
	bola.scale = Vector2.ONE
	await _espera(0.08)
	await _volar(bola, _rival, 0.28)
	bola.visible = false
	_sacudir(_objetivo, 0.3)
	await _estallar("explosion", _rival)


func _lanzallamas() -> void:
	_embestir(0.06, 0.1, 0.6)
	await _rafaga("fuego", 22, 0.3, 0.028, 12.0)
	_saltan("fuego", _rival, 8, 30.0, -70.0)
	await _espera(0.25)


func _explosion_de_almas() -> void:
	# Las almas rodean al rival, se juntan y estallan.
	var noche: ColorRect = _velo(Color(0.1, 0.02, 0.2, 0.55))
	var almas: Array[Sprite2D] = []
	for i: int in 7:
		var alma: Sprite2D = _pieza("alma", _boca())
		alma.flip_h = false
		_animada(alma, 0.1)
		almas.append(alma)
	var girar: Callable = func(t: float) -> void:
		for i: int in almas.size():
			var angulo: float = i * TAU / almas.size() + t * 5.0
			var radio: float = 40.0 * (1.0 if t < 0.7 else (1.0 - t) / 0.3)
			var sitio: Vector2 = _rival + Vector2(cos(angulo), sin(angulo) * 0.7) * radio
			almas[i].position = almas[i].position.lerp(sitio, minf(1.0, t * 3.0)).round()
	var vuelta: Tween = _tween()
	vuelta.tween_method(girar, 0.0, 1.0, 0.85)
	await vuelta.finished
	for alma: Sprite2D in almas:
		alma.visible = false
	_terremoto(0.4)
	_saltan("alma", _rival, 8, 90.0)
	_estallar("explosion", _rival)
	await _espera(0.1)
	await _estallar("explosion_alma", _rival)
	noche.visible = false


func _fragua_viva() -> void:
	# El cuerpo se enciende como una fragua y suelta lava fundida.
	_usuario.modulate = FUEGO
	for i: int in 12:
		var brasa: Sprite2D = _pieza("lava", _yo + Vector2.from_angle(i * 2.4) * 46.0)
		_volar(brasa, _yo, 0.28, 0.0, true)
		await _espera(0.03)
	await _espera(0.15)
	_embestir(0.12, 0.06, 0.4)
	await _rafaga("bola", 9, 0.2, 0.035, 8.0)
	_terremoto(0.5)
	var lava: Sprite2D = _pieza("columna_lava", Vector2(_rival.x, _pies(_objetivo).y - 40))
	await _pasar_cuadros(lava, 0.3)
	await _estallar("explosion", _rival)


# ------------------------------------------------------------------ agua

func _geiser() -> void:
	_terremoto(0.2)
	_saltan("burbuja", _pies(_objetivo), 6, 30.0)
	await _espera(0.2)
	var chorro: Sprite2D = _pieza("columna", Vector2(_rival.x, _pies(_objetivo).y - 40))
	var sube: Tween = _tween()
	sube.tween_property(_objetivo, "position:y", _sitios[_objetivo].y - 10.0, 0.12)
	_saltan("burbuja", _rival - Vector2(0, 30), 16, 80.0, 200.0)
	await _pasar_cuadros(chorro, 0.24)
	for i: int in 4:
		chorro.frame = 2 + i % 2
		await _espera(0.07)


func _agua_control() -> void:
	# Las esferas obedecen: salen, giran en fila alrededor del rival y caen a la vez.
	var esferas: Array[Sprite2D] = []
	for i: int in 5:
		esferas.append(_pieza("esfera", _yo))
	var mover: Callable = func(t: float) -> void:
		for i: int in esferas.size():
			var angulo: float = -PI / 2 + i * TAU / 5.0 + t * 6.0
			var sitio: Vector2 = _rival + Vector2(cos(angulo) * 42.0, sin(angulo) * 20.0)
			esferas[i].position = _yo.lerp(sitio, clampf(t * 2.6 - i * 0.12, 0.0, 1.0)).round()
	var giro: Tween = _tween()
	giro.tween_method(mover, 0.0, 1.0, 0.8)
	await giro.finished
	for esfera: Sprite2D in esferas:
		_volar(esfera, _rival, 0.1, 0.0, true)
	await _espera(0.1)
	_saltan("burbuja", _rival, 12, 70.0, 160.0)
	await _estallar("explosion_agua", _rival)


func _pulsochorro() -> void:
	# Tres pulsos de agua a presión.
	for pulso: int in 3:
		_embestir(-0.05, 0.04, 0.12)
		_rafaga("chorro", 7, 0.2, 0.014, 2.0)
		await _espera(0.26)
		_estallar("explosion_agua", _rival)
		_sacudir(_objetivo, 0.12)
	await _espera(0.2)


func _tintazo() -> void:
	# Un chorro de tinta seguido que le cubre la cara.
	_tenir(_usuario, Color(0.7, 0.6, 0.9), 0.4)
	await _ir(_usuario, Vector2(-_dir * 7, 0), 0.2)
	_ir(_usuario, Vector2(_dir * 5, 0), 0.08)
	_rafaga("tinta", 34, 0.2, 0.016, 3.0)
	await _espera(0.22)
	var mancha: Sprite2D = _pieza("mancha", _rival + Vector2(0, 2))
	mancha.scale = Vector2(0.5, 0.5)
	_estallar("explosion_tinta", _rival)
	_tenir(_objetivo, Color(0.35, 0.28, 0.5), 1.4)
	_sacudir(_objetivo, 0.5)
	await _espera(0.16)
	mancha.scale = Vector2.ONE
	await _espera(0.3)
	_saltan("tinta", _rival, 7, 70.0, 220.0)
	for cuadro: int in [1, 2]:
		mancha.frame = cuadro
		await _espera(0.18)
	_apagar(mancha, 0.25)
	await _volver(0.25)


func _tsunami() -> void:
	var ola: Sprite2D = _pieza("ola", Vector2(120 - _dir * 170, 82))
	_animada(ola, 0.09)
	_terremoto(0.9)
	await _volar(ola, Vector2(_rival.x - _dir * 20, 70), 0.6)
	_sacudir(_objetivo, 0.4)
	_saltan("burbuja", _rival, 18, 90.0, 180.0)
	await _volar(ola, Vector2(120 + _dir * 170, 78), 0.35)


# ------------------------------------------------------------------ planta

func _hojas_vibrantes() -> void:
	for i: int in 12:
		var hoja: Sprite2D = _pieza("hoja", _boca())
		var fin: Vector2 = _rival + Vector2(randf_range(-14, 14), randf_range(-16, 16))
		var vibrar: Callable = func(t: float) -> void:
			hoja.position = (_boca().lerp(fin, t) + Vector2(0, sin(t * 34.0 + i) * 5.0)).round()
			hoja.flip_v = int(t * 20.0) % 2 == 0
		var tween: Tween = _tween()
		tween.tween_method(vibrar, 0.0, 1.0, 0.42)
		tween.tween_callback(hoja.hide)
		await _espera(0.045)
	_sacudir(_objetivo, 0.35)
	await _espera(0.4)


func _golpe_otonal() -> void:
	# Un remolino de hojas secas lo envuelve antes del golpe.
	var hojas: Array[Sprite2D] = []
	for i: int in 14:
		hojas.append(_pieza("hoja_otono", _yo))
	var girar: Callable = func(t: float) -> void:
		for i: int in hojas.size():
			var angulo: float = i * 2.4 + t * 11.0
			var alto: float = 26.0 - fmod(i * 11.0 + t * 60.0, 56.0)
			hojas[i].position = (_yo.lerp(_rival, minf(1.0, t * 2.2)) + Vector2(cos(angulo) * 34.0, alto)).round()
			hojas[i].flip_h = sin(angulo) > 0.0
			hojas[i].z_index = 0 if sin(angulo) > 0.0 else -1
	var giro: Tween = _tween()
	giro.tween_method(girar, 0.0, 1.0, 0.75)
	await giro.finished
	for hoja: Sprite2D in hojas:
		hoja.visible = false
	_embestir(0.4, 0.1, 0.25)
	await _espera(0.09)
	_golpe_seco()
	_saltan("hoja_otono", _rival, 12, 70.0, 60.0, 300.0)
	await _espera(0.4)


func _llamado_aurora() -> void:
	# Se hace de noche, aparece la aurora y sus luces caen sobre el rival.
	var noche: ColorRect = _velo(Color(0.02, 0.06, 0.2, 0.6))
	var luces: Sprite2D = _pieza("aurora", Vector2(120, 32))
	_al_fondo(luces)
	luces.modulate.a = 0.0
	_animada(luces, 0.14)
	var sale: Tween = _tween()
	sale.tween_property(luces, "modulate:a", 1.0, 0.3)
	await _espera(0.45)
	for i: int in 12:
		var luz: Sprite2D = _pieza("brillo", Vector2(_rival.x + randf_range(-40, 40), 12))
		luz.modulate = [Color("#6CF0B4"), Color("#58C8F8"), Color("#E090F0")][i % 3]
		_animada(luz, 0.06)
		_volar(luz, _rival + Vector2(randf_range(-18, 18), randf_range(-14, 14)), 0.26, 0.0, true)
		await _espera(0.04)
	_sacudir(_objetivo, 0.3)
	await _espera(0.3)
	noche.visible = false


func _fotosintesis() -> void:
	for x: float in [-24.0, 0.0, 24.0]:
		var rayo: Sprite2D = _pieza("rayo", Vector2(_yo.x + x, 62))
		_parpadeo(rayo, 5)
		await _espera(0.1)
	_tenir(_usuario, Color(1.15, 1.5, 0.9), 0.7)
	await _subir("brillo", _usuario, 12, 0.7)


func _placas_vitales() -> void:
	_embestir(0.06, 0.1, 0.4)
	await _rafaga("placa", 7, 0.26, 0.07, 14.0, 22.0, 9.0)
	_sacudir(_objetivo, 0.25)
	await _absorber()


# ------------------------------------------------------------------ movimientos comunes

func _fondo() -> Control:
	return get_parent().get_node("Fondo")


## Tween que mueve a los dinos o el escenario: se corta al acabar la animación.
func _tween() -> Tween:
	var tween: Tween = create_tween()
	_tweens.append(tween)
	return tween


func _centro(sprite: SpriteDino) -> Vector2:
	var alto: float = sprite.especie.sprite_frente.get_height() if sprite.especie.sprite_frente != null else 60.0
	return (sprite.position + Vector2(sprite.size.x / 2.0, sprite.size.y - alto / 2.0)).round()


func _pies(sprite: SpriteDino) -> Vector2:
	return sprite.position + Vector2(sprite.size.x / 2.0, sprite.size.y - Y_SUELO)


func _boca() -> Vector2:
	return _yo + Vector2(_dir * 22.0, -12.0)


func _pieza(nombre: String, sitio: Vector2) -> Sprite2D:
	var pieza: Sprite2D = Sprite2D.new()
	pieza.texture = load(RUTA % nombre)
	pieza.hframes = CUADROS.get(nombre, 1)
	pieza.flip_h = _dir < 0.0
	pieza.position = sitio.round()
	add_child(pieza)
	return pieza


func _espera(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


func _pasar_cuadros(pieza: Sprite2D, segundos: float) -> void:
	var tween: Tween = pieza.create_tween()
	for i: int in pieza.hframes:
		tween.tween_callback(pieza.set_frame.bind(i))
		tween.tween_interval(segundos / pieza.hframes)
	if pieza.texture.get_height() < 80:   # las columnas se quedan
		tween.tween_callback(pieza.hide)
	await tween.finished


## Repite sus cuadros hasta que termina la animación.
func _animada(pieza: Sprite2D, segundos: float) -> void:
	var tween: Tween = pieza.create_tween().set_loops()
	tween.tween_interval(segundos)
	tween.tween_callback(func() -> void: pieza.frame = (pieza.frame + 1) % pieza.hframes)


func _volar(pieza: Sprite2D, hasta: Vector2, segundos: float, altura: float = 0.0, se_esconde: bool = false) -> void:
	var desde: Vector2 = pieza.position
	var mover: Callable = func(t: float) -> void:
		pieza.position = (desde.lerp(hasta, t) - Vector2(0, sin(t * PI) * altura)).round()
	var tween: Tween = pieza.create_tween()
	tween.tween_method(mover, 0.0, 1.0, segundos)
	if se_esconde:
		tween.tween_callback(pieza.hide)
	await tween.finished


func _apagar(pieza: Sprite2D, segundos: float) -> void:
	var tween: Tween = pieza.create_tween()
	tween.tween_property(pieza, "modulate:a", 0.0, segundos)


func _parpadeo(pieza: Sprite2D, veces: int) -> void:
	var tween: Tween = pieza.create_tween()
	for i: int in veces:
		tween.tween_callback(pieza.hide)
		tween.tween_interval(0.06)
		tween.tween_callback(pieza.show)
		tween.tween_interval(0.08)
	await tween.finished


## Piezas una tras otra desde el usuario hasta el rival.
func _rafaga(nombre: String, cuantas: int, segundos: float, cada: float, ancho: float, altura: float = 0.0, giro: float = 0.0) -> void:
	for i: int in cuantas:
		var pieza: Sprite2D = _pieza(nombre, _boca())
		pieza.frame = i % pieza.hframes
		if giro != 0.0:
			pieza.create_tween().tween_property(pieza, "rotation", giro * _dir, segundos)
		_volar(pieza, _rival + Vector2(randf_range(-ancho, ancho), randf_range(-ancho, ancho)), segundos, altura, true)
		await _espera(cada)
	await _espera(segundos)


## Piezas que saltan en todas direcciones.
func _saltan(nombre: String, centro: Vector2, cuantas: int, velocidad: float, gravedad: float = 0.0, giro: float = 0.0) -> void:
	for i: int in cuantas:
		var pieza: Sprite2D = _pieza(nombre, centro)
		pieza.frame = i % pieza.hframes
		var impulso: Vector2 = Vector2.from_angle(i * TAU / cuantas + randf_range(-0.3, 0.3)) * velocidad * randf_range(0.7, 1.2)
		impulso.y -= gravedad * 0.25
		var mover: Callable = func(t: float) -> void:
			pieza.position = (centro + impulso * t + Vector2(0, gravedad * t * t / 2.0)).round()
			pieza.rotation_degrees = snappedf(giro * t, 45.0)
		var tween: Tween = pieza.create_tween()
		tween.tween_method(mover, 0.0, 0.5, 0.5)
		tween.tween_callback(pieza.hide)


func _subir(nombre: String, sprite: SpriteDino, cuantas: int, segundos: float) -> void:
	for i: int in cuantas:
		var pieza: Sprite2D = _pieza(nombre, _pies(sprite) + Vector2(randf_range(-28, 28), 0))
		pieza.frame = i % pieza.hframes
		_volar(pieza, pieza.position - Vector2(0, randf_range(34, 56)), 0.4, 0.0, true)
		await _espera(segundos / cuantas)
	await _espera(0.2)


func _estallar(nombre: String, sitio: Vector2) -> void:
	await _pasar_cuadros(_pieza(nombre, sitio), 0.3)


## Lleva al dino a `delta` píxeles de su sitio.
func _ir(sprite: SpriteDino, delta: Vector2, segundos: float) -> void:
	var tween: Tween = _tween()
	tween.tween_property(sprite, "position", (_sitios[sprite] + delta).round(), segundos)
	await tween.finished


func _volver(segundos: float) -> void:
	await _ir(_usuario, Vector2.ZERO, segundos)


## Avanza una parte del camino hacia el rival y vuelve.
func _embestir(parte: float, ida: float, vuelta: float) -> void:
	var tween: Tween = _tween()
	tween.tween_property(_usuario, "position", _sitios[_usuario] + (_rival - _yo) * parte, ida)
	tween.tween_property(_usuario, "position", _sitios[_usuario], vuelta)


func _sacudir(sprite: SpriteDino, segundos: float) -> void:
	var tween: Tween = _tween()
	for i: int in int(segundos / 0.04):
		tween.tween_callback(func() -> void: sprite.position.x = _sitios[sprite].x + (2.0 if i % 2 == 0 else -2.0))
		tween.tween_interval(0.04)
	tween.tween_callback(func() -> void: sprite.position.x = _sitios[sprite].x)


## Tiembla todo el escenario (hacia arriba: abajo lo tapa el texto).
func _terremoto(segundos: float) -> void:
	var fondo: Control = _fondo()
	var tween: Tween = _tween()
	for i: int in int(segundos / 0.05):
		tween.tween_property(fondo, "position:y", -3.0 if i % 2 == 0 else 0.0, 0.0)
		tween.tween_interval(0.05)
	tween.tween_property(fondo, "position:y", 0.0, 0.0)


func _tenir(sprite: SpriteDino, color: Color, segundos: float) -> void:
	var tween: Tween = _tween()
	tween.tween_property(sprite, "modulate", color, segundos * 0.4)
	tween.tween_property(sprite, "modulate", Color.WHITE, segundos * 0.6)


func _velo(color: Color) -> ColorRect:
	var velo: ColorRect = ColorRect.new()
	velo.color = color
	velo.size = ESCENARIO
	add_child(velo)
	_al_fondo(velo)
	return velo


## Detrás de los dinos, pegado al paisaje.
func _al_fondo(pieza: CanvasItem) -> void:
	pieza.reparent(_fondo(), false)
	_detras.append(pieza)


func _tajos(nombre: String, cuantos: int, separacion: float, cada: float = 0.06) -> void:
	for i: int in cuantos:
		_pasar_cuadros(_pieza(nombre, _rival + Vector2((i - (cuantos - 1) / 2.0) * separacion, 0)), 0.2)
		await _espera(cada)
	await _espera(0.2)


func _morder(nombre: String) -> void:
	_embestir(0.35, 0.2, 0.3)
	var dientes: Array[Sprite2D] = []
	for lado: float in [-1.0, 1.0]:
		var mandibula: Sprite2D = _pieza(nombre, _rival + Vector2(0, lado * 40))
		mandibula.flip_v = lado > 0.0
		dientes.append(mandibula)
		_volar(mandibula, _rival + Vector2(0, lado * 30), 0.16)
	await _espera(0.18)
	for mandibula: Sprite2D in dientes:
		_volar(mandibula, _rival + Vector2(0, signf(mandibula.position.y - _rival.y) * 10), 0.06)
	await _espera(0.06)
	_sacudir(_objetivo, 0.25)
	await _espera(0.25)
	for mandibula: Sprite2D in dientes:
		mandibula.visible = false


func _barrer(nombre: String) -> void:
	await _ir(_usuario, Vector2(-_dir * 8, 0), 0.12)
	_embestir(0.3, 0.1, 0.25)
	await _espera(0.06)
	await _pasar_cuadros(_pieza(nombre, _rival + Vector2(-_dir * 8, 0)), 0.2)
	_sacudir(_objetivo, 0.25)
	await _espera(0.12)


func _golpe_seco() -> void:
	_sacudir(_objetivo, 0.3)
	_estallar("explosion_polvo", _rival + Vector2(-_dir * 8, 0))


func _polvareda(sprite: SpriteDino) -> void:
	for lado: float in [-1.0, 1.0]:
		var polvo: Sprite2D = _pieza("polvo", _pies(sprite) + Vector2(lado * 16, 0))
		_volar(polvo, polvo.position + Vector2(lado * 14, -2), 0.25)
		_pasar_cuadros(polvo, 0.25)


func _rugir(aro: String) -> void:
	Sonido.grito(_usuario.especie.id)
	_sacudir(_usuario, 0.6)
	for i: int in 4:
		var onda: Sprite2D = _pieza(aro, _boca())
		_volar(onda, _rival, 0.5)
		_pasar_cuadros(onda, 0.5)
		await _espera(0.13)
	await _espera(0.4)


## La vida robada vuelve al usuario.
func _absorber() -> void:
	for pieza: Node in get_children():
		pieza.queue_free()
	for i: int in 7:
		var gota: Sprite2D = _pieza("brillo", _rival + Vector2(randf_range(-16, 16), randf_range(-16, 16)))
		gota.frame = 1
		gota.modulate = Color("#7CF07C")
		_volar(gota, _yo, 0.32, 14.0, true)
		await _espera(0.04)
	await _espera(0.3)
