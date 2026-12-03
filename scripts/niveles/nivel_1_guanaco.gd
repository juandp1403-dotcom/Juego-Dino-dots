extends NivelTribu
## Nivel 1 — Tribu Guanaco (GDD 7.2).
## Arthur (tienda) y Josefina (curar) junto a sus tiendas de pieles; Steller tapa la
## salida norte y, al perder, se corre una casilla a la izquierda (queda guardado).
## Si el jugador pierde contra Steller: pantalla en negro, −15 monedas, equipo curado y
## reaparece junto a Josefina (GDD 11.3).

const ESCENA_TIENDA: PackedScene = preload("res://scenes/ui/tienda.tscn")

## Steller se aparta una casilla a la izquierda (al hueco entre el cráneo y el arbusto).
const CASILLA_STELLER: Vector2i = Vector2i(7, 1)
const CASILLA_STELLER_APARTADO: Vector2i = Vector2i(6, 1)

## La historia dice que Arthur saluda, pero no escribe el saludo: textos del juego (GDD 15.1).
const TEXTO_ARTHUR_PRESENTACION: String = "¡Hola, joven! Soy Arthur, el alquimista de la tribu Guanaco."
const TEXTO_ARTHUR_SALUDO: String = "¡Hola otra vez, joven!"
const TEXTO_ARTHUR_PREGUNTA: String = "¿Qué quieres?"
const OPCIONES_ARTHUR: PackedStringArray = ["COMPRAR", "SALIR"]
const TEXTO_ARTHUR_ADIOS: String = "¡Vuelve cuando quieras!"
## Textos de Steller: copiados tal cual de la historia.
const TEXTOS_STELLER_RETO: Array[String] = [
	"Soy Steller líder de la tribu Guanaco, me especializo en el tipo planta.",
	"Que dices estas listo para probar tu fuerza? Pues adelante!!!!!!",
]
const TEXTO_STELLER_VICTORIA_1: String = "Wow si que eres fuerte, de seguro eres un líder nato."
const TEXTO_STELLER_VICTORIA_2: String = "Jajajaja he perdido, por eso te entrego esto: Super pocion"
const TEXTO_STELLER_SUERTE: String = "Suerte en tu viaje guerrero."
const RETRATO_STELLER: Texture2D = preload("res://assets/sprites/personajes/retratos/steller.png")
const TEXTOS_CARTEL: Array[String] = ["TRIBU GUANACO", "Al norte: tierras sin explorar."]

## Para las pruebas: resultados de los combates contra Steller (en orden).
var resultados_steller: Array[int] = []

@onready var arthur: Npc = $Entidades/Arthur
@onready var steller: Npc = $Entidades/Steller
@onready var cartel: Interactuable = $Entidades/Cartel
@onready var salida_norte: Salida = $Salidas/SalidaNorte


func _ready() -> void:
	super()
	arthur.presentacion = TEXTO_ARTHUR_PRESENTACION
	arthur.accion = _hablar_con_arthur
	steller.accion = _hablar_con_steller
	cartel.textos = PackedStringArray(TEXTOS_CARTEL)
	if EstadoJuego.bandera(EstadoJuego.BANDERA_STELLER_VENCIDO):
		steller.colocar(CASILLA_STELLER_APARTADO, Vector2i.DOWN)


func _hablar_con_arthur(_jugador: Node) -> void:
	if not await arthur.presentarse():
		await arthur.decir(TEXTO_ARTHUR_SALUDO)
	var eleccion: int = await arthur.preguntar(TEXTO_ARTHUR_PREGUNTA, OPCIONES_ARTHUR)
	if eleccion == 0:
		var tienda: Tienda = ESCENA_TIENDA.instantiate()
		tienda.vendedor = arthur.nombre
		add_child(tienda)
		await tienda.abrir([
			{"id": Objetos.POCION, "precio": Balance.PRECIO_POCION},
			{"id": Objetos.HIERBA, "precio": Balance.PRECIO_HIERBA},
		] as Array[Dictionary])
		tienda.queue_free()
	await arthur.decir(TEXTO_ARTHUR_ADIOS)


func _hablar_con_steller(_jugador: Node) -> void:
	if EstadoJuego.bandera(EstadoJuego.BANDERA_STELLER_VENCIDO):
		await steller.decir(TEXTO_STELLER_SUERTE)
		return
	if EstadoJuego.equipo.is_empty():
		return
	await steller.decir(TEXTOS_STELLER_RETO)
	var opciones: Dictionary = {
		"modo_ia": IaRival.MODO_LIDER,
		"nombre_entrenador": "Steller",
		"quien": steller.nombre,
		"retrato_entrenador": RETRATO_STELLER,
		"premios_victoria": [
			TEXTO_STELLER_VICTORIA_1,
			TEXTO_STELLER_VICTORIA_2,
			{"objeto": Objetos.SUPERPOCION},
			{"monedas": Balance.MONEDAS_LIDER},
			TEXTO_STELLER_SUERTE,
		],
	}
	var resultado: int = await _combatir(EstadoJuego.crear_equipo_steller(), opciones)
	resultados_steller.append(resultado)
	if resultado == MotorCombate.Resultado.VICTORIA:
		EstadoJuego.poner_bandera(EstadoJuego.BANDERA_STELLER_VENCIDO)
		await steller.caminar(Vector2i.LEFT)
		steller.mirar(Vector2i.DOWN)
	else:
		steller.mirar(Vector2i.DOWN)
		await _reaparecer_junto_a_josefina()
