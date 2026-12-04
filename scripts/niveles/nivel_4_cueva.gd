extends Nivel
## Nivel 4 — Cueva del volcán (GDD 7.6). Sin combates: se atraviesa en zigzag. Albeiro espera
## en la entrada de la cima y se aparta. Como allí no hay vuelta atrás, la salida pregunta antes.
## En el postgame la salida lleva a su propia cima, sin preguntar. Con el final bueno, Albeiro
## vuelve a hablar; con el malo, está tendido junto a la entrada.

const CASILLA_ALBEIRO_DESPUES: Vector2i = Vector2i(8, 1)
## Desde aquí (frente a la entrada de la cima), Albeiro empieza a hablar.
const CASILLAS_LLEGADA: Array[Vector2i] = [Vector2i(7, 2), Vector2i(6, 1), Vector2i(8, 1)]

## Textos de la historia, con la ortografía corregida.
const TEXTOS_ALBEIRO: Array[String] = [
	"Bien, ya estamos aquí, más adelante estarán las leyendas que rigen este mundo",
	"¡¡¡¡Vamos, hazte con uno de ellos!!!!",
]
const TEXTOS_ALBEIRO_POSTGAME: Array[String] = [
	"Hola, %s, tiempo sin verte",
	"¿Vienes a visitar a las leyendas?",
	"…",
	"¿Qué?",
	"¿Otro legendario?",
	"…",
	"Eso explica por qué él también volvió…",
]
const TEXTO_ALBEIRO_SUERTE: String = "Suerte…"
const TEXTOS_ALBEIRO_FRIO: Array[String] = ["Llegué tarde…", "Ya está frío…", "(Obtuviste una superpoción)", "…"]
## Textos redactados para el juego (GDD 15.1).
const TEXTO_SUPERPOCION: String = "¡Recibiste una SUPERPOCIÓN!"
const TEXTO_NO_VOLVER: String = "Atrás solo queda un mundo destrozado. ¡Hay que detener a Sekita!"
## Pregunta aprobada por el autor (GDD 7.6).
const TEXTO_SIN_VUELTA: String = "Más adelante no habrá vuelta atrás. ¿Quieres seguir?"
const SI_NO: PackedStringArray = ["SÍ", "NO"]

@onready var albeiro: Npc = $Entidades/Albeiro
@onready var salida_norte: Salida = $Salidas/SalidaNorte
@onready var salida_sur: Salida = $Salidas/SalidaSur

## La que marca si Albeiro ya habló (en la historia o en el postgame).
var _bandera_albeiro: StringName = EstadoJuego.BANDERA_ALBEIRO_CUEVA
var _final_bueno: bool = EstadoJuego.bandera(EstadoJuego.BANDERA_FINAL_BUENO)
var _final_malo: bool = EstadoJuego.bandera(EstadoJuego.BANDERA_FINAL_MALO)


func _ready() -> void:
	super()
	albeiro.accion = _hablar_con_albeiro
	if _final_bueno or _final_malo:
		_bandera_albeiro = EstadoJuego.BANDERA_ALBEIRO_POSTGAME
		salida_norte.destino = EstadoJuego.ESCENA_CIMA_POSTGAME
	if _final_malo:
		_tender_a_albeiro()
	elif EstadoJuego.bandera(_bandera_albeiro):
		albeiro.colocar(CASILLA_ALBEIRO_DESPUES, Vector2i.DOWN)


func _tender_a_albeiro() -> void:
	albeiro.colocar(CASILLA_ALBEIRO_DESPUES, Vector2i.DOWN)
	albeiro.mirar_al_jugador = false
	albeiro.accion = _revisar_a_albeiro
	albeiro.sprite.rotation = PI / 2.0
	salida_sur.activa = false
	salida_sur.mensaje_bloqueada = TEXTO_NO_VOLVER


func _revisar_a_albeiro(_jugador: Node) -> void:
	var quien: String = EstadoJuego.nombre_visible()
	if EstadoJuego.bandera(_bandera_albeiro):
		await Dialogo.decir(TEXTOS_ALBEIRO_FRIO[3], quien)
		return
	EstadoJuego.poner_bandera(_bandera_albeiro)
	await Dialogo.decir(TEXTOS_ALBEIRO_FRIO.slice(0, 2), quien)
	EstadoJuego.agregar_objeto(Objetos.SUPERPOCION)
	await Dialogo.decir(TEXTOS_ALBEIRO_FRIO[2])
	await Dialogo.decir(TEXTOS_ALBEIRO_FRIO[3], quien)


func _al_terminar_paso(casilla: Vector2i) -> void:
	super(casilla)
	if casilla in CASILLAS_LLEGADA and not jugador.bloqueado and not _final_malo and not EstadoJuego.bandera(_bandera_albeiro):
		jugador.bloqueado = true
		jugador.colocar(casilla, albeiro.casilla - casilla)
		albeiro.mirar(casilla - albeiro.casilla)
		await _hablar_con_albeiro(jugador)
		jugador.bloqueado = false


func _hablar_con_albeiro(_jugador: Node) -> void:
	if EstadoJuego.bandera(_bandera_albeiro):
		await albeiro.decir(TEXTO_ALBEIRO_SUERTE if _final_bueno else TEXTOS_ALBEIRO[1])
		return
	albeiro.saltar()
	if _final_bueno:
		await albeiro.decir(TEXTOS_ALBEIRO_POSTGAME.map(func(t: String) -> String: return t.replace("%s", EstadoJuego.nombre_jugador)))
		await albeiro.decir(TEXTO_ALBEIRO_SUERTE)
		EstadoJuego.agregar_objeto(Objetos.SUPERPOCION)
		await Dialogo.decir(TEXTO_SUPERPOCION)
	else:
		await albeiro.decir(TEXTOS_ALBEIRO)
	EstadoJuego.poner_bandera(_bandera_albeiro)
	var lado: Vector2i = CASILLA_ALBEIRO_DESPUES - albeiro.casilla
	if jugador.casilla == CASILLA_ALBEIRO_DESPUES:
		lado = -lado   # el jugador está justo ahí: se aparta al otro lado
	await albeiro.caminar(lado)
	albeiro.mirar(Vector2i.DOWN)


func _al_pisar_salida(salida: Node) -> void:
	if salida != salida_norte or _final_bueno or _final_malo:
		super(salida)
		return
	jugador.bloqueado = true
	if await Dialogo.preguntar(TEXTO_SIN_VUELTA, SI_NO) == 0:
		super(salida)
		return
	await jugador.paso_forzado(Vector2i.DOWN)
	jugador.bloqueado = false
