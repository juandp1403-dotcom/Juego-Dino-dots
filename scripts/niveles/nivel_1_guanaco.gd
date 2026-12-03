extends Nivel
## Nivel 1 — Tribu Guanaco (GDD 7.2).
## Arthur (tienda) y Josefina (curar) junto a sus tiendas de pieles; Steller tapa la
## salida norte y, al perder, se corre una casilla a la izquierda (queda guardado).
## Si el jugador pierde contra Steller: pantalla en negro, −15 monedas, equipo curado y
## reaparece junto a Josefina (GDD 11.3).

const ESCENA_COMBATE: PackedScene = preload("res://scenes/combate/pantalla_combate.tscn")
const ESCENA_TIENDA: PackedScene = preload("res://scenes/ui/tienda.tscn")

const PUNTO_JUNTO_JOSEFINA: StringName = &"JuntoJosefina"
## Steller se aparta una casilla a la izquierda (al hueco entre el cráneo y el arbusto).
const CASILLA_STELLER: Vector2i = Vector2i(7, 1)
const CASILLA_STELLER_APARTADO: Vector2i = Vector2i(6, 1)

## Saludos de Arthur y Josefina: la historia dice que saludan, pero no escribe el saludo.
## Se redactaron para el juego (GDD 15.1).
const TEXTO_ARTHUR_SALUDO: String = "¡Hola, joven! Soy Arthur, el alquimista de la tribu Guanaco."
const TEXTO_ARTHUR_PREGUNTA: String = "¿Qué quieres?"
const OPCIONES_ARTHUR: PackedStringArray = ["COMPRAR", "SALIR"]
const TEXTO_ARTHUR_ADIOS: String = "¡Vuelve cuando quieras!"
const TEXTO_JOSEFINA_SALUDO: String = "¡Hola! Soy Josefina, la curandera de la tribu."
const TEXTO_JOSEFINA_PREGUNTA: String = "¿Quieres que cure a tus dinos?"
const OPCIONES_JOSEFINA: PackedStringArray = ["CURAR", "SALIR"]
const TEXTOS_JOSEFINA_CURA: Array[String] = [
	"Déjame ver a tus dinos…",
	"¡Listo! Tus dinos están como nuevos.",
]
const TEXTO_JOSEFINA_ADIOS: String = "¡Cuídate mucho!"
const TEXTO_JOSEFINA_SIN_DINOS: String = "No tienes dinos que curar."
const TEXTO_JOSEFINA_DERROTA: String = "Tus dinos estaban agotados. Ya los curé, ¡ten más cuidado!"
## Textos de Steller: copiados tal cual de la historia.
const TEXTOS_STELLER_RETO: Array[String] = [
	"Soy Steller líder de la tribu Guanaco, me especializo en el tipo planta.",
	"Que dices estas listo para probar tu fuerza? Pues adelante!!!!!!",
]
const TEXTO_STELLER_VICTORIA_1: String = "Wow si que eres fuerte, de seguro eres un líder nato."
const TEXTO_STELLER_VICTORIA_2: String = "Jajajaja he perdido, por eso te entrego esto: Super pocion"
const TEXTO_STELLER_SUERTE: String = "Suerte en tu viaje guerrero."
const TEXTO_NO_HUIR_LIDER: String = "¡No puedes huir de un combate contra un líder!"
const TEXTOS_CARTEL: Array[String] = ["TRIBU GUANACO", "Al norte: tierras sin explorar."]

## Para las pruebas: resultados de los combates contra Steller (en orden).
var resultados_steller: Array[int] = []

@onready var arthur: Npc = $Entidades/Arthur
@onready var josefina: Npc = $Entidades/Josefina
@onready var steller: Npc = $Entidades/Steller
@onready var cartel: Interactuable = $Entidades/Cartel
@onready var salida_norte: Salida = $Salidas/SalidaNorte


func _ready() -> void:
	super()
	arthur.accion = _hablar_con_arthur
	josefina.accion = _hablar_con_josefina
	steller.accion = _hablar_con_steller
	cartel.textos = PackedStringArray(TEXTOS_CARTEL)
	if EstadoJuego.bandera(EstadoJuego.BANDERA_STELLER_VENCIDO):
		steller.colocar(CASILLA_STELLER_APARTADO, Vector2i.DOWN)


