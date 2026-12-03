extends NivelTribu
## Nivel 2 — Tribu de los Tesos (GDD 7.4).
## 1. Al entrar por primera vez, la contraparte (Rasputia o Genaro) regala un dino.
## 2. Al hablar con Rosendo, un subordinado se acerca a pelear. 3. Después se puede retar al
## jefe de una vez o curarse antes (queda guardado). 4. Al vencer a Rosendo, él y sus 5
## hombres se van por la salida norte. Al perder, el jugador reaparece junto a Josefina.

const ESCENA_REGALO: PackedScene = preload("res://scenes/ui/elegir_inicial.tscn")
## La contraparte usa el sprite del personaje que el jugador no eligió.
const TEXTURAS_CONTRAPARTE: Dictionary[String, Texture2D] = {
	"hombre": preload("res://assets/sprites/personajes/mujer.png"),
	"mujer": preload("res://assets/sprites/personajes/hombre.png"),
}
const RETRATO_ROSENDO: Texture2D = preload("res://assets/sprites/personajes/retratos/rosendo.png")
const RETRATO_SUBORDINADO: Texture2D = preload("res://assets/sprites/personajes/retratos/subordinado.png")

const EXCLUIDAS_REGALO: Array[StringName] = [&"brontopress", &"spirokraken", &"dracobeast"]
const SI_NO: PackedStringArray = ["SÍ", "NO"]
const CASILLA_CONTRAPARTE: Vector2i = Vector2i(4, 5)
## Según dónde esté el jugador al hablar con Rosendo: qué subordinado sale y cuántas casillas baja.
const SALIDA_SUBORDINADO: Dictionary[Vector2i, Array] = {
	Vector2i(7, 3): [3, 2],
	Vector2i(6, 2): [0, 1],
	Vector2i(8, 2): [4, 1],
}

## Textos copiados tal cual de la historia.
const TEXTO_CONTRAPARTE_LLAMA: String = "Oye!"
const TEXTOS_CONTRAPARTE: Array[String] = [
	"Escuche que venciste a Steller, que orgullo!!!",
	"Por esta hazaña te recompensare con lo siguiente:",
]
const TEXTOS_CONTRAPARTE_ADIOS: Array[String] = [
	"Bien, cuídalo este es un dino valioso.",
	"Pues bueno, me piro vampiro!!",
]
const TEXTOS_SUBORDINADOS: Array[String] = [
	"Si quieres pasar habla con el Jefe",
	"Aunque no es de muchas palabras",
	"Jajajajaja",
]
const TEXTOS_ALBEIRO: Array[String] = [
	"Sabias que existen dos bestias mas poderosas que el resto, pero no son dinosaurios",
	"Que loco no?",
]
const TEXTOS_ROSENDO_SALUDO: Array[String] = [
	"Hola Stunky, a donde tan feo hoy?",
	"Que? Quieres pasar? Jajajajaja",
	"Para ello tendrás que vencerme, crees poder hacerlo?",
	"Meh, ni para que me desgasto, guardias el que quiera venga y patee fuera del mapa a este perdedor.",
]
const TEXTOS_SUBORDINADO_RETO: Array[String] = [
	"Jajajaja con que quieres retar al jefe?",
	"Bueno primero prueba a luchar conmigo.",
]
const TEXTOS_SUBORDINADO_GANA: Array[String] = ["Espabila tonto, así no podrás con ninguno de nosotros jajajaja"]
const TEXTOS_SUBORDINADO_PIERDE: Array[String] = ["Pero que?", "Oh no! El jefe me castigara por esto."]
const TEXTOS_ROSENDO_RETO: Array[String] = [
	"A ver, a ver, a ver, ¿enserio derrotaste a mi subordinado?",
	"Pareces ser mejor de lo que pensaba…",
	"Pues prepárate porque esto hasta ahora empieza",
]
const TEXTOS_ROSENDO_ENTRE_DINOS: Array[String] = ["Con que ya venciste a uno eh?", "A ver si esto es de tu talla"]
const TEXTOS_ROSENDO_GANA: Array[String] = ["Jajajaja aun te falta", "Ve a entrenar y no me molestes"]
const TEXTOS_ROSENDO_PIERDE: Array[String] = ["Imposible", "Yo nunca pierdoooo!!!!"]
## Textos redactados para el juego (GDD 15.1).
const TEXTO_SE_UNE: String = "¡%s se une a tu equipo!"
const TEXTO_PREGUNTA_JEFE: String = "¿Quieres retar ahora al Jefe Rosendo?"
const TEXTO_SALIDA_OESTE: String = "Este camino se aleja de tu aventura. Hay que seguir hacia arriba."

