class_name CinematicaFinal
extends Cinematica
## Los finales: los dos de la historia (GDD 7.8) y los tres del postgame (GDD 15.1), según las
## banderas. Al terminar vuelven al título y dejan guardado por dónde sigue "Continuar".

enum Final { BUENO, MALO, POSTGAME, RENACER, RUINA }

const ESCENA_TITULO: String = "res://scenes/ui/titulo.tscn"
const ATARDECER: Texture2D = preload("res://assets/sprites/cinematica/final_atardecer.png")
const NARANJA: Texture2D = preload("res://assets/sprites/cinematica/final_naranja.png")
const RENACER: Texture2D = preload("res://assets/sprites/cinematica/final_renacer.png")
const RUINA: Texture2D = preload("res://assets/sprites/cinematica/final_ruina.png")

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
## Sitio de cada dino en los panoramas: centro y base. Todos miran hacia el sol. Los que pasan
## de CERCA quedan más lejos, a la mitad de tamaño, para no taparlo.
const SITIOS: Array[Vector2] = [Vector2(42, 146), Vector2(198, 146), Vector2(92, 112), Vector2(154, 112), Vector2(122, 121)]
const CERCA: int = 2

## [música, ambiente] de cada final.
const SONIDOS: Dictionary[Final, Array] = {
	Final.BUENO: [&"final_feliz", &"grillos"],
	Final.MALO: [&"final_triste", &"viento"],
	Final.POSTGAME: [&"final_feliz", &"grillos"],
	Final.RENACER: [&"final_feliz", &"pajaros"],
	Final.RUINA: [&"final_triste", &"temblor"],
}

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
			await _panorama(ATARDECER, EstadoJuego.equipo, TINTE_DINOS)
			await _textos(TEXTO_GRACIAS, TEXTO_VIVE)
		Final.MALO:
			await _final_malo()
		Final.POSTGAME:
			await _volver_al_prado()
			# Los dos dinos nuevos, delante.
			var equipo: Array[DinoInstancia] = EstadoJuego.equipo.duplicate()
			equipo.reverse()
			await _panorama(NARANJA, equipo, TINTE_NARANJA)
			await _textos(TEXTO_HASTA_EL_FINAL, TEXTO_MUCHA_SUERTE % EstadoJuego.nombre_jugador)
		Final.RENACER:
			await _panorama(RENACER, _sin_bestias(), Color.WHITE)
			await _textos(TEXTOS_RENACER[0], TEXTOS_RENACER[1])
		Final.RUINA:
			_temblar()
			await _panorama(RUINA, _sin_bestias(), TINTE_RUINA)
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


## El prado visto de lado, con los dinos. Tras el final malo, es la contraparte quien se sienta,
## junto al jugador caído.
func _panorama(fondo: Texture2D, dinos: Array[DinoInstancia], tinte: Color) -> void:
	_poner(fondo)
	for i: int in range(mini(dinos.size(), SITIOS.size()) - 1, -1, -1):
		var textura: Texture2D = dinos[i].especie.sprite_frente
		var dino: Sprite2D = _objeto(textura if i < CERCA else _a_la_mitad(textura), SITIOS[i])
		dino.flip_h = SITIOS[i].x < 120.0
		dino.modulate = tinte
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


## El prado destrozado, el personaje tendido junto al esqueleto y la oscuridad.
func _final_malo() -> void:
	_poner(DESTROZADO)
	_objeto(ESQUELETO, BASE_ESQUELETO)
	_tendido(CENTRO_CAIDO)
	await _fundir(0.0, 1.6)
	await _pausa(2.5)
	await _fundir(1.0, 3.0)
	await _pausa(0.6)
	await _mostrar(_letrero(TEXTO_CAYO, 50.0, 2))
	await _pausa(0.8)
	await _mostrar(_letrero(TEXTOS_CAYO, 82.0, 1))


## El mundo tiembla hasta el final de la escena.
func _temblar() -> void:
	var tween: Tween = _escena.create_tween().set_loops()
	for desplazamiento: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2.ZERO]:
		tween.tween_callback(_escena.set_position.bind(desplazamiento))
		tween.tween_interval(0.07)