func _hablar_con_arthur(_jugador: Node) -> void:
	await Dialogo.decir(TEXTO_ARTHUR_SALUDO)
	var eleccion: int = await Dialogo.preguntar(TEXTO_ARTHUR_PREGUNTA, OPCIONES_ARTHUR)
	if eleccion == 0:
		var tienda: Tienda = ESCENA_TIENDA.instantiate()
		add_child(tienda)
		await tienda.abrir([{"id": Objetos.POCION, "precio": Balance.PRECIO_POCION}] as Array[Dictionary])
		tienda.queue_free()
	await Dialogo.decir(TEXTO_ARTHUR_ADIOS)


func _hablar_con_josefina(_jugador: Node) -> void:
	await Dialogo.decir(TEXTO_JOSEFINA_SALUDO)
	var eleccion: int = await Dialogo.preguntar(TEXTO_JOSEFINA_PREGUNTA, OPCIONES_JOSEFINA)
	if eleccion != 0:
		await Dialogo.decir(TEXTO_JOSEFINA_ADIOS)
		return
	if EstadoJuego.equipo.is_empty():
		await Dialogo.decir(TEXTO_JOSEFINA_SIN_DINOS)
		return
	await Dialogo.decir(TEXTOS_JOSEFINA_CURA[0])
	EstadoJuego.curar_equipo()
	await Dialogo.decir([TEXTOS_JOSEFINA_CURA[1], TEXTO_JOSEFINA_ADIOS])


func _hablar_con_steller(_jugador: Node) -> void:
	if EstadoJuego.bandera(EstadoJuego.BANDERA_STELLER_VENCIDO):
		await Dialogo.decir(TEXTO_STELLER_SUERTE)
		return
	var dino: DinoInstancia = EstadoJuego.dino_principal()
	if dino == null:
		return
	await Dialogo.decir(TEXTOS_STELLER_RETO)
	var opciones: Dictionary = {
		"modo_ia": IaRival.MODO_LIDER,
		"nombre_entrenador": "Steller",
		"puede_huir": false,
		"mensaje_no_huir": TEXTO_NO_HUIR_LIDER,
		"premios_victoria": [
			TEXTO_STELLER_VICTORIA_1,
			TEXTO_STELLER_VICTORIA_2,
			{"objeto": Objetos.SUPERPOCION},
			{"monedas": Balance.MONEDAS_STELLER},
			TEXTO_STELLER_SUERTE,
		],
	}
	var pantalla: PantallaCombate = ESCENA_COMBATE.instantiate()
	add_child(pantalla)
	var resultado: int = await pantalla.combatir(dino, EstadoJuego.crear_equipo_steller(), opciones)
	resultados_steller.append(resultado)
	if resultado == MotorCombate.Resultado.VICTORIA:
		pantalla.queue_free()
		EstadoJuego.poner_bandera(EstadoJuego.BANDERA_STELLER_VENCIDO)
		await steller.caminar(Vector2i.LEFT)
		steller.mirar(Vector2i.DOWN)
	else:
		# La pantalla de combate terminó en negro: se sigue en negro sin parpadeo.
		await Transicion.a_negro(0.0)
		pantalla.queue_free()
		await _reaparecer_junto_a_josefina()


## Derrota (GDD 11.3): equipo curado y el jugador junto a Josefina. Las monedas ya las
## descontó la pantalla de combate.
func _reaparecer_junto_a_josefina() -> void:
	EstadoJuego.curar_equipo()
	steller.mirar(Vector2i.DOWN)
	var marcador: Marker2D = puntos.get_node(String(PUNTO_JUNTO_JOSEFINA)) as Marker2D
	jugador.colocar(Jugador.a_casilla(marcador.position), marcador.get_meta(&"direccion", Vector2i.UP))
	josefina.mirar(Vector2i.DOWN)
	_guardar_posicion()
	await get_tree().create_timer(0.3).timeout
	await Transicion.desde_negro()
	await Dialogo.decir(TEXTO_JOSEFINA_DERROTA)
