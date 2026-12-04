class_name CinematicaFinal
extends Cinematica
## Los finales: los dos de la historia (GDD 7.8) y los tres del postgame (GDD 15.1), según las
## banderas. Al terminar vuelven al título y dejan guardado por dónde sigue "Continuar".

enum Final { BUENO, MALO, POSTGAME, RENACER, RUINA }

const ESCENA_TITULO: String = "res://scenes/ui/titulo.tscn"
const LLAMA: Texture2D = preload("res://assets/sprites/mapas/efectos/llama.png")
## Los fuegos del prado destrozado.
const FUEGOS: Array[Vector2] = [Vector2(100, 44), Vector2(140, 52), Vector2(176, 56), Vector2(90, 120)]
## La oscuridad que se cierra sobre el jugador caído, en píxeles del juego.
const SHADER_OSCURIDAD: String = """
shader_type canvas_item;
uniform float radio = 200.0;
uniform vec2 centro;
void fragment() {
	float lejos = distance(floor(UV * vec2(240.0, 160.0)), centro);
	COLOR = vec4(0.0, 0.0, 0.0, floor(clamp((lejos - radio) / 24.0, 0.0, 1.0) * 4.0) / 4.0);
}
"""

## Textos de la historia, con la ortografía corregida.
const TEXTO_GRACIAS: String = "GRACIAS POR JUGAR ESTA AVENTURA"
const TEXTO_VIVE: String = "Ahora ve y vive la tuya"
const TEXTO_CAYO: String = "EL MUNDO CAYÓ"
const TEXTOS_CAYO: String = "Sekita se adueñó de todo y lo destrozó…\nSuerte en el próximo intento."
const TEXTO_HASTA_EL_FINAL: String = "Gracias por seguir hasta el final"
const TEXTO_MUCHA_SUERTE: String = "¡Mucha suerte, %s!"
const TEXTOS_RENACER: Array[String] = ["Al final sí salvaste al mundo…", "Solo hizo falta intentarlo otra vez."]
const TEXTOS_RUINA: Array[String] = ["Cada vez se ve peor…", "Este mundo ya no tiene salvación…"]

const TINTE_TARDE: Color = Color(1.0, 0.7, 0.52)
const TINTE_DINOS: Color = Color(0.92, 0.74, 0.68)
const TINTE_NARANJA: Color = Color(1.0, 0.82, 0.64)
const TINTE_RUINA: Color = Color(0.72, 0.56, 0.58)

## [música, ambiente] de cada final.
const SONIDOS: Dictionary[Final, Array] = {
	Final.BUENO: [&"final_feliz", &"grillos"],
	Final.MALO: [&"final_triste", &"viento"],
	Final.POSTGAME: [&"final_feliz", &"grillos"],
	Final.RENACER: [&"final_feliz", &"pajaros"],
	Final.RUINA: [&"final_triste", &"temblor"],
}

## El ruido de fondo de cada parte del final malo.
const AMBIENTES_CAIDA: Array[StringName] = [&"lava", &"fuego", &"fuego"]

## Para las pruebas.
var tipo: Final = Final.BUENO
var terminado: bool = false


func _ready() -> void:
	super()
	tipo = _elegir_final()
	Sonido.musica(SONIDOS[tipo][0])
	Sonido.ambiente(SONIDOS[tipo][1])
	match tipo:
		Final.BUENO:
			await _volver_al_prado()
			await _panorama("atardecer", EstadoJuego.equipo, TINTE_DINOS)
			await _textos(TEXTO_GRACIAS, TEXTO_VIVE)
		Final.MALO:
			await _final_malo()
		Final.POSTGAME:
			await _volver_al_prado()
			# Los dos dinos nuevos, delante.
			var equipo: Array[DinoInstancia] = EstadoJuego.equipo.duplicate()
			equipo.reverse()
			await _panorama("naranja", equipo, TINTE_NARANJA)
			await _textos(TEXTO_HASTA_EL_FINAL, TEXTO_MUCHA_SUERTE % EstadoJuego.nombre_jugador)
		Final.RENACER:
			await _panorama("renacer", _sin_bestias(), Color.WHITE)
			await _textos(TEXTOS_RENACER[0], TEXTOS_RENACER[1])
		Final.RUINA:
			_detras_del_temblor()
			_temblar()
			await _panorama("ruina", _sin_bestias(), TINTE_RUINA)
			await _textos(TEXTOS_RUINA[0], TEXTOS_RUINA[1])
	await _esperar_aceptar()
	terminado = true
	EstadoJuego.escena_actual = EstadoJuego.ESCENA_CIMA_POSTGAME if tipo == Final.RUINA else EstadoJuego.ESCENA_POSTGAME
	EstadoJuego.guardar()
	await Transicion.cambiar_escena(ESCENA_TITULO)


