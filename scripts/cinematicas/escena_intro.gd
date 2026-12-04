class_name EscenaIntro
extends EscenarioIntro
## El guion de las 6 escenas de la cinemática inicial: qué hace cada dino y cada persona, y cuándo.

const DRACOBEAST: Texture2D = preload("res://assets/sprites/mapas/efectos/dracobeast.png")
const CRATERES: Array[Vector2] = [Vector2(69, 31), Vector2(233, 31)]
const NOCHE: Color = Color(0.5, 0.56, 0.86)
const JUNTO_AL_FUEGO: Color = Color(1.0, 0.86, 0.72)
const SILUETA: Color = Color(0.09, 0.06, 0.12)
const COLOR_CUERDA: Color = Color("#E4C484")
const COLOR_CONTORNO: Color = Color("#221C10")

## Cada cuerda: {"persona", "dino", "y" (altura a la que lo ata), "largo" (0 = en la mano, 1 = atada), "sitio"}.
var _cuerdas: Array[Dictionary] = []
var _dibujo_cuerdas: Node2D
## Al tirar, el dino arrastra a quienes lo sujetan desde este punto.
var _centro_tiron: float = 0.0


func _ready() -> void:
	call(["_mundo", "_campamento", "_pelea", "_captura", "_companeros", "_leyendas"][indice])


# ------------------------------------------------------------------ 1. mundo de dinosaurios

func _mundo() -> void:
	var lejos: Sprite2D = capas[0]
	var cerca: Sprite2D = capas[1]
	_nubes(lejos, Color("#FFF0CC"))
	_crater(lejos, Vector2(52, 25))
	for i: int in 5:
		_volador(lejos, Vector2(-14 - i * 13, 22 + absi(i - 2) * 5), 270.0, 11.0)
	_lejano(cerca, "brontopress", Vector2(122, 75)).cuello = 3.0
	_lejano(cerca, "brontopress", Vector2(224, 69), true).cuello = 3.0
	_caminar(_lejano(cerca, "estegostrius", Vector2(196, 69)), 160.0, 8.0)
	for salto: float in [1.6, 5.2]:
		_en(salto, _salta_del_lago.bind(cerca))
	var para: ActorIntro = _dino(cerca, "parasiphon", Vector2(-34, 106), true)
	_caminar(para, 64.0, 3.0)
	_en(3.0, func() -> void:
		Sonido.grito(&"parasiphon")
		_rugido(cerca, para.punto(14, 12), "aro_blanco"))
	var trice: ActorIntro = _dino(cerca, "trice", Vector2(296, 108))
	_caminar(trice, 244.0, 4.0)
	# El Trice baja la cabeza a pastar; pasa corriendo un Veloraz y los dos se sobresaltan.
	_en(4.6, func() -> void: _cambiar(trice, "agacha", 7.0, 0.4))
	_en(6.0, func() -> void:
		var veloraz: ActorIntro = _dino(cerca, "veloraz", Vector2(310, 113))
		_caminar(veloraz, -60.0, 1.7)
		_polvo_al_correr(cerca, veloraz, 1.6))
	_en(6.5, func() -> void:
		_cambiar(trice, "agacha", 0.0, 0.1)
		_saltar(trice, trice.position, 7.0, 0.3))
	_en(7.1, func() -> void: _saltar(para, para.position, 9.0, 0.35))
	_hojas_al_viento(Color("#DCEB8A"))
	_primer_plano()


func _salta_del_lago(capa: Sprite2D) -> void:
	var mozza: ActorIntro = _lejano(capa, "mozza", Vector2(202, 80))
	mozza.get_child(0).queue_free()   # en el agua no hay sombra
	capa.move_child(mozza, 3)   # detrás de los dinos del frente
	mozza.rotation = 0.5
	_cambiar(mozza, "rotation", -0.6, 0.8)
	_salpicar(capa, Vector2(196, 77))
	_saltar(mozza, Vector2(150, 80), 26.0, 0.8).tween_callback(func() -> void:
		_salpicar(capa, Vector2(152, 77))
		mozza.queue_free())


# ------------------------------------------------------------------ 2. los homínidos

