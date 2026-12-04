extends NivelTribu
## Nivel 3 — Ladera del volcán (GDD 7.5).
## 1. La contraparte cierra el primer paso y regala otro dino. 2. Lucía y Alfi defienden a
## Kelvin: una piedra decide a cara o cruz quién lucha; basta con vencer a uno. 3. Al vencer a
## Kelvin, los tres se van, se apaga el fuego y se abre la cueva del volcán.
## En el postgame (final bueno) los árboles están verdes, la contraparte regala uno de los dinos
## más fuertes y Josefina y Arthur dan las gracias.

const RETRATO_ALFI: Texture2D = preload("res://assets/sprites/personajes/retratos/alfi.png")
const RETRATO_LUCIA: Texture2D = preload("res://assets/sprites/personajes/retratos/lucia.png")
const RETRATO_KELVIN: Texture2D = preload("res://assets/sprites/personajes/retratos/kelvin.png")
const TEXTURA_PIEDRA: Texture2D = preload("res://assets/sprites/mapas/efectos/piedra.png")

const FONDO_VERDE: Texture2D = preload("res://assets/sprites/mapas/nivel_3_verde.png")

const CASILLA_ARTHUR: Vector2i = Vector2i(5, 4)
const CASILLA_CONTRAPARTE_POSTGAME: Vector2i = Vector2i(8, 5)
const CASILLA_CONTRAPARTE_DESPUES: Vector2i = Vector2i(5, 4)
const CASILLA_ALFI_DESPUES: Vector2i = Vector2i(8, 3)
## Al pisar una de estas casillas, Lucía y Alfi detienen al jugador.
const CASILLAS_DETENTE: Array[Vector2i] = [Vector2i(6, 4), Vector2i(7, 4), Vector2i(8, 4)]
const CARA: int = 0
const CRUZ: int = 1
## Cuadros de la piedra: cara, canto, cruz y canto.
const GIRO_PIEDRA: Array[int] = [0, 1, 2, 1]
const VUELTAS_PIEDRA: int = 4
const SEGUNDOS_PIEDRA: float = 1.1
const ALTURA_PIEDRA: float = 34.0
## Donde cae: el suelo despejado a la derecha del camino.
const CAIDA_PIEDRA: Vector2 = Vector2(156, 78)