func _elegir_final() -> Final:
	var malo: bool = EstadoJuego.bandera(EstadoJuego.BANDERA_FINAL_MALO)
	if EstadoJuego.bandera(EstadoJuego.BANDERA_POSTGAME_GANADO):
		return Final.RENACER if malo else Final.POSTGAME
	if EstadoJuego.bandera(EstadoJuego.BANDERA_REVANCHA_PERDIDA):
		return Final.RUINA
	return Final.MALO if malo else Final.BUENO


## El personaje vuelve al prado y se sienta junto al esqueleto mientras cae la tarde.
func _volver_al_prado() -> void:
	_poner(PRADO)
	_objeto(ESQUELETO, BASE_ESQUELETO)
	var persona: Sprite2D = _persona(FILA_ABAJO, Vector2(120, 10))
	await _fundir(0.0, 0.8)
	_escena.create_tween().tween_property(_escena, "modulate", TINTE_TARDE, 4.0)
	await _andar(persona, FILA_ABAJO, Vector2.DOWN, 5)
	await _pausa(0.5)
	_sentar(persona)
	await _pausa(2.2)
	await _fundir(1.0, 1.0)
	_vaciar()


## El lago del prado, con los dinos. Tras el final malo, es la contraparte quien se sienta,
## junto al jugador caído.
func _panorama(paisaje: String, dinos: Array[DinoInstancia], tinte: Color) -> void:
	_escena.add_child(PanoramaFinal.new(paisaje, dinos, tinte))
	var malo: bool = EstadoJuego.bandera(EstadoJuego.BANDERA_FINAL_MALO)
	_objeto(ESQUELETO, Vector2(136, 136) if malo else Vector2(136, 152)).modulate = tinte
	var sentado: Sprite2D = _persona(FILA_ESPALDA, Vector2(104 if malo else 110, 152), EstadoJuego.personaje_visible())
	sentado.modulate = tinte
	_sentar(sentado)
	if malo:
		_tendido(Vector2(134, 146)).modulate = tinte
	await _fundir(0.0, 1.4)
	await _pausa(1.0)


func _textos(grande: String, chico: String) -> void:
	var letrero: Label = _letrero(grande, 1.0, 2)
	await _mostrar(letrero)
	await _pausa(0.8)
	await _mostrar(_letrero(chico, 48.0 if letrero.get_line_count() > 1 else 26.0, 1))


func _sin_bestias() -> Array[DinoInstancia]:
	return EstadoJuego.equipo.filter(func(d: DinoInstancia) -> bool: return d.tipo() != Movimiento.TIPO_TIERRA)


## El mundo se hunde en el caos: la derrota, el volcán, la aldea y, al final, el jugador solo.
func _final_malo() -> void:
	var franja: Control = Control.new()
	franja.size = EscenaViva.VENTANA
	franja.position.y = (160.0 - franja.size.y) / 2.0
	franja.clip_contents = true
	_escena.add_child(franja)
	for parte: CaidaMundo.Parte in CaidaMundo.Parte.values():
		Sonido.ambiente(AMBIENTES_CAIDA[parte])
		var escena: CaidaMundo = CaidaMundo.new(parte)
		franja.add_child(escena)
		escena.mover(0.5)
		await _fundir(0.0, 0.4)
		await _pausa(CaidaMundo.SEGUNDOS[parte])
		await _fundir(1.0, 0.4)
		Sonido.callar_gritos()
		escena.queue_free()
	franja.queue_free()
	Sonido.ambiente(&"fuego")
	await _jugador_solo()
	_vaciar()
	Sonido.ambiente(&"viento")
	_ojos_en_la_oscuridad()
	await _mostrar(_letrero(TEXTO_CAYO, 50.0, 2))
	await _pausa(0.8)
	await _mostrar(_letrero(TEXTOS_CAYO, 82.0, 1))