func _campamento() -> void:
	var cerca: Sprite2D = capas[1]
	_en(2.4, _estrella_fugaz.bind(capas[0]))
	var bronto: ActorIntro = _lejano(cerca, "brontopress", Vector2(250, 72))
	bronto.modulate = NOCHE
	bronto.cuello = 3.0
	_caminar(bronto, 170.0, 9.0)
	var fogata: Vector2 = Vector2(136, 103)
	var josefina: Sprite2D = _persona(cerca, "josefina", Vector2(102, 91), DERECHA)
	var arthur: Sprite2D = _persona(cerca, "arthur", Vector2(190, 98), IZQUIERDA)
	var steller: Sprite2D = _persona(cerca, "steller", Vector2(134, 88), ABAJO)
	_resplandor(cerca, fogata)
	_objeto(cerca, "fogata", fogata)
	_fuego(cerca, fogata - Vector2(0, 8))
	var hombre: Sprite2D = _persona(cerca, "hombre", Vector2(108, 106), DERECHA)
	var mujer: Sprite2D = _persona(cerca, "mujer", Vector2(164, 106), IZQUIERDA)
	for persona: Sprite2D in [josefina, arthur, steller, hombre, mujer]:
		persona.modulate = JUNTO_AL_FUEGO
	# Bailan alrededor del fuego…
	for i: int in 5:
		_en(0.6 + i * 0.7, _saltar.bind(hombre, hombre.position, 5.0, 0.3))
		_en(0.95 + i * 0.7, _saltar.bind(mujer, mujer.position, 5.0, 0.3))
	# …hasta que llega el cazador con la cena.
	var cazador: Sprite2D = _persona(cerca, "kelvin", Vector2(8, 101), DERECHA)
	cazador.modulate = NOCHE
	var hueso: Sprite2D = Sprite2D.new()
	hueso.texture = load(RUTA_EFECTO % "femur")
	hueso.position = Vector2(0, -35)
	cazador.add_child(hueso)
	_en(1.8, func() -> void:
		_andar(cazador, Vector2(64, 108), 2.4)
		_cambiar(cazador, "modulate", JUNTO_AL_FUEGO, 2.4))
	_en(4.3, func() -> void:
		Sonido.efecto(&"se_une")
		for persona: Sprite2D in [cazador, josefina, arthur, steller, hombre, mujer]:
			_festejar(persona, 4))