## Textos de la historia, con la ortografía corregida.
const TEXTO_CONTRAPARTE_SOLA: String = "Qué bendito loco, me da un poco de lástima…"
const TEXTOS_CONTRAPARTE: Array[String] = [
	"¡Ey! ¿A qué hora llegaste?",
	"¡¡¿Le ganaste al Jefe Rosendo?!! ¡¡¡WOW!!!",
	"Eso merece un premio, ¿sabes qué? Escoge:",
]
const TEXTO_CONTRAPARTE_CALMA: String = "Oye, si puedes, calma a ese loco"
const TEXTOS_CONTRAPARTE_ADIOS: Array[String] = [
	"Bien, ahora sí puedes seguir tranquilo",
	TEXTO_CONTRAPARTE_CALMA,
	"Ahora ya sabes: si hablas con Josefina, ella te curará los dinos.",
]
const TEXTO_DETENTE: String = "¡DETENTE!"
const TEXTO_LUCIA_1: String = "¿No estarás pensando en interrumpir a nuestro amigo?"
const TEXTO_ALFI_1: String = "Parece que sí, jmmm…"
const TEXTO_LUCIA_2: String = "Bien, decidamos esto como adultos responsables"
const TEXTO_ALFI_2: String = "Arrojemos esta piedra: si cae cara voy yo, si cae cruz vas tú"
const TEXTOS_ALFI_RETO: Array[String] = ["Jejejeje, ¿nos toca luchar? Pues bueno"]
const TEXTOS_ALFI_GANA: Array[String] = ["¿Y así quieres enfrentar a ese loco?", "Piérdete, jajajaja"]
const TEXTOS_ALFI_PIERDE: Array[String] = ["¿Qué? ¿Ganaste?", "Bueno, es hora de que te midas de verdad."]
const TEXTOS_LUCIA_RETO: Array[String] = ["Uy, jajajaja", "Parece que tú y yo vamos a bailar", "¡¡¡¡Bien, empecemos!!!!"]
const TEXTOS_LUCIA_GANA: Array[String] = ["Jajajaja, ay no, bailas súper mal", "Mejor ve y practica un rato"]
const TEXTOS_LUCIA_PIERDE: Array[String] = ["Wow, me sorprendiste", "Qué buenos movimientos, mejor pruébate con alguien de tu calaña."]
const TEXTOS_KELVIN_SOLO: Array[String] = [
	"¡¡¡¡Jajajajaja, esooo, ARDEEEEEE!!!!",
	"¡¡¡Esto es tan lindo, sigue DracoBeast!!!",
	"Jajajajaja…",
]
const TEXTOS_KELVIN_RETO: Array[String] = [
	"Eh…",
	"¿Qué…?",
	"¿Que pare? ¿Acaso estás imbécil?",
	"¿No ves cómo esto nos divierte?",
	"Pues tendré que divertirme contigo entonces…",
]
const TEXTOS_KELVIN_ULTIMO_DINO: Array[String] = [
	"¿Qué pasa? ¿Este inútil me va a ganar? ¡¡¡¡No puede ser!!!!",
	"¡¡¡Vamos con todo Dracooooo!!!",
]
const TEXTOS_KELVIN_GANA: Array[String] = ["Jajajaja, déjame en paz, inútil", "Tengo que divertirme un buen rato", "JAJAJAJAJAJAJA"]
const TEXTOS_KELVIN_PIERDE: Array[String] = [
	"¿Pero qué? Qué raro, esto nunca pasa",
	"Pues parece que esto es perder…",
	"¿Y qué hago ahora?",
	"Me voy, aún quedan platos por quemar",
]
## Textos redactados para el juego (GDD 15.1).
const TEXTO_LUCIA_PRESENTACION: String = "Yo soy Lucía \"La Tatacoa\" Márquez."
const TEXTO_ALFI_PRESENTACION: String = "Y yo, Alfi \"El Rojo\" González."
const TEXTO_KELVIN_PRESENTACION: String = "¡Yo, Kelvin \"La Pared\" Zuleta, haré que todo esto arda!"
const TEXTOS_CONTRAPARTE_GRACIAS: Array[String] = [
	"¡%s! ¡Gracias por salvar nuestro mundo!",
	"Te lo ganaste: escoge a uno de los dinos más fuertes que hay.",
]
const TEXTO_CONTRAPARTE_SIGUE: String = "¡Cuida bien de tus dinos!"
const TEXTOS_GRACIAS: Dictionary[String, String] = {
	"Josefina": "¡Gracias por salvar el mundo! Los árboles ya están verdes otra vez.",
	"Arthur": "¡Joven, salvaste el mundo! Te lo agradeceré siempre.",
}
const TEXTOS_PIEDRA: Array[String] = ["¡Cara!", "¡Cruz!"]

## Cara o cruz. Las pruebas pueden fijar la semilla.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Para las pruebas: resultados de los combates (en orden).
var resultados_amigos: Array[int] = []
var resultados_kelvin: Array[int] = []
var ultima_piedra: int = -1

@onready var contraparte: Npc = $Entidades/Contraparte
@onready var lucia: Npc = $Entidades/Lucia
@onready var alfi: Npc = $Entidades/Alfi
@onready var kelvin: Npc = $Entidades/Kelvin
@onready var dracobeast: Interactuable = $Entidades/Dracobeast
@onready var fuego: Node2D = $Entidades/Fuego


