extends Nivel
## Nivel 4 — Cueva del volcán (GDD 7.6). Sin combates: se atraviesa en zigzag. Albeiro espera
## en la entrada de la cima y se aparta. Como allí no hay vuelta atrás, la salida pregunta antes.

const CASILLA_ALBEIRO_DESPUES: Vector2i = Vector2i(8, 1)
## Desde aquí (frente a la entrada de la cima), Albeiro empieza a hablar.
const CASILLAS_LLEGADA: Array[Vector2i] = [Vector2i(7, 2), Vector2i(6, 1), Vector2i(8, 1)]

## Textos copiados tal cual de la historia.
const TEXTOS_ALBEIRO: Array[String] = [
	"Bien ya estamos aquí, más adelante estarán las leyendas que rigen este mundo",
	"¡¡¡¡Vamos, hazte con uno de ellos!!!!",
]
## Pregunta aprobada por el autor (GDD 7.6).
const TEXTO_SIN_VUELTA: String = "Más adelante no habrá vuelta atrás. ¿Quieres seguir?"
const SI_NO: PackedStringArray = ["SÍ", "NO"]

@onready var albeiro: Npc = $Entidades/Albeiro
@onready var salida_norte: Salida = $Salidas/SalidaNorte


func _ready() -> void:
	super()
	albeiro.accion = _hablar_con_albeiro
	if EstadoJuego.bandera(EstadoJuego.BANDERA_ALBEIRO_CUEVA):
		albeiro.colocar(CASILLA_ALBEIRO_DESPUES, Vector2i.DOWN)


func _al_terminar_paso(casilla: Vector2i) -> void:
	super(casilla)
	if casilla in CASILLAS_LLEGADA and not jugador.bloqueado and not EstadoJuego.bandera(EstadoJuego.BANDERA_ALBEIRO_CUEVA):
		jugador.bloqueado = true
		jugador.colocar(casilla, albeiro.casilla - casilla)
		albeiro.mirar(casilla - albeiro.casilla)
		await _hablar_con_albeiro(jugador)
		jugador.bloqueado = false


func _hablar_con_albeiro(_jugador: Node) -> void:
	if EstadoJuego.bandera(EstadoJuego.BANDERA_ALBEIRO_CUEVA):
		await albeiro.decir(TEXTOS_ALBEIRO[1])
		return
	albeiro.saltar()
	await albeiro.decir(TEXTOS_ALBEIRO)
	EstadoJuego.poner_bandera(EstadoJuego.BANDERA_ALBEIRO_CUEVA)
	var lado: Vector2i = CASILLA_ALBEIRO_DESPUES - albeiro.casilla
	if jugador.casilla == CASILLA_ALBEIRO_DESPUES:
		lado = -lado   # el jugador está justo ahí: se aparta al otro lado
	await albeiro.caminar(lado)
	albeiro.mirar(Vector2i.DOWN)


func _al_pisar_salida(salida: Node) -> void:
	if salida != salida_norte:
		super(salida)
		return
	jugador.bloqueado = true
	if await Dialogo.preguntar(TEXTO_SIN_VUELTA, SI_NO) == 0:
		super(salida)
		return
	await jugador.paso_forzado(Vector2i.DOWN)
	jugador.bloqueado = false
