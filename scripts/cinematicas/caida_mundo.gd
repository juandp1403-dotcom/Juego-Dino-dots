class_name CaidaMundo
extends EscenaViva
## Las tres escenas del final malo antes del prado destrozado: la derrota en la cima, el mundo en
## llamas y la aldea arrasada. Usan los mismos paisajes de la cinemática inicial, ahora en ruinas.

enum Parte { DERROTA, MUNDO, ALDEA }

const CAPAS: Array[Array] = [
	["intro_6_lejos", "intro_6_cerca"], ["intro_1_lejos", "intro_1_cerca"], ["intro_2_lejos", "intro_2_cerca"],
]
const SEGUNDOS: Array[float] = [7.6, 8.4, 8.4]
const CIELO_EN_LLAMAS: Color = Color(0.66, 0.32, 0.34)
const SUELO_EN_LLAMAS: Color = Color(0.74, 0.5, 0.44)
const GENTE: Color = Color(1.0, 0.76, 0.68)
const OJOS: Color = Color("#FF3A2A")

var _parte: Parte


func _init(parte: Parte) -> void:
	_parte = parte
	super(CAPAS[parte])


func _ready() -> void:
	match _parte:
		Parte.DERROTA:
			_derrota()
		Parte.MUNDO:
			_mundo()
		Parte.ALDEA:
			_aldea()


# ------------------------------------------------------------------ 1. la derrota

## Sekita, montado en Mamuthus, tiene a las dos bestias. Cae el último dino, y después el jugador.
func _derrota() -> void:
	var lejos: Sprite2D = capas[0]
	var cerca: Sprite2D = capas[1]
	var mamut: DinoVivo = _bestia(cerca, "mamuthus", Vector2(62, 99), true, [Vector2(38, 24), Vector2(26, 24)])
	var sable: DinoVivo = _bestia(cerca, "saberbeast", Vector2(212, 101), false, [Vector2(21, 19), Vector2(11, 18)])
	var sekita: Sprite2D = _jinete(mamut)
	_ceniza()
	for x: float in [92.0, 180.0, 106.0, 166.0, 120.0, 152.0, 136.0]:   # la última roca firme, sobre la lava
		_objeto(cerca, "roca_grande", Vector2(x, 119 + absf(x - 136.0) / 12.0)).modulate = Color(0.62, 0.46, 0.56)
	var jugador: Sprite2D = _persona(cerca, EstadoJuego.personaje, Vector2(156, 108), IZQUIERDA)
	var dino: DinoVivo = null
	if not EstadoJuego.equipo.is_empty():
		dino = _con_sombra(cerca, DinoVivo.new(EstadoJuego.equipo[0].especie.sprite_frente, Vector2(122, 109)))
		dino.ajustar(Vector2(44, 40))
		dino.respira = 3.0
	# Las bestias rugen a la vez: el dino se tambalea y cae.
	_en(0.9, func() -> void:
		Sonido.grito(&"saberbeast")
		_rugido(cerca, mamut.punto(22, 40), "aro")
		_rugido(cerca, sable.punto(12, 30), "aro")
		_temblar(1.0, 2.0))
	_en(1.9, func() -> void:
		Sonido.efecto(&"golpe_fuerte")
		_destello(Color("#FFB0A0"), 0.4)
		if dino != null:
			_caer(dino)
		_saltar(jugador, jugador.position + Vector2(6, 0), 4.0, 0.25))
	# Corre hacia él, y Sekita se ríe.
	_en(2.8, func() -> void: _andar(jugador, Vector2(148, 108), 0.5, IZQUIERDA))
	for i: int in 4:
		_en(3.5 + i * 0.3, _saltar.bind(sekita, sekita.position, 3.0, 0.22))
	# La lava estalla y un rayo lo lanza de la cima.
	_en(4.9, func() -> void:
		Sonido.suceso(&"temblor", 2.4)
		_fuente_de_lava(cerca)
		_temblar(2.4, 2.0))
	_en(5.7, func() -> void:
		_rayo(lejos, 140.0)
		jugador.frame = ABAJO * 3
		jugador.offset = Vector2(-12, -16)
		jugador.position.y -= 16.0
		_cambiar(jugador, "rotation", TAU * 1.25, 1.2)
		_saltar(jugador, Vector2(146, 150), 62.0, 1.2))
	_en(7.3, func() -> void: _destello(Color.WHITE, 0.8))