func _ready() -> void:
	var viene_de_perder: bool = EstadoJuego.punto_entrada == PUNTO_JUNTO_JOSEFINA
	super()
	rng.randomize()
	_vestir_contraparte(contraparte)
	if EstadoJuego.bandera(EstadoJuego.BANDERA_FINAL_BUENO):
		_preparar_postgame()
		if viene_de_perder:
			_recibir_a_josefina()
		return
	arthur.queue_free()
	contraparte.accion = _hablar_con_contraparte
	lucia.presentacion = TEXTO_LUCIA_PRESENTACION
	alfi.presentacion = TEXTO_ALFI_PRESENTACION
	kelvin.presentacion = TEXTO_KELVIN_PRESENTACION
	lucia.accion = _hablar_con_amigo.bind(lucia, TEXTOS_LUCIA_PIERDE[1])
	alfi.accion = _hablar_con_amigo.bind(alfi, TEXTOS_ALFI_PIERDE[1])
	kelvin.accion = _hablar_con_kelvin
	kelvin.mirar_al_jugador = false
	kelvin.mirar(Vector2i.UP)
	if EstadoJuego.bandera(EstadoJuego.BANDERA_REGALO_NIVEL_3):
		contraparte.colocar(CASILLA_CONTRAPARTE_DESPUES, Vector2i.DOWN)
	else:
		contraparte.mirar_al_jugador = false
		contraparte.mirar(Vector2i.UP)
	if EstadoJuego.bandera(EstadoJuego.BANDERA_AMIGOS_VENCIDOS):
		alfi.colocar(CASILLA_ALFI_DESPUES, Vector2i.DOWN)
	if EstadoJuego.bandera(EstadoJuego.BANDERA_KELVIN_VENCIDO):
		_quitar_tribu()
		fuego.queue_free()
	else:
		Sonido.ambiente(&"fuego")


func _quitar_tribu() -> void:
	for nodo: Node in [kelvin, dracobeast, lucia, alfi]:
		nodo.queue_free()


# --- Postgame ---

func _preparar_postgame() -> void:
	Sonido.escena("nivel_0_prado")   # la ladera ya es verde
	($Fondo as Sprite2D).texture = FONDO_VERDE
	_quitar_tribu()
	fuego.queue_free()
	arthur.colocar(CASILLA_ARTHUR, Vector2i.DOWN)
	josefina.accion = _agradecer.bind(josefina, _hablar_con_josefina)
	arthur.accion = _agradecer.bind(arthur, _hablar_con_arthur)
	contraparte.accion = _hablar_con_contraparte_postgame
	if EstadoJuego.bandera(EstadoJuego.BANDERA_REGALO_POSTGAME):
		contraparte.colocar(CASILLA_CONTRAPARTE_POSTGAME, Vector2i.DOWN)


## Después de perder contra Sekita: Josefina explica que ya curó al equipo.
func _recibir_a_josefina() -> void:
	jugador.bloqueado = true
	while Transicion.ocupada:
		await get_tree().process_frame
	await josefina.decir(TEXTO_JOSEFINA_DERROTA)
	jugador.bloqueado = false


## La primera vez agradecen; luego ofrecen lo de siempre.
func _agradecer(p_jugador: Node, npc: Npc, despues: Callable) -> void:
	var bandera: StringName = StringName("gracias_" + npc.nombre.to_lower())
	if not EstadoJuego.bandera(bandera):
		EstadoJuego.poner_bandera(bandera)
		npc.saltar()
		await npc.decir(TEXTOS_GRACIAS[npc.nombre])
	await despues.call(p_jugador)


func _hablar_con_contraparte_postgame(_jugador: Node) -> void:
	if EstadoJuego.bandera(EstadoJuego.BANDERA_REGALO_POSTGAME):
		await contraparte.decir(TEXTO_CONTRAPARTE_SIGUE)
		return
	contraparte.saltar()
	await contraparte.decir([TEXTOS_CONTRAPARTE_GRACIAS[0] % EstadoJuego.nombre_jugador, TEXTOS_CONTRAPARTE_GRACIAS[1]])
	await _regalar_dino([], EstadoJuego.BANDERA_REGALO_POSTGAME, cartas_mas_fuertes())
	await contraparte.caminar(Vector2i.RIGHT)
	contraparte.mirar(Vector2i.DOWN)


## Dracobeast, Brontopress y Spirokraken. Si el jugador ya tiene uno, en su lugar va el más
## fuerte de su tipo que no tenga.
func cartas_mas_fuertes() -> Array[StringName]:
	var cartas: Array[StringName] = []
	for id: StringName in EstadoJuego.MAS_FUERTES:
		if EstadoJuego.tiene_dino(id):
			var otros: Array = Catalogo.especies_de_tipo(Catalogo.obtener_especie(id).tipo).filter(
					func(e: DinoEspecie) -> bool: return not EstadoJuego.tiene_dino(e.id))
			otros.sort_custom(func(a: DinoEspecie, b: DinoEspecie) -> bool: return a.total_stats > b.total_stats)
			id = otros[0].id
		cartas.append(id)
	return cartas


