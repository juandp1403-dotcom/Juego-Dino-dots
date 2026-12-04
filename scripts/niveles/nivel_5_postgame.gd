extends "res://scripts/niveles/nivel_5_cima.gd"
## La cima en el postgame (GDD 15.1). Sekita lucha con las dos bestias a la vez y Arctodus se une
## al jugador. Con el final bueno, Sekita está en calma y, al perder, se puede volver a hablarle.
## Con el malo, está en su trono, se juega con la contraparte y todo ocurre solo; si se pierde,
## "Continuar" empieza directamente la revancha.

const TEXTURA_ROCA: Texture2D = preload("res://assets/sprites/mapas/efectos/roca_arctodus.png")
const TEXTURA_TRONO: Texture2D = preload("res://assets/sprites/mapas/efectos/trono.png")
const TEXTURA_ARCTODUS: Texture2D = preload("res://assets/sprites/mapas/efectos/arctodus.png")
const RUTA_BOCA: String = "res://assets/sprites/mapas/efectos/boca_%s.png"
const ESCENARIO: String = "nivel_5_cima"
const ESCENA_LADERA: String = "res://scenes/niveles/nivel_3_ladera.tscn"

## La roca de Arctodus sale de la lava, en el centro.
const BASE_ROCA: Vector2 = Vector2(120, 60)
const ALTURA_ARCTODUS: float = 15.0
const HUNDIDO: float = 80.0
const FILA_ACERCARSE: int = 5
## Final malo: el trono y el sitio donde cae Arctodus, junto al jugador.
const BASE_TRONO: Vector2 = Vector2(120, 82)
const ASIENTO: Vector2 = Vector2(120, 64)
const ALTO_ASIENTO: int = 18
const JUNTO_AL_JUGADOR: Vector2 = Vector2(164, 112)
const BOCA: Vector2 = Vector2(-22, -24)
const PARTE_PS_BOCA: float = 0.75

## Textos de la historia, con la ortografía corregida. Final bueno:
const TEXTOS_CALMA: Array[String] = [
	"Cuánto tiempo, ¿eh?",
	"¿Qué? ¿Qué hago aquí?",
	"Nada, solo vengo a disfrutar de la calma. Tal vez mi mundo fuera peor, jajaja, qué equivocado estaba…",
	"…",
	"¿Otro legendario?",
	"Vaya…",
	"Ese cabrón llegó más lejos que yo…",
	"Jajajajaja, ¡¡¡¡qué orgullo!!!!",
	"…",
]
const TEXTOS_SORPRESA: Array[String] = ["¡¡¡¿¿Qué??!!!", "¡¡¿Qué es esto?!!", "¿Cuál es esta bestia…?"]
const TEXTOS_ARCTODUS: Array[String] = ["…", "¡¡¿ARCTODUS?!!", "Jamás lo había escuchado…"]
const TEXTO_COMPROBAR: String = "Bien, vamos a comprobar la fuerza de este Arctodus"
const TEXTO_PREPARATE: String = "¡¡Prepárate, %s!!"
const TEXTOS_VUELVE_A_LA_CIENCIA: Array[String] = ["Bueno, parece que aún hay muchos dinos por descubrir…", "Volveré a la ciencia mejor, jajaja"]
const TEXTO_SUERTE: String = "¡¡¡Suerte, %s!!!"
## Final malo:
const TEXTOS_TRONO: Array[String] = [
	"¿Tú? Jajajajaja",
	"Crees que, si %s no pudo conmigo…",
	"¿Tú sí podrás? Jajajajaja",
	"Ven y decepciónate",
	"…",
]
const TEXTOS_QUE_PASA: Array[String] = ["¡¿Qué pasa?!", "…"]
const TEXTOS_BOCA: Array[String] = [
	"¡¡¡¿Qué es esta bestia y qué trae en la boca?!!!",
	"¡¿Acaso es un %s?!",
	"…",
	"Parece que alguien no está contento…",
	"¡¡¡Bueno, vengan, tontos, no tengo miedo!!!",
]
const TEXTO_REVANCHA: String = "¿Qué revancha?"
const TEXTOS_TRONO_GANA: Array[String] = [
	"Jajajajaja, ni con una bestia aparecida de la nada puedes conmigo",
	"Soy demasiado para este mundo, por eso lo haré mío.",
]
const TEXTOS_TRONO_PIERDE: Array[String] = [
	"¡¿Qué?!",
	"¿Perdí?",
	"¿Con las dos leyendas? ¡¡¡No puede ser!!!",
	"¿Qué?…",
	"No…",
	"Por favor no…",
]
const TEXTOS_LIBRE: Array[String] = [
	"¡¡¡Al fin, %s!!!",
	"Al fin nuestro mundo es libre",
	"Gracias a tu sacrificio y a tus dinos…",
	"Descansa en paz…",
]
## Textos redactados para el juego (GDD 15.1).
const TEXTO_RUGIDO: String = "¡¡¡GROOOAAAR!!!"
const DESCONOCIDO: String = "???"
const TEXTO_HUYE: String = "¡ARCTODUS huyó!"