func _caer(dino: DinoVivo) -> void:
	Sonido.grito(EstadoJuego.equipo[0].especie.id, true)
	dino.respira = 0.0
	dino.cuello = 0.0
	_cambiar(dino, "agacha", dino.texture.get_height() * 0.55, 0.7)
	_cambiar(dino, "modulate", Color(0.45, 0.42, 0.5), 0.9)


# ------------------------------------------------------------------ 2. el mundo en llamas

## El mismo prado feliz del comienzo de la historia. Todos huyen del volcán.
func _mundo() -> void:
	var lejos: Sprite2D = capas[0]
	var cerca: Sprite2D = capas[1]
	lejos.self_modulate = CIELO_EN_LLAMAS
	cerca.self_modulate = SUELO_EN_LLAMAS
	_crater(lejos, Vector2(52, 25))
	for i: int in 9:
		_en(i * 0.9, func() -> void: _brasas(lejos, Vector2(52, 25)))
	for i: int in 6:
		_volador(lejos, Vector2(40 - i * 9, 20 + (i * 7) % 18), 260.0, 4.5).modulate = Color(0.5, 0.3, 0.3)
	_temblar(8.0, 1.0)
	Sonido.suceso(&"temblor", 8.0)
	for fuego: Vector2 in [Vector2(112, 80), Vector2(232, 82), Vector2(30, 84)]:
		_incendio(cerca, fuego)
	# Lejos…
	for datos: Array in [["brontopress", 90.0, 75.0, 0.2, 7.0], ["estegostrius", 20.0, 72.0, 0.6, 5.0], ["brontopress", -20.0, 78.0, 2.0, 6.0]]:
		var lejano: DinoVivo = _lejano(cerca, datos[0], Vector2(datos[1], datos[2]), true)
		lejano.modulate = GENTE
		_en(datos[3], _huir.bind(cerca, lejano, datos[4]))
	# …y cerca: los mismos dinos, en estampida.
	for datos: Array in [["parasiphon", 106.0, 0.7, 2.6], ["trice", 109.0, 2.0, 3.4], ["veloraz", 111.0, 4.3, 1.7], ["estegostrius", 108.0, 5.4, 2.8]]:
		_en(datos[2], func() -> void:
			var dino: DinoVivo = _dino(cerca, datos[0], Vector2(-50, datos[1]), true)
			dino.modulate = GENTE
			_huir(cerca, dino, datos[3]))
	_en(1.0, func() -> void: Sonido.grito(&"parasiphon"))
	_en(3.0, func() -> void: Sonido.grito(&"trice"))
	# Un neandertal tropieza; otro vuelve a levantarlo.
	var caido: Sprite2D = _corredor(cerca, "lucia", Vector2(-14, 103))
	var amigo: Sprite2D = _corredor(cerca, "kelvin", Vector2(-40, 106))
	_en(2.4, func() -> void: _andar(caido, Vector2(150, 103), 1.8))
	_en(2.4, func() -> void: _andar(amigo, Vector2(190, 106), 2.2, IZQUIERDA))
	_en(4.25, func() -> void: _tumbar(cerca, caido, Vector2(162, 104), 6.0))
	_en(4.9, func() -> void: _andar(amigo, Vector2(176, 106), 0.4, IZQUIERDA))
	_en(5.6, func() -> void:
		_levantar(caido, 104.0)
		_andar(caido, Vector2(310, 104), 1.8)
		_andar(amigo, Vector2(330, 106), 1.8))
	for i: int in 6:
		_en(1.3 + i * 0.95, _meteorito.bind(cerca, [Vector2(196, 98), Vector2(84, 94), Vector2(236, 102), Vector2(122, 98), Vector2(60, 102), Vector2(216, 96)][i]))
	# El último cae encima de la cámara.
	_en(7.7, func() -> void:
		Sonido.efecto(&"ataque_geiser")
		for lado: int in [-1, 0, 1]:
			_estallar(cerca, "explosion", Vector2(160 + lado * 46, 70), 0.6)
		_destello(Color("#FFD890"), 1.0))