## Para las pruebas: resultados de los combates (en orden) y si la contraparte está hablando.
var resultados_subordinado: Array[int] = []
var resultados_rosendo: Array[int] = []
var en_escena: bool = false

@onready var albeiro: Npc = $Entidades/Albeiro
@onready var rosendo: Npc = $Entidades/Rosendo
@onready var contraparte: Npc = $Entidades/Contraparte
@onready var subordinados: Array[Npc] = [
	$Entidades/Subordinado1, $Entidades/Subordinado2, $Entidades/Subordinado3,
	$Entidades/Subordinado4, $Entidades/Subordinado5,
]


func _ready() -> void:
	super()
	albeiro.textos = PackedStringArray(TEXTOS_ALBEIRO)
	rosendo.accion = _hablar_con_rosendo
	for subordinado: Npc in subordinados:
		subordinado.textos = PackedStringArray(TEXTOS_SUBORDINADOS)
	var salida_oeste: Salida = $Salidas/SalidaOeste
	salida_oeste.activa = false
	salida_oeste.mensaje_bloqueada = TEXTO_SALIDA_OESTE
	if EstadoJuego.bandera(EstadoJuego.BANDERA_ROSENDO_VENCIDO):
		rosendo.queue_free()
		for subordinado: Npc in subordinados:
			subordinado.queue_free()
	if EstadoJuego.bandera(EstadoJuego.BANDERA_REGALO_NIVEL_2):
		contraparte.queue_free()
	else:
		_escena_contraparte()


# --- Contraparte ---

func _escena_contraparte() -> void:
	en_escena = true
	jugador.bloqueado = true
	contraparte.sprite.texture = TEXTURAS_CONTRAPARTE.get(EstadoJuego.personaje, TEXTURAS_CONTRAPARTE["hombre"])
	contraparte.colocar(CASILLA_CONTRAPARTE, Vector2i.RIGHT)
	while Transicion.ocupada:
		await get_tree().process_frame
	await Dialogo.decir(TEXTO_CONTRAPARTE_LLAMA)
	while jugador.casilla.y > CASILLA_CONTRAPARTE.y + 1:  # hasta el cruce: abajo los taparía el texto
		await jugador.paso_forzado(Vector2i.UP)
	await _caminar(contraparte, Vector2i.RIGHT, jugador.casilla.x - contraparte.casilla.x)
	contraparte.mirar(Vector2i.DOWN)
	await Dialogo.decir(TEXTOS_CONTRAPARTE)
	await _regalar_dino()
	await Dialogo.decir(TEXTOS_CONTRAPARTE_ADIOS)
	await _caminar(contraparte, Vector2i.LEFT, contraparte.casilla.x + 2)
	contraparte.queue_free()
	jugador.bloqueado = false
	en_escena = false


func _regalar_dino() -> void:
	var pantalla: ElegirInicial = ESCENA_REGALO.instantiate()
	add_child(pantalla)
	var id: StringName = await pantalla.elegir(sortear_regalo(EXCLUIDAS_REGALO))
	EstadoJuego.poner_bandera(EstadoJuego.BANDERA_REGALO_NIVEL_2)
	if EstadoJuego.agregar_dino(id):
		await Dialogo.decir(TEXTO_SE_UNE % Catalogo.obtener_especie(id).nombre.to_upper())
	pantalla.queue_free()


func _caminar(npc: Npc, direccion: Vector2i, casillas: int) -> void:
	for i: int in casillas:
		await npc.caminar(direccion)