## La roca con Arctodus encima, recortada a la altura de la lava.
var roca: Node2D
## Final malo: Arctodus junto al jugador y las piezas del trono.
var arctodus: Sprite2D
var trono: Array[Sprite2D] = []


func _escena_final() -> void:
	jugador.bloqueado = true
	RenderingServer.set_default_clear_color(Color.BLACK)   # el borde que se ve al temblar
	var conocido: bool = EstadoJuego.bandera(EstadoJuego.BANDERA_ARCTODUS)
	_crear_roca()
	if EstadoJuego.bandera(EstadoJuego.BANDERA_FINAL_MALO):
		_sentar_en_el_trono()
		if conocido:
			await _revancha()
		else:
			await _llegar_al_trono()
		return
	sekita.accion = _luchar_en_calma
	sekita.colocar(CASILLA_SEKITA_APARTE, Vector2i.RIGHT)
	if conocido:
		roca.position.y = 0.0
		sekita.mirar(Vector2i.DOWN)
		jugador.bloqueado = false
	else:
		await _aparece_arctodus()


func _opciones(textos_derrota: Array[String]) -> Dictionary:
	return {
		"modo_ia": IaRival.MODO_LIDER,
		"nombre_entrenador": sekita.nombre,
		"quien": sekita.nombre,
		"retrato_entrenador": RETRATO_SEKITA,
		"escenario": ESCENARIO,
		"premios_victoria": [],
		"textos_derrota": textos_derrota,
		"monedas_derrota": 0,
	}


func _combatir_con_sekita(textos_derrota: Array[String] = []) -> bool:
	var resultado: int = await _combatir(EstadoJuego.crear_equipo_sekita_postgame(), _opciones(textos_derrota))
	resultados_sekita.append(resultado)
	return resultado == MotorCombate.Resultado.VICTORIA


func _unir(id: StringName) -> void:
	if EstadoJuego.agregar_dino(id):
		Sonido.efecto(&"se_une")
		await Dialogo.decir(TEXTO_SE_UNE % Catalogo.obtener_especie(id).nombre.to_upper())


func _guardar_final(bandera: StringName) -> void:
	EstadoJuego.poner_bandera(bandera)
	EstadoJuego.escena_actual = ESCENA_FINAL
	EstadoJuego.guardar()


func _llegar_hasta(fila: int) -> void:
	while Transicion.ocupada:
		await get_tree().process_frame
	while jugador.casilla.y > fila:
		await jugador.paso_forzado(Vector2i.UP)


# ------------------------------------------------------------------ final bueno