func _huir(capa: Sprite2D, dino: DinoVivo, segundos: float) -> void:
	_caminar(dino, 350.0, segundos)
	dino.pasos = 5.0
	_polvo_al_correr(capa, dino, segundos, -dino.texture.get_width() * 0.4)


# ------------------------------------------------------------------ 3. la aldea arrasada

## El campamento de la fogata. Primero tiembla el suelo; después llega Sekita con las bestias.
func _aldea() -> void:
	var lejos: Sprite2D = capas[0]
	var cerca: Sprite2D = capas[1]
	lejos.self_modulate = Color(1.15, 0.5, 0.5)
	cerca.self_modulate = Color(1.25, 0.72, 0.62)
	_ceniza()
	var fogata: Vector2 = Vector2(136, 103)
	_objeto(cerca, "fogata", fogata)
	_fuego(cerca, fogata - Vector2(0, 8))
	var gente: Array[Sprite2D] = []
	for datos: Array in [["josefina", Vector2(100, 93)], ["arthur", Vector2(176, 98)], ["steller", Vector2(128, 89)], ["mujer" if EstadoJuego.personaje == "hombre" else "hombre", Vector2(108, 107)]]:
		gente.append(_corredor(cerca, datos[0], datos[1]))
		gente[-1].frame = DERECHA * 3
	for i: int in 3:   # pisadas que se acercan
		_en(0.5 + i * 0.6, func() -> void:
			Sonido.efecto(&"ataque_plancha_terrestre")
			_temblar(0.2, 2.0)
			for persona: Sprite2D in gente:
				_saltar(persona, persona.position, 2.0 + i, 0.18))
	# SaberBeast cae de un salto sobre la tienda.
	_en(2.2, func() -> void:
		Sonido.grito(&"saberbeast")
		var sable: DinoVivo = _bestia(cerca, "saberbeast", Vector2(330, 60), false, [Vector2(21, 19), Vector2(11, 18)])
		_saltar(sable, Vector2(232, 108), 36.0, 0.6).tween_callback(func() -> void:
			_golpe(cerca, Vector2(232, 106))
			_incendio(cerca, Vector2(250, 92))))
	_en(2.7, func() -> void:
		for i: int in [2, 3]:
			_andar(gente[i], Vector2(-30, gente[i].position.y), 2.2 + i * 0.2)
		_andar(gente[0], Vector2(80, 93), 0.7)
		_andar(gente[1], Vector2(92, 98), 1.3))
	# Josefina se cae, y Arthur se detiene a levantarla.
	_en(3.45, func() -> void: _tumbar(cerca, gente[0], Vector2(72, 99), 6.0))
	_en(4.6, func() -> void:
		_levantar(gente[0], 98.0)
		_andar(gente[0], Vector2(-30, 98), 1.3)
		_andar(gente[1], Vector2(-16, 98), 1.4))
	# Mamuthus aplasta la fogata, con Sekita encima.
	_en(3.6, func() -> void:
		var mamut: DinoVivo = _bestia(cerca, "mamuthus", Vector2(340, 112), false, [Vector2(38, 24), Vector2(26, 24)])
		_jinete(mamut)
		_caminar(mamut, 136.0, 2.6)
		for i: int in 5:
			_en(0.3 + i * 0.5, func() -> void:
				Sonido.efecto(&"ataque_plancha_terrestre")
				_polvo(cerca, mamut.position)
				_temblar(0.15, 2.0))
		_en(2.7, func() -> void:
			Sonido.grito(&"mamuthus")
			_rugido(cerca, mamut.punto(22, 40), "aro")
			_golpe(cerca, Vector2(120, 106))))
	for i: int in 3:
		_en(4.0 + i * 0.8, _incendio.bind(cerca, [Vector2(38, 92), Vector2(84, 80), Vector2(180, 82)][i]))
	_en(7.0, _rayo.bind(lejos, 120.0))