# --- Rosendo y sus hombres ---

func _hablar_con_rosendo(_jugador: Node) -> void:
	if EstadoJuego.equipo.is_empty():
		return
	if not EstadoJuego.bandera(EstadoJuego.BANDERA_SUBORDINADO_VENCIDO):
		await Dialogo.decir(TEXTOS_ROSENDO_SALUDO)
		if not await _luchar_con_subordinado():
			return
		if await Dialogo.preguntar(TEXTO_PREGUNTA_JEFE, SI_NO) != 0:
			return
	await _luchar_con_rosendo()


## Un subordinado se pone al lado del jugador, pelea y vuelve a su sitio. True si el jugador gana.
func _luchar_con_subordinado() -> bool:
	var salida: Array = SALIDA_SUBORDINADO.get(jugador.casilla, SALIDA_SUBORDINADO[Vector2i(7, 3)])
	var subordinado: Npc = subordinados[salida[0]]
	var sitio: Vector2i = subordinado.casilla
	await _caminar(subordinado, Vector2i.DOWN, salida[1])
	var hacia_jugador: Vector2i = Vector2i.LEFT if jugador.casilla.x < subordinado.casilla.x else Vector2i.RIGHT
	subordinado.mirar(hacia_jugador)
	jugador.colocar(jugador.casilla, -hacia_jugador)
	await Dialogo.decir(TEXTOS_SUBORDINADO_RETO)
	var resultado: int = await _combatir(EstadoJuego.crear_equipo_subordinado(), {
		"modo_ia": IaRival.MODO_ENTRENADOR,
		"nombre_entrenador": "El subordinado",
		"retrato_entrenador": RETRATO_SUBORDINADO,
		"premios_victoria": [TEXTOS_SUBORDINADO_PIERDE[0], TEXTOS_SUBORDINADO_PIERDE[1], {"monedas": Balance.MONEDAS_VICTORIA}],
		"textos_derrota": TEXTOS_SUBORDINADO_GANA,
	})
	resultados_subordinado.append(resultado)
	if resultado != MotorCombate.Resultado.VICTORIA:
		subordinado.colocar(sitio, Vector2i.DOWN)
		rosendo.mirar(Vector2i.DOWN)
		await _reaparecer_junto_a_josefina()
		return false
	EstadoJuego.poner_bandera(EstadoJuego.BANDERA_SUBORDINADO_VENCIDO)
	await _caminar(subordinado, Vector2i.UP, salida[1])
	subordinado.mirar(Vector2i.DOWN)
	jugador.colocar(jugador.casilla, rosendo.casilla - jugador.casilla)
	return true


func _luchar_con_rosendo() -> void:
	await Dialogo.decir(TEXTOS_ROSENDO_RETO)
	var resultado: int = await _combatir(EstadoJuego.crear_equipo_rosendo(), {
		"modo_ia": IaRival.MODO_LIDER,
		"nombre_entrenador": "El Jefe Rosendo",
		"retrato_entrenador": RETRATO_ROSENDO,
		"textos_entre_dinos": {1: TEXTOS_ROSENDO_ENTRE_DINOS},
		"premios_victoria": [TEXTOS_ROSENDO_PIERDE[0], TEXTOS_ROSENDO_PIERDE[1], {"monedas": Balance.MONEDAS_LIDER}],
		"textos_derrota": TEXTOS_ROSENDO_GANA,
	})
	resultados_rosendo.append(resultado)
	if resultado != MotorCombate.Resultado.VICTORIA:
		rosendo.mirar(Vector2i.DOWN)
		await _reaparecer_junto_a_josefina()
		return
	EstadoJuego.poner_bandera(EstadoJuego.BANDERA_ROSENDO_VENCIDO)
	for subordinado: Npc in subordinados:
		_marcharse(subordinado)
	await _marcharse(rosendo)


## Sale caminando por arriba de la pantalla.
func _marcharse(npc: Npc) -> void:
	await _caminar(npc, Vector2i.UP, npc.casilla.y + 1)
	npc.queue_free()