func _aparece_arctodus() -> void:
	# Las bestias miran a otro lado hasta que aparece Arctodus.
	for bestia: Sprite2D in bestias.values():
		bestia.flip_h = not bestia.flip_h
	await _llegar_hasta(FILA_ESCUCHAR)
	sekita.mirar(Vector2i.DOWN)
	await sekita.decir(TEXTOS_CALMA)
	_temblar(2.6)
	_salpicar(BASE_ROCA)
	var sube: Tween = create_tween()
	sube.tween_property(roca, "position:y", 0.0, 2.2).set_trans(Tween.TRANS_SINE)
	await sube.finished
	await _rugir()
	sekita.mirar(Vector2i.UP)
	sekita.saltar()
	await sekita.decir(TEXTOS_SORPRESA)
	sekita.mirar(Vector2i.DOWN)
	await sekita.decir(TEXTOS_ARCTODUS)
	await get_tree().create_timer(0.6).timeout
	await _llegar_hasta(FILA_ACERCARSE)
	await _rugir()
	jugador.colocar(jugador.casilla, Vector2i.RIGHT)
	for bestia: Sprite2D in bestias.values():
		bestia.flip_h = not bestia.flip_h
		_saltar(bestia)
	await get_tree().create_timer(0.5).timeout
	sekita.mirar(Vector2i.LEFT)
	EstadoJuego.poner_bandera(EstadoJuego.BANDERA_ARCTODUS)
	await _unir(EstadoJuego.ESPECIE_ARCTODUS)
	await sekita.decir(TEXTO_COMPROBAR)
	await _luchar_en_calma(jugador)


func _luchar_en_calma(_jugador: Node) -> void:
	await sekita.decir(TEXTO_PREPARATE % EstadoJuego.nombre_jugador)
	if not await _combatir_con_sekita():
		EstadoJuego.curar_equipo()
		EstadoJuego.punto_entrada = &"JuntoJosefina"
		await Transicion.cambiar_escena(ESCENA_LADERA)
		return
	_guardar_final(EstadoJuego.BANDERA_POSTGAME_GANADO)
	await sekita.decir(TEXTOS_VUELVE_A_LA_CIENCIA)
	sekita.saltar()
	await sekita.decir(TEXTO_SUERTE % EstadoJuego.nombre_jugador)
	await Transicion.cambiar_escena(ESCENA_FINAL)


# ------------------------------------------------------------------ final malo

func _llegar_al_trono() -> void:
	await _llegar_hasta(FILA_ESCUCHAR)
	for texto: String in TEXTOS_TRONO:
		await sekita.decir(texto.replace("%s", EstadoJuego.nombre_jugador))
	_temblar(1.6)
	await get_tree().create_timer(0.8).timeout
	await sekita.decir(TEXTOS_QUE_PASA)
	var presa: StringName = _elegir_presa()
	await _salta_arctodus(presa)
	for texto: String in TEXTOS_BOCA:
		await sekita.decir(texto.replace("%s", Catalogo.obtener_especie(presa).nombre))
	EstadoJuego.curar_equipo()
	EstadoJuego.poner_bandera(EstadoJuego.BANDERA_ARCTODUS)
	await _suelta_la_presa()
	await _unir(presa)
	for dino: DinoInstancia in EstadoJuego.equipo:
		if dino.especie.id == presa:
			dino.ps_actual = ceili(dino.ps_max() * PARTE_PS_BOCA)
	await _unir(EstadoJuego.ESPECIE_ARCTODUS)
	await _luchar_por_el_mundo()


func _revancha() -> void:
	jugador.colocar(Vector2i(jugador.casilla.x, FILA_ESCUCHAR), Vector2i.UP)
	arctodus = _crear_arctodus(JUNTO_AL_JUGADOR)
	EstadoJuego.curar_equipo()
	while Transicion.ocupada:
		await get_tree().process_frame
	await sekita.decir(TEXTO_REVANCHA)
	await _luchar_por_el_mundo()


## El dino que Arctodus trae en la boca: uno de los tres más fuertes que el equipo no tenga.
func _elegir_presa() -> StringName:
	return EstadoJuego.MAS_FUERTES.filter(func(id: StringName) -> bool: return not EstadoJuego.tiene_dino(id)).pick_random()


func _luchar_por_el_mundo() -> void:
	if await _combatir_con_sekita(TEXTOS_TRONO_GANA):
		await _liberar_el_mundo()
	else:
		await _perder_el_mundo()