# --- Contraparte ---

func _hablar_con_contraparte(_jugador: Node) -> void:
	if EstadoJuego.bandera(EstadoJuego.BANDERA_REGALO_NIVEL_3):
		await contraparte.decir(TEXTO_CONTRAPARTE_CALMA)
		return
	await contraparte.decir(TEXTO_CONTRAPARTE_SOLA)
	contraparte.mirar(Vector2i.DOWN)
	await contraparte.decir(TEXTOS_CONTRAPARTE)
	await _regalar_dino([], EstadoJuego.BANDERA_REGALO_NIVEL_3)
	await contraparte.decir(TEXTOS_CONTRAPARTE_ADIOS)
	await _caminar(contraparte, Vector2i.LEFT, contraparte.casilla.x - CASILLA_CONTRAPARTE_DESPUES.x)
	await _caminar(contraparte, Vector2i.UP, contraparte.casilla.y - CASILLA_CONTRAPARTE_DESPUES.y)
	contraparte.mirar(Vector2i.DOWN)
	contraparte.mirar_al_jugador = true


# --- Lucía y Alfi ---

func _al_terminar_paso(casilla: Vector2i) -> void:
	super(casilla)
	if casilla in CASILLAS_DETENTE and not jugador.bloqueado and not EstadoJuego.equipo.is_empty() \
			and not EstadoJuego.bandera(EstadoJuego.BANDERA_AMIGOS_VENCIDOS):
		jugador.bloqueado = true
		await _luchar_con_amigos()
		jugador.bloqueado = false


func _hablar_con_amigo(_jugador: Node, amigo: Npc, texto: String) -> void:
	if EstadoJuego.bandera(EstadoJuego.BANDERA_AMIGOS_VENCIDOS):
		await amigo.decir(texto)
	else:
		await _luchar_con_amigos()


func _luchar_con_amigos() -> void:
	jugador.colocar(jugador.casilla, Vector2i.UP)
	lucia.saltar()
	alfi.saltar()
	await Dialogo.decir(TEXTO_DETENTE, "Lucía y Alfi")
	for amigo: Npc in [lucia, alfi]:
		amigo.saltar()
		await amigo.presentarse()
	for linea: Array in [[lucia, TEXTO_LUCIA_1], [alfi, TEXTO_ALFI_1], [lucia, TEXTO_LUCIA_2], [alfi, TEXTO_ALFI_2]]:
		var amigo: Npc = linea[0]
		amigo.saltar()
		await amigo.decir(linea[1])
	var piedra: Sprite2D = Sprite2D.new()
	add_child(piedra)
	ultima_piedra = await _lanzar(piedra)
	await Dialogo.decir(TEXTOS_PIEDRA[ultima_piedra])
	piedra.queue_free()
	var gana: bool = false
	if ultima_piedra == CARA:
		gana = await _luchar_con_amigo(alfi, RETRATO_ALFI, [Movimiento.TIPO_PLANTA, Movimiento.TIPO_FUEGO], [&"dracobeast"],
				TEXTOS_ALFI_RETO, TEXTOS_ALFI_PIERDE, TEXTOS_ALFI_GANA)
	else:
		gana = await _luchar_con_amigo(lucia, RETRATO_LUCIA, [Movimiento.TIPO_AGUA, Movimiento.TIPO_PLANTA], [&"spirokraken", &"brontopress"],
				TEXTOS_LUCIA_RETO, TEXTOS_LUCIA_PIERDE, TEXTOS_LUCIA_GANA)
	if not gana:
		await _reaparecer_junto_a_josefina()
		return
	EstadoJuego.poner_bandera(EstadoJuego.BANDERA_AMIGOS_VENCIDOS)
	await _caminar(alfi, Vector2i.RIGHT, CASILLA_ALFI_DESPUES.x - alfi.casilla.x)
	alfi.mirar(Vector2i.DOWN)