## Tendido en el prado destrozado, intenta levantarse. No puede, y la oscuridad se cierra sobre él.
func _jugador_solo() -> void:
	_poner(DESTROZADO)
	_objeto(ESQUELETO, BASE_ESQUELETO)
	for sitio: Vector2 in FUEGOS:
		var llama: Llama = Llama.new()
		llama.texture = LLAMA
		llama.hframes = 4
		llama.position = sitio
		_escena.add_child(llama)
	var caido: Sprite2D = _tendido(CENTRO_CAIDO)
	var de_rodillas: Sprite2D = _persona(FILA_ABAJO, CENTRO_CAIDO + Vector2(0, 8))
	de_rodillas.region_rect.size.y = ALTO_SENTADO
	de_rodillas.offset.y = -ALTO_SENTADO
	de_rodillas.visible = false
	_escena.add_child(EscenaViva.new([]).con_ceniza())
	var oscuridad: ColorRect = ColorRect.new()
	oscuridad.size = Vector2(240, 160)
	var sombra: ShaderMaterial = ShaderMaterial.new()
	sombra.shader = Shader.new()
	sombra.shader.code = SHADER_OSCURIDAD
	sombra.set_shader_parameter(&"centro", CENTRO_CAIDO)
	oscuridad.material = sombra
	_escena.add_child(oscuridad)
	await _fundir(0.0, 0.8)
	await _pausa(1.4)
	_agitar(caido)
	await _pausa(0.9)
	caido.visible = false
	de_rodillas.visible = true
	await _pausa(1.3)
	_agitar(de_rodillas)
	await _pausa(0.6)
	Sonido.efecto(&"golpe")
	caido.visible = true
	de_rodillas.visible = false
	await _pausa(0.8)
	var cerrar: Tween = create_tween()
	cerrar.tween_method(func(radio: float) -> void: sombra.set_shader_parameter(&"radio", radio), 170.0, 16.0, 1.8)
	await _pausa(3.0)
	await _fundir(1.0, 0.8)


func _agitar(persona: Sprite2D) -> void:
	var x: float = persona.position.x
	var tween: Tween = persona.create_tween()
	for i: int in 8:
		tween.tween_property(persona, "position:x", x + (1.0 if i % 2 == 0 else -1.0), 0.05)
	tween.tween_property(persona, "position:x", x, 0.05)


## Ya no queda nada, salvo las bestias de Sekita.
func _ojos_en_la_oscuridad() -> void:
	var ceniza: EscenaViva = EscenaViva.new([]).con_ceniza()
	add_child(ceniza)   # por encima de la cortina negra
	for sitio: Vector2 in [Vector2(58, 26), Vector2(70, 26), Vector2(170, 24), Vector2(180, 25)]:
		var ojo: ColorRect = ColorRect.new()
		ojo.color = CaidaMundo.OJOS
		ojo.size = Vector2(3, 2)
		ojo.position = sitio
		ceniza.add_child(ojo)
		var parpadeo: Tween = ojo.create_tween().set_loops()
		parpadeo.tween_interval(2.6 if sitio.x < 120.0 else 3.4)
		parpadeo.tween_callback(ojo.hide)
		parpadeo.tween_interval(0.14)
		parpadeo.tween_callback(ojo.show)


## Una copia quieta del paisaje, para que al temblar no se vea el borde.
func _detras_del_temblor() -> void:
	var paisaje: TextureRect = TextureRect.new()
	paisaje.texture = load(EscenaViva.RUTA % "final_ruina")
	add_child(paisaje)
	move_child(paisaje, _escena.get_index())


## El mundo tiembla hasta el final de la escena.
func _temblar() -> void:
	var tween: Tween = _escena.create_tween().set_loops()
	for desplazamiento: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2.ZERO]:
		tween.tween_callback(_escena.set_position.bind(desplazamiento))
		tween.tween_interval(0.07)