## Las bestias acaban con Sekita y vuelven a sus rocas; Arctodus sube a la suya.
func _liberar_el_mundo() -> void:
	EstadoJuego.soltar_bestias()
	_guardar_final(EstadoJuego.BANDERA_POSTGAME_GANADO)
	await sekita.decir(TEXTOS_TRONO_PIERDE)
	var sitios: Dictionary[Sprite2D, Vector2] = {}
	var ataque: Tween = create_tween().set_parallel()
	for bestia: Sprite2D in bestias.values():
		sitios[bestia] = bestia.position
		bestia.z_index = 1
		var lado: float = signf(bestia.position.x - ASIENTO.x)
		ataque.tween_property(bestia, "position", BASE_TRONO + Vector2(lado * 26.0, 4.0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await ataque.finished
	_temblar(0.8)
	await _destello()
	var vuelta: Tween = create_tween().set_parallel()
	for bestia: Sprite2D in sitios:
		vuelta.tween_property(bestia, "position", sitios[bestia], 0.9).set_trans(Tween.TRANS_SINE)
	await vuelta.finished
	_temblar(1.6)
	_salpicar(BASE_ROCA)
	arctodus.flip_h = false
	var sube: Tween = create_tween()
	sube.tween_property(arctodus, "modulate:a", 0.0, 0.4)
	sube.tween_property(roca, "position:y", 0.0, 1.4).set_trans(Tween.TRANS_SINE)
	await sube.finished
	await _rugir()
	for texto: String in TEXTOS_LIBRE:
		await Dialogo.decir(texto.replace("%s", EstadoJuego.nombre_jugador), EstadoJuego.nombre_visible())
	await Transicion.cambiar_escena(ESCENA_FINAL)


## Arctodus huye y todo se oscurece y tiembla.
func _perder_el_mundo() -> void:
	_guardar_posicion()
	_guardar_final(EstadoJuego.BANDERA_REVANCHA_PERDIDA)
	await Transicion.desde_negro()
	arctodus.flip_h = true
	var huida: Tween = create_tween()
	huida.tween_property(arctodus, "position", Vector2(270, 130), 0.9)
	await huida.finished
	await Dialogo.decir(TEXTO_HUYE)
	_temblar(2.0)
	await Transicion.a_negro(1.8)
	await Transicion.cambiar_escena(ESCENA_FINAL)


# ------------------------------------------------------------------ piezas

func _sentar_en_el_trono() -> void:
	sekita.position = ASIENTO
	sekita.mirar_al_jugador = false
	sekita.mirar(Vector2i.DOWN)
	# El respaldo queda detrás de Sekita y el asiento le tapa las piernas.
	var tam: Vector2 = TEXTURA_TRONO.get_size()
	trono = [_sprite(TEXTURA_TRONO, BASE_TRONO, ASIENTO.y - 1.0), _sprite(TEXTURA_TRONO, BASE_TRONO, ASIENTO.y + 1.0)]
	trono[1].region_enabled = true
	trono[1].region_rect = Rect2(0, tam.y - ALTO_ASIENTO, tam.x, ALTO_ASIENTO)
	trono[1].offset.y += tam.y - ALTO_ASIENTO


## Sprite apoyado en `base` que se ordena como si estuviera a la altura `orden`.
func _sprite(textura: Texture2D, base: Vector2, orden: float) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = textura
	sprite.centered = false
	sprite.position = Vector2(base.x, orden)
	sprite.offset = Vector2(-floorf(textura.get_width() / 2.0), base.y - orden - textura.get_height())
	$Entidades.add_child(sprite)
	return sprite


func _crear_arctodus(base: Vector2) -> Sprite2D:
	return _sprite(TEXTURA_ARCTODUS, base, base.y)


func _crear_roca() -> void:
	var recorte: Control = Control.new()
	recorte.clip_contents = true
	recorte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	recorte.size = Vector2(240, BASE_ROCA.y)
	add_child(recorte)
	move_child(recorte, $Entidades.get_index())
	roca = Node2D.new()
	roca.position.y = HUNDIDO
	recorte.add_child(roca)
	for pieza: Array in [[TEXTURA_ROCA, BASE_ROCA], [TEXTURA_ARCTODUS, BASE_ROCA - Vector2(0, ALTURA_ARCTODUS)]]:
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = pieza[0]
		sprite.centered = false
		sprite.position = pieza[1] - Vector2(floorf(sprite.texture.get_width() / 2.0), sprite.texture.get_height())
		roca.add_child(sprite)


## Salta de la boca del volcán al lado del jugador, con la presa en la boca.
func _salta_arctodus(presa: StringName) -> void:
	_temblar(1.4)
	_salpicar(BASE_ROCA)
	arctodus = _crear_arctodus(BASE_ROCA)
	var boca: Sprite2D = Sprite2D.new()
	boca.name = "Boca"
	boca.texture = load(RUTA_BOCA % presa)
	boca.position = BOCA
	arctodus.add_child(boca)
	var volar: Callable = func(t: float) -> void:
		arctodus.position = (BASE_ROCA.lerp(JUNTO_AL_JUGADOR, t) - Vector2(0, sin(t * PI) * 70.0)).round()
	var salto: Tween = create_tween()
	salto.tween_method(volar, 0.0, 1.0, 1.0)
	await salto.finished
	_temblar(0.5)
	sekita.saltar()
	await get_tree().create_timer(0.6).timeout


func _suelta_la_presa() -> void:
	var boca: Sprite2D = arctodus.get_node("Boca")
	var tween: Tween = create_tween()
	tween.tween_property(boca, "position:y", -10.0, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(0.3)
	tween.tween_property(boca, "modulate:a", 0.0, 0.3)
	await tween.finished


func _rugir() -> void:
	_temblar(0.9)
	Sonido.grito(EstadoJuego.ESPECIE_ARCTODUS)
	await Dialogo.decir(TEXTO_RUGIDO, Catalogo.obtener_especie(EstadoJuego.ESPECIE_ARCTODUS).nombre if EstadoJuego.bandera(EstadoJuego.BANDERA_ARCTODUS) else DESCONOCIDO)


func _saltar(sprite: Sprite2D) -> void:
	var y: float = sprite.position.y
	var tween: Tween = create_tween()
	tween.tween_property(sprite, "position:y", y - 5.0, 0.12)
	tween.tween_property(sprite, "position:y", y, 0.12)


func _temblar(segundos: float) -> void:
	Sonido.suceso(&"temblor", segundos)
	var tween: Tween = create_tween()
	for i: int in int(segundos / 0.05):
		tween.tween_callback(jugador.camara.set_offset.bind(Vector2(randi_range(-2, 2), randi_range(-1, 1))))
		tween.tween_interval(0.05)
	tween.tween_callback(jugador.camara.set_offset.bind(Vector2.ZERO))


## Gotas de lava donde algo sale del volcán.
func _salpicar(centro: Vector2) -> void:
	Sonido.suceso(&"salpicar")
	var gotas: CPUParticles2D = CPUParticles2D.new()
	gotas.one_shot = true
	gotas.explosiveness = 0.5
	gotas.amount = 40
	gotas.lifetime = 1.4
	gotas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	gotas.emission_rect_extents = Vector2(26, 2)
	gotas.direction = Vector2.UP
	gotas.spread = 30.0
	gotas.gravity = Vector2(0, 130)
	gotas.initial_velocity_min = 40.0
	gotas.initial_velocity_max = 95.0
	gotas.scale_amount_min = 1.0
	gotas.scale_amount_max = 3.0
	gotas.color = Color("#FFB03C")
	gotas.position = centro
	add_child(gotas)
	gotas.finished.connect(gotas.queue_free)


## El ataque de las dos leyendas: un destello que se lleva a Sekita y su trono.
func _destello() -> void:
	Sonido.suceso(&"destello")
	var luz: ColorRect = ColorRect.new()
	luz.size = Vector2(240, 160)
	luz.z_index = 2
	add_child(luz)
	sekita.visible = false
	for pieza: Sprite2D in trono:
		pieza.visible = false
	var tween: Tween = create_tween()
	tween.tween_interval(0.25)
	tween.tween_property(luz, "modulate:a", 0.0, 0.9)
	await tween.finished
	luz.queue_free()