func _luchar_con_amigo(amigo: Npc, retrato: Texture2D, tipos: Array[String], excluidas: Array[StringName],
		reto: Array[String], pierde: Array[String], gana: Array[String]) -> bool:
	amigo.saltar()
	await amigo.decir(reto)
	var resultado: int = await _combatir(EstadoJuego.crear_equipo_de_tipos(tipos, excluidas), {
		"modo_ia": IaRival.MODO_ENTRENADOR,
		"nombre_entrenador": amigo.nombre,
		"quien": amigo.nombre,
		"retrato_entrenador": retrato,
		"premios_victoria": [pierde[0], pierde[1], {"monedas": Balance.MONEDAS_VICTORIA}],
		"textos_derrota": gana,
	})
	resultados_amigos.append(resultado)
	return resultado == MotorCombate.Resultado.VICTORIA


## Alfi lanza la piedra, que gira en el aire y cae mostrando el resultado (50 %).
func _lanzar(piedra: Sprite2D) -> int:
	var lado: int = rng.randi_range(CARA, CRUZ)
	Sonido.suceso(&"piedra")
	piedra.texture = TEXTURA_PIEDRA
	piedra.hframes = 3
	piedra.z_index = 1
	var mano: Vector2 = alfi.position + Vector2(8, -8)
	# Termina justo en el cuadro del lado que tocó.
	var pasos: int = VUELTAS_PIEDRA * GIRO_PIEDRA.size() + (0 if lado == CARA else 2)
	var volar: Callable = func(t: float) -> void:
		piedra.position = (mano.lerp(CAIDA_PIEDRA, t) - Vector2(0, sin(t * PI) * ALTURA_PIEDRA)).round()
		piedra.frame = GIRO_PIEDRA[roundi(t * pasos) % GIRO_PIEDRA.size()]
	var tween: Tween = create_tween()
	tween.tween_method(volar, 0.0, 1.0, SEGUNDOS_PIEDRA)
	await tween.finished
	await get_tree().create_timer(0.4).timeout
	return lado


# --- Kelvin ---

func _hablar_con_kelvin(_jugador: Node) -> void:
	if EstadoJuego.equipo.is_empty():
		return
	kelvin.saltar()
	await kelvin.decir(TEXTOS_KELVIN_SOLO)
	kelvin.mirar(jugador.casilla - kelvin.casilla)
	await kelvin.decir(TEXTOS_KELVIN_RETO)
	var premios: Array = []
	premios.append_array(TEXTOS_KELVIN_PIERDE)
	premios.append({"monedas": Balance.MONEDAS_LIDER})
	var resultado: int = await _combatir(EstadoJuego.crear_equipo_kelvin(), {
		"modo_ia": IaRival.MODO_LIDER,
		"nombre_entrenador": "Kelvin",
		"quien": kelvin.nombre,
		"retrato_entrenador": RETRATO_KELVIN,
		"textos_entre_dinos": {2: TEXTOS_KELVIN_ULTIMO_DINO},
		"premios_victoria": premios,
		"textos_derrota": TEXTOS_KELVIN_GANA,
	})
	resultados_kelvin.append(resultado)
	if resultado != MotorCombate.Resultado.VICTORIA:
		kelvin.mirar(Vector2i.UP)
		await _reaparecer_junto_a_josefina()
		return
	EstadoJuego.poner_bandera(EstadoJuego.BANDERA_KELVIN_VENCIDO)
	await _se_van()


## Los tres y el Dracobeast se van (con un fundido, porque el jugador les tapa el paso) y
## luego se apaga el fuego.
func _se_van() -> void:
	await Transicion.a_negro()
	# Se borran al final: si Kelvin desaparece a mitad de su conversación, esta no termina.
	for nodo: Node2D in [kelvin, dracobeast, lucia, alfi]:
		nodo.visible = false
	await get_tree().create_timer(0.3).timeout
	await Transicion.desde_negro()
	Sonido.ambiente(&"viento")
	Sonido.suceso(&"apagar")
	for hijo: Node in fuego.get_children():
		if hijo is Llama:
			hijo.apagar()
	await get_tree().create_timer(Llama.SEGUNDOS_APAGAR).timeout
	fuego.queue_free()
	_quitar_tribu()
