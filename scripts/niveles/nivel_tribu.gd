class_name NivelTribu
extends Nivel
## Base de los niveles con Josefina (1, 2 y 3): curar al equipo, combatir contra un
## entrenador y, al perder, reaparecer junto a ella (GDD 11.3). También sortea los regalos
## de la contraparte (GDD 7.3). Necesita `Entidades/Josefina` y el punto `JuntoJosefina`.

const ESCENA_REGALO: PackedScene = preload("res://scenes/ui/elegir_inicial.tscn")
const PUNTO_JUNTO_JOSEFINA: StringName = &"JuntoJosefina"

## La historia dice que Josefina saluda, pero no escribe el saludo: textos del juego (GDD 15.1).
const TEXTO_JOSEFINA_PRESENTACION: String = "¡Hola! Soy Josefina, la curandera de la tribu."
const TEXTO_JOSEFINA_SALUDO: String = "¡Hola otra vez!"
const TEXTO_JOSEFINA_PREGUNTA: String = "¿Quieres que cure a tus dinos?"
const OPCIONES_JOSEFINA: PackedStringArray = ["CURAR", "SALIR"]
const TEXTOS_JOSEFINA_CURA: Array[String] = [
	"Déjame ver a tus dinos…",
	"¡Listo! Tus dinos están como nuevos.",
]
const TEXTO_JOSEFINA_ADIOS: String = "¡Cuídate mucho!"
const TEXTO_JOSEFINA_SIN_DINOS: String = "No tienes dinos que curar."
const TEXTO_JOSEFINA_DERROTA: String = "Tus dinos estaban agotados. Ya los curé, ¡ten más cuidado!"

## La contraparte usa el sprite del personaje que el jugador no eligió.
const TEXTURAS_CONTRAPARTE: Dictionary[String, Texture2D] = {
	"hombre": preload("res://assets/sprites/personajes/mujer.png"),
	"mujer": preload("res://assets/sprites/personajes/hombre.png"),
}
const NOMBRES_CONTRAPARTE: Dictionary[String, String] = {"hombre": "Rasputia", "mujer": "Genaro"}
const TEXTO_CONTRAPARTE_PRESENTACION: String = "¡Soy yo, %s!"
const TEXTO_SE_UNE: String = "¡%s se une a tu equipo!"
const TIPOS_REGALO: Array[String] = [Movimiento.TIPO_FUEGO, Movimiento.TIPO_AGUA, Movimiento.TIPO_PLANTA]

@onready var josefina: Npc = $Entidades/Josefina


func _ready() -> void:
	super()
	josefina.accion = _hablar_con_josefina
	josefina.presentacion = TEXTO_JOSEFINA_PRESENTACION


func _hablar_con_josefina(_jugador: Node) -> void:
	if not await josefina.presentarse():
		await josefina.decir(TEXTO_JOSEFINA_SALUDO)
	var eleccion: int = await josefina.preguntar(TEXTO_JOSEFINA_PREGUNTA, OPCIONES_JOSEFINA)
	if eleccion != 0:
		await josefina.decir(TEXTO_JOSEFINA_ADIOS)
		return
	if EstadoJuego.equipo.is_empty():
		await josefina.decir(TEXTO_JOSEFINA_SIN_DINOS)
		return
	await josefina.decir(TEXTOS_JOSEFINA_CURA[0])
	EstadoJuego.curar_equipo()
	await josefina.decir([TEXTOS_JOSEFINA_CURA[1], TEXTO_JOSEFINA_ADIOS])


## Después de perder con `_combatir` (GDD 11.3): equipo curado y el jugador junto a Josefina. Las monedas ya las
## descontó la pantalla de combate.
func _reaparecer_junto_a_josefina() -> void:
	EstadoJuego.curar_equipo()
	var marcador: Marker2D = puntos.get_node(String(PUNTO_JUNTO_JOSEFINA)) as Marker2D
	jugador.colocar(Jugador.a_casilla(marcador.position), marcador.get_meta(&"direccion", Vector2i.UP))
	josefina.mirar(Vector2i.DOWN)
	_guardar_posicion()
	await get_tree().create_timer(0.3).timeout
	await Transicion.desde_negro()
	await josefina.decir(TEXTO_JOSEFINA_DERROTA)


## La contraparte regala un dino: 3 cartas, sin las especies `excluidas` (GDD 7.3).
func _regalar_dino(excluidas: Array[StringName], bandera: StringName) -> void:
	var pantalla: ElegirInicial = ESCENA_REGALO.instantiate()
	add_child(pantalla)
	var cartas: Array[StringName] = sortear_regalo(excluidas, bandera)
	EstadoJuego.regalos_ofrecidos[String(bandera)] = cartas.map(func(carta: StringName) -> String: return String(carta))
	var id: StringName = await pantalla.elegir(cartas)
	EstadoJuego.poner_bandera(bandera)
	if EstadoJuego.agregar_dino(id):
		await Dialogo.decir(TEXTO_SE_UNE % Catalogo.obtener_especie(id).nombre.to_upper())
	pantalla.queue_free()


func _vestir_contraparte(npc: Npc) -> void:
	npc.nombre = NOMBRES_CONTRAPARTE.get(EstadoJuego.personaje, NOMBRES_CONTRAPARTE["hombre"])
	npc.presentacion = TEXTO_CONTRAPARTE_PRESENTACION % npc.nombre
	npc.sprite.texture = TEXTURAS_CONTRAPARTE.get(EstadoJuego.personaje, TEXTURAS_CONTRAPARTE["hombre"])


## Una especie al azar de Fuego, otra de Agua y otra de Planta, sin las `excluidas` ni las
## que el jugador ya tiene (GDD 7.3). Mientras haya otras, tampoco repite las que ya se le
## ofrecieron en esta partida ni las de este mismo regalo en la partida anterior.
func sortear_regalo(excluidas: Array[StringName], bandera: StringName = &"") -> Array[StringName]:
	var vistas: Array = []
	for cartas_vistas: Array in EstadoJuego.regalos_ofrecidos.values():
		vistas.append_array(cartas_vistas)
	var vistas_antes: Array = EstadoJuego.regalos_anteriores.get(String(bandera), [])
	var fuera: Array[StringName] = excluidas.duplicate()
	for dino: DinoInstancia in EstadoJuego.equipo:
		fuera.append(dino.especie.id)
	var cartas: Array[StringName] = []
	for tipo: String in TIPOS_REGALO:
		var candidatos: Array[StringName] = []
		for especie: DinoEspecie in Catalogo.especies_de_tipo(tipo):
			if especie.id not in fuera:
				candidatos.append(especie.id)
		candidatos = _preferir(candidatos, func(id: StringName) -> bool: return String(id) not in vistas and not Catalogo.obtener_especie(id).es_inicial)
		candidatos = _preferir(candidatos, func(id: StringName) -> bool: return String(id) not in vistas_antes)
		cartas.append(candidatos.pick_random())
	return cartas


## Los que cumplen la condición, o todos si ninguno la cumple.
func _preferir(ids: Array[StringName], condicion: Callable) -> Array[StringName]:
	var preferidos: Array[StringName] = ids.filter(condicion)
	return ids if preferidos.is_empty() else preferidos