func _estrella_fugaz(capa: Sprite2D) -> void:
	var estrella: Line2D = Line2D.new()
	estrella.points = [Vector2.ZERO, Vector2(16, -6)]
	estrella.width = 2.0
	estrella.gradient = _degradado(Color("#FFF8DC"), Color(1, 1, 1, 0))
	estrella.position = Vector2(170, 4)
	capa.add_child(estrella)
	var tween: Tween = estrella.create_tween()
	tween.tween_property(estrella, "position", Vector2(60, 44), 0.8)
	tween.parallel().tween_property(estrella, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
	tween.tween_callback(estrella.queue_free)


# ------------------------------------------------------------------ 3. los elementos

func _pelea() -> void:
	var cerca: Sprite2D = capas[1]
	_nubes(capas[0], Color("#F8C08C"))
	var trice: ActorIntro = _dino(cerca, "trice", Vector2(20, 98), true)
	var t_rey: ActorIntro = _dino(cerca, "t_rey", Vector2(252, 98))
	_caminar(trice, 58.0, 0.9)
	_caminar(t_rey, 214.0, 0.9)
	var choque: Vector2 = Vector2(137, 54)
	_en(0.9, func() -> void:
		Sonido.grito(&"t_rey")
		_rugido(cerca, t_rey.punto(4, 22), "aro"))
	# Hojas contra fuego: se encuentran en el medio.
	_en(1.9, func() -> void:
		Sonido.efecto(&"ataque_hojas_vibrantes")
		_cambiar(trice, "position:x", 64.0, 0.12)
		_chorro(cerca, trice.punto(4, 22), Vector2.RIGHT, "hoja", 1, 2.9))
	_en(2.2, func() -> void:
		Sonido.efecto(&"ataque_lanzallamas")
		_cambiar(t_rey, "position:x", 208.0, 0.12)
		_chorro(cerca, t_rey.punto(4, 22), Vector2.LEFT, "fuego", 2, 2.6))
	for i: int in 8:
		_en(2.6 + i * 0.28, func() -> void:
			_estallar(cerca, "explosion", choque + Vector2(randf_range(-4, 4), randf_range(-6, 6)), 0.5)
			_temblar(0.1, 1.0))
	_en(4.9, func() -> void:
		Sonido.efecto(&"ataque_geiser")
		for lado: int in [-1, 0, 1]:
			_estallar(cerca, "explosion", choque + Vector2(lado * 22, absi(lado) * 8), 0.5)
		_destello(Color("#FFE9B0"), 0.5)
		_temblar(0.5, 3.0)
		_saltar(trice, Vector2(40, 98), 12.0, 0.35)
		_saltar(t_rey, Vector2(236, 98), 12.0, 0.35)
		_brasas(cerca, choque))
	for dino: ActorIntro in [trice, t_rey]:   # jadean, agotados
		_en(5.5, func() -> void:
			_cambiar(dino, "agacha", 5.0, 0.4)
			dino.respira = 3.0)
	# Desde las matas, un neandertal lo ve todo. Se esconde, se asoma… y se le ocurre algo.
	var hombre: Sprite2D = _persona(cerca, "hombre", Vector2(136, 108), ESPALDA)
	hombre.z_index = 1   # delante de las explosiones
	_en(1.0, func() -> void: _saltar(hombre, hombre.position, 5.0, 0.25))
	_en(4.9, func() -> void: _cambiar(hombre, "position:y", 144.0, 0.15))
	_en(5.9, func() -> void: _cambiar(hombre, "position:y", 108.0, 0.35))
	for x: float in [110.0, 162.0]:
		var amigo: Sprite2D = _persona(cerca, "mujer" if x < 136.0 else "steller", Vector2(x, 144), ESPALDA)
		_en(6.3, func() -> void: _cambiar(amigo, "position:y", 112.0, 0.4))
	for x: float in [92.0, 182.0]:
		_objeto(cerca, "mata", Vector2(x, 115))
	_en(7.0, func() -> void:
		hombre.frame = ABAJO * 3
		_saltar(hombre, hombre.position, 8.0, 0.3)
		_brillo(cerca, hombre.position - Vector2(0, 38))
		Sonido.efecto(&"objeto"))


# ------------------------------------------------------------------ 4. la captura

func _captura() -> void:
	var cerca: Sprite2D = capas[1]
	_nubes(capas[0], Color.WHITE)
	_en(2.4, _a_rastras.bind(cerca))
	_en(9.0, _domado.bind(cerca))
	var dino: ActorIntro = _dino(cerca, "carnivex", Vector2(138, 102))
	dino.cuello = 2.0
	_centro_tiron = dino.position.x
	var gente: Array[Sprite2D] = []
	var sitios: Array[Vector2] = [Vector2(60, 88), Vector2(80, 108), Vector2(204, 109), Vector2(222, 90)]
	var nombres: Array[String] = ["mujer", "hombre", "steller", "josefina"]
	for i: int in 4:
		var persona: Sprite2D = _persona(cerca, nombres[i], Vector2(-20 if i < 2 else 292, sitios[i].y), DERECHA if i < 2 else IZQUIERDA)
		gente.append(persona)
		_en(0.2 + i * 0.12, _andar.bind(persona, sitios[i], 0.9))
		_en(1.3 + i * 0.16, _lanzar_cuerda.bind(persona, dino, sitios[i]))
	_dibujo_cuerdas = Node2D.new()
	_dibujo_cuerdas.draw.connect(_dibujar_cuerdas)
	cerca.add_child(_dibujo_cuerdas)
	# Ruge y tira de un lado a otro: los arrastra a todos.
	_en(2.2, func() -> void:
		Sonido.grito(&"carnivex")
		_rugido(cerca, dino.punto(6, 30), "aro_blanco")
		_temblar(0.4, 1.0))
	_en(2.8, _tirones.bind(cerca, dino))
	# Un cabezazo, y Steller sale volando.
	_en(5.1, func() -> void:
		_soltar(gente[2])
		_saltar(dino, dino.position, 10.0, 0.3)
		Sonido.efecto(&"golpe_fuerte")
		_tumbar(cerca, gente[2], Vector2(246, 108), 40.0))
	# La explosión de almas rompe las demás cuerdas.
	_en(6.1, func() -> void:
		Sonido.efecto(&"ataque_explosion_de_almas")
		_destello(Color("#C8A8FF"), 0.35)
		_temblar(0.4, 3.0)
		for sitio: Vector2 in [Vector2(-26, -20), Vector2(24, -30), Vector2(0, -52)]:
			_estallar(cerca, "explosion_alma", dino.position + sitio, 0.5)
		for i: int in [0, 1, 3]:
			_soltar(gente[i])
			_tumbar(cerca, gente[i], sitios[i] + Vector2(-26 if i < 2 else 22, 0), 18.0))
	# No se rinden: vuelven, lo atan otra vez y tiran todos a una.
	for i: int in 4:
		_en(7.2 + i * 0.1, func() -> void:
			gente[i].rotation = 0.0
			gente[i].offset = PIES
			gente[i].position.y = sitios[i].y
			_andar(gente[i], sitios[i], 0.5))
		_en(7.9 + i * 0.08, _lanzar_cuerda.bind(gente[i], dino, sitios[i]))
	for tiron: int in 3:
		_en(8.6 + tiron * 0.55, func() -> void:
			Sonido.efecto(&"ataque_forcejeo")
			_cambiar(dino, "agacha", 5.0 + tiron * 5.0, 0.2)
			for i: int in 4:
				_polvo(cerca, gente[i].position)
				_saltar(gente[i], sitios[i] + Vector2(-4 if i < 2 else 4, 0) * (tiron + 1), 2.0, 0.2))
	_en(10.2, func() -> void:
		Sonido.grito(&"carnivex", true)
		dino.respira = 3.0)
	# Cansado, deja que se le acerquen: ya tiene compañero.
	_en(10.7, func() -> void:
		_cuerdas.clear()
		_andar(gente[1], Vector2(98, 106), 0.6))
	_en(11.5, func() -> void:
		Sonido.efecto(&"se_une")
		_cambiar(dino, "agacha", 0.0, 0.5)
		dino.respira = 1.0
		_brillo(cerca, dino.punto(14, 4))
		for persona: Sprite2D in gente:
			_festejar(persona, 3))


func _tirones(capa: Sprite2D, dino: ActorIntro) -> void:
	dino.pasos = 4.0
	var tween: Tween = dino.create_tween()
	for x: float in [116.0, 164.0, 112.0, 168.0, 120.0]:
		tween.tween_callback(func() -> void:
			Sonido.efecto(&"ataque_forcejeo")
			_polvo(capa, dino.position + Vector2(signf(dino.position.x - x) * 14, 0)))
		tween.tween_property(dino, "position:x", x, 0.38).set_trans(Tween.TRANS_SINE)
	tween.tween_property(dino, "position:x", _centro_tiron, 0.2)
	tween.tween_callback(func() -> void: dino.pasos = 0.0)


func _lanzar_cuerda(persona: Sprite2D, dino: ActorIntro, sitio: Vector2) -> void:
	Sonido.efecto(&"ataque_fallo")
	var cuerda: Dictionary = {"persona": persona, "dino": dino, "y": 28.0 + _cuerdas.size() * 2, "largo": 0.0, "sitio": sitio}
	_cuerdas.append(cuerda)
	persona.create_tween().tween_method(func(largo: float) -> void: cuerda["largo"] = largo, 0.0, 1.0, 0.25)


func _soltar(persona: Sprite2D) -> void:
	_cuerdas = _cuerdas.filter(func(cuerda: Dictionary) -> bool: return cuerda["persona"] != persona)


## Sale despedido y cae tendido.
func _tumbar(capa: Sprite2D, persona: Sprite2D, hasta: Vector2, altura: float) -> void:
	persona.frame = ABAJO * 3
	persona.offset = Vector2(-12, -16)
	_cambiar(persona, "rotation", signf(hasta.x - persona.position.x) * PI / 2.0, 0.3)
	_saltar(persona, hasta - Vector2(0, 8), altura, 0.5).tween_callback(_polvo.bind(capa, hasta))


func _process(_delta: float) -> void:
	if _dibujo_cuerdas == null:
		return
	for cuerda: Dictionary in _cuerdas:
		var persona: Sprite2D = cuerda["persona"]
		var dino: ActorIntro = cuerda["dino"]
		if dino.pasos > 0.0:   # tira de ellos
			persona.position.x = cuerda["sitio"].x + (dino.position.x - _centro_tiron) * 0.7
			persona.frame_coords.x = 1 + int(persona.position.x / 5.0) % 2
	_dibujo_cuerdas.queue_redraw()


func _dibujar_cuerdas() -> void:
	for cuerda: Dictionary in _cuerdas:
		var dino: ActorIntro = cuerda["dino"]
		var mano: Vector2 = cuerda["persona"].position - Vector2(0, 14)
		var lazo: Vector2 = mano.lerp(dino.punto(26, cuerda["y"] + dino.agacha * 0.6), cuerda["largo"])
		# Píxel a píxel: una línea de 1 px en diagonal sale a trozos.
		var pasos: int = maxi(1, ceili((lazo - mano).abs()[(lazo - mano).abs().max_axis_index()]))
		for i: int in pasos + 1:
			var t: float = float(i) / pasos
			var sitio: Vector2 = (mano.lerp(lazo, t) + Vector2(0, sin(t * PI) * (2.0 if dino.pasos > 0.0 else 5.0))).round()
			_dibujo_cuerdas.draw_rect(Rect2(sitio, Vector2(1, 2)), COLOR_CONTORNO)
			_dibujo_cuerdas.draw_rect(Rect2(sitio, Vector2.ONE), COLOR_CUERDA)


## Al fondo, un Estegostrius se lleva a rastras al que lo ató…
func _a_rastras(capa: Sprite2D) -> void:
	var estego: ActorIntro = _lejano(capa, "estegostrius", Vector2(296, 73))
	capa.move_child(estego, 0)
	var cuerda: Line2D = Line2D.new()
	cuerda.points = [Vector2(10, -12), Vector2(37, -5)]
	cuerda.width = 2.0
	cuerda.default_color = COLOR_CUERDA
	estego.add_child(cuerda)
	_pequeno(estego, Vector2(44, -4)).rotation = -PI / 2.0
	_caminar(estego, -70.0, 3.0)
	_polvo_al_correr(capa, estego, 2.8, 44.0)


## …y más tarde vuelve montado en él.
func _domado(capa: Sprite2D) -> void:
	var estego: ActorIntro = _lejano(capa, "estegostrius", Vector2(-30, 73), true)
	capa.move_child(estego, 0)
	var persona: Sprite2D = _pequeno(estego, Vector2(-9, -24))
	persona.scale.x = -1.0   # el padre está reflejado
	var trote: Tween = persona.create_tween().set_loops()
	trote.tween_property(persona, "position:y", -27.0, 0.15)
	trote.tween_property(persona, "position:y", -24.0, 0.15)
	_caminar(estego, 300.0, 4.0)


func _pequeno(padre: Node2D, sitio: Vector2) -> Sprite2D:
	var persona: Sprite2D = Sprite2D.new()
	persona.texture = load(RUTA % "lejos_persona")
	persona.position = sitio
	padre.add_child(persona)
	return persona


# ------------------------------------------------------------------ 5. cada uno con su compañero

func _companeros() -> void:
	var lejos: Sprite2D = capas[1]
	var frente: Sprite2D = capas[3]
	_nubes(capas[0], Color("#FFE6C0"))
	for crater: Vector2 in CRATERES:
		_crater(lejos, crater)
	var dragon: ActorIntro = ActorIntro.new(DRACOBEAST, Vector2(300, 44))
	dragon.respira = 5.0
	lejos.add_child(dragon)
	_cambiar(dragon, "position", Vector2(-30, 30), 7.0)
	var dinos: Array[ActorIntro] = []
	for pareja: Array in [["hombre", "t_rey", Vector2(8, 106)], ["mujer", "trice", Vector2(158, 109)], ["steller", "carnivex", Vector2(272, 106)]]:
		var base: Vector2 = pareja[2]
		var dino: ActorIntro = _dino(frente, pareja[1], base + Vector2(40, 0), true)
		dinos.append(dino)
		_caminar(dino, dino.position.x + 34.0, 7.0)
		_andar(_persona(frente, pareja[0], base + Vector2(-2, 1), DERECHA), base + Vector2(32, 1), 7.0, DERECHA)
	_en(1.6, func() -> void:
		Sonido.efecto(&"ataque_lanzallamas")
		_chorro(frente, dinos[0].punto(4, 20), Vector2(1, -0.35), "fuego", 2, 0.9))
	_en(4.0, func() -> void: _chorro(frente, dinos[1].punto(4, 22), Vector2(1, -0.5), "hoja", 1, 0.9))
	_en(6.0, func() -> void:
		Sonido.grito(&"carnivex")
		_rugido(frente, dinos[2].punto(6, 30), "aro_blanco"))
	# La tierra tiembla: algo despierta.
	_en(7.6, func() -> void:
		Sonido.suceso(&"temblor", 1.4)
		_temblar(1.4, 2.0)
		for crater: Vector2 in CRATERES:
			_brasas(lejos, crater))


# ------------------------------------------------------------------ 6. las leyendas

func _leyendas() -> void:
	var lejos: Sprite2D = capas[0]
	var cerca: Sprite2D = capas[1]
	var mamut: ActorIntro = ActorIntro.new(load(RUTA_DINO % "mamuthus"), Vector2(62, 99), true)
	var sable: ActorIntro = ActorIntro.new(load(RUTA_DINO % "saberbeast"), Vector2(208, 101))
	var bestias: Array[ActorIntro] = [mamut, sable]
	for bestia: ActorIntro in bestias:
		bestia.modulate = SILUETA
		_quieta(bestia)
		cerca.add_child(bestia)
	_ceniza()
	var ojos: Array[ColorRect] = []
	for sitio: Vector2 in [mamut.punto(38, 24), mamut.punto(26, 24), sable.punto(21, 19), sable.punto(11, 18)]:
		var ojo: ColorRect = ColorRect.new()
		ojo.color = Color("#FFD24A")
		ojo.size = Vector2(3, 2)
		ojo.position = sitio + Vector2(cerca.position.x - 16.0, 0)   # encima de todo: son lo último que se ve
		ojo.modulate.a = 0.0
		add_child(ojo)
		ojos.append(ojo)
	# Primero, solo siluetas; luego abren los ojos.
	_en(0.8, _rayo.bind(lejos, 128.0))
	for i: int in 4:
		_en(1.6 if i < 2 else 2.1, func() -> void: _cambiar(ojos[i], "modulate:a", 1.0, 0.25))
	_en(2.9, _revelar.bind(lejos, mamut, &"mamuthus", 40.0))
	_en(4.7, _revelar.bind(lejos, sable, &"saberbeast", 216.0))
	# La lava estalla entre los dos, y se ven enteros.
	_en(6.4, func() -> void:
		Sonido.suceso(&"temblor", 1.6)
		_temblar(1.5, 2.0)
		_fuente_de_lava(cerca)
		for ojo: ColorRect in ojos:
			ojo.modulate.a = 0.0
		for bestia: ActorIntro in bestias:
			bestia.respira = 2.0
			bestia.cuello = 1.0
			_cambiar(bestia, "modulate", Color(1.0, 0.88, 0.8), 0.35))
	_en(7.3, func() -> void:
		Sonido.suceso(&"destello")
		_rugido(cerca, mamut.punto(22, 40), "aro")
		_rugido(cerca, sable.punto(12, 30), "aro"))
	# Todo se apaga, menos sus ojos.
	_en(9.0, func() -> void:
		for bestia: ActorIntro in bestias:
			_quieta(bestia)
		for capa: Sprite2D in capas:
			_cambiar(capa, "modulate", Color.BLACK, 0.7)
		for ojo: ColorRect in ojos:
			_cambiar(ojo, "modulate:a", 1.0, 0.5))


func _quieta(bestia: ActorIntro) -> void:
	bestia.respira = 0.0
	bestia.cuello = 0.0


func _revelar(lejos: Sprite2D, bestia: ActorIntro, id: StringName, x: float) -> void:
	_rayo(lejos, x)
	Sonido.grito(id)
	var luz: Tween = bestia.create_tween()
	luz.tween_property(bestia, "modulate", Color(0.86, 0.86, 1.0), 0.06)
	luz.tween_interval(0.35)
	luz.tween_property(bestia, "modulate", SILUETA, 0.7)


func _rayo(capa: Sprite2D, x: float) -> void:
	Sonido.suceso(&"destello")
	_destello(Color("#D8D0FF"), 0.45)
	var puntos: PackedVector2Array = []
	for i: int in 9:
		puntos.append(Vector2(x + randf_range(-7, 7), i * 9))
	for grosor: float in [4.0, 2.0]:
		var rayo: Line2D = Line2D.new()
		rayo.points = puntos
		rayo.width = grosor
		rayo.default_color = Color("#A898F0") if grosor > 2.0 else Color.WHITE
		capa.add_child(rayo)
		var tween: Tween = rayo.create_tween()
		tween.tween_interval(0.15)
		tween.tween_property(rayo, "modulate:a", 0.0, 0.3)
		tween.tween_callback(rayo.queue_free)