# ------------------------------------------------------------------ piezas

## Una bestia en poder de Sekita: oscura y con los ojos rojos.
func _bestia(capa: Sprite2D, id: String, pies: Vector2, a_la_derecha: bool, ojos: Array[Vector2]) -> DinoVivo:
	var bestia: DinoVivo = _dino(capa, id, pies, a_la_derecha)
	bestia.modulate = Color(0.82, 0.62, 0.66)
	bestia.respira = 0.0   # los ojos no se mueven de su sitio
	bestia.cuello = 0.0
	for ojo: Vector2 in ojos:
		var brillo: ColorRect = ColorRect.new()
		brillo.color = OJOS * 1.6
		brillo.size = Vector2(3, 2)
		brillo.position = ojo + bestia.offset
		bestia.add_child(brillo)
	return bestia


## Sekita, montado en Mamuthus.
func _jinete(mamut: DinoVivo) -> Sprite2D:
	var sekita: Sprite2D = Sprite2D.new()
	sekita.texture = load(RUTA_PERSONA % "sekita")
	sekita.hframes = 3
	sekita.vframes = 4
	sekita.frame = IZQUIERDA * 3   # el mamut, reflejado o no, mira hacia el mismo lado que él
	sekita.position = Vector2(10, -74)
	mamut.add_child(sekita)
	mamut.move_child(sekita, 0)
	sekita.show_behind_parent = true
	return sekita


func _corredor(capa: Sprite2D, nombre: String, pies: Vector2) -> Sprite2D:
	var persona: Sprite2D = _persona(capa, nombre, pies, DERECHA)
	persona.modulate = GENTE
	return persona


func _incendio(capa: Sprite2D, sitio: Vector2) -> void:
	for lengua: Vector2 in [Vector2(0, -15), Vector2(-7, -8), Vector2(7, -8), Vector2(0, -6)]:
		var llama: Llama = Llama.new()
		llama.texture = load("res://assets/sprites/mapas/efectos/llama.png")
		llama.hframes = 4
		llama.position = sitio + lengua
		capa.add_child(llama)
	_fuego(capa, sitio - Vector2(0, 14))


## Una roca ardiendo que cae del cielo y deja un incendio.
func _meteorito(capa: Sprite2D, sitio: Vector2) -> void:
	var roca: Llama = Llama.new()
	roca.texture = load(RUTA_EFECTO % "bola")
	roca.hframes = 2
	roca.position = sitio + Vector2(-90, -130)
	roca.rotation = -0.6
	capa.add_child(roca)
	_fuego(roca, Vector2.ZERO)
	var caida: Tween = roca.create_tween()
	caida.tween_property(roca, "position", sitio, 0.7)
	caida.tween_callback(func() -> void:
		_golpe(capa, sitio)
		_incendio(capa, sitio)
		roca.queue_free())


func _golpe(capa: Sprite2D, sitio: Vector2) -> void:
	Sonido.efecto(&"ataque_geiser")
	_estallar(capa, "explosion", sitio - Vector2(0, 10), 0.45)
	_brasas(capa, sitio)
	_polvo(capa, sitio)
	_temblar(0.3, 3.0)
