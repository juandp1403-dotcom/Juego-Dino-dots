extends Nivel
## Nivel 5 — Cima del volcán (GDD 7.7). Todo ocurre solo: Sekita habla, el jugador se acerca a
## la boca del volcán, elige a una de las dos bestias y lucha contra Sekita, que se queda la otra.
## No hay vuelta atrás. Las cinemáticas de los finales llegan en el Hito 14.

const ESCENA_ELEGIR: PackedScene = preload("res://scenes/ui/elegir_inicial.tscn")
const ESCENA_TITULO: String = "res://scenes/ui/titulo.tscn"
const RETRATO_SEKITA: Texture2D = preload("res://assets/sprites/personajes/retratos/sekita.png")

## El jugador escucha a Sekita aquí: más abajo lo taparía la caja de texto.
const FILA_ESCUCHAR: int = 6
const CASILLA_SEKITA_APARTE: Vector2i = Vector2i(9, 4)
const FILA_BOCA: int = 4

## Textos copiados tal cual de la historia.
const TEXTO_SEKITA_INICIO: String = "Vaya, vaya, vaya…"
const TEXTOS_SEKITA: Array[String] = [
	"Que lejos llegaste y sin ser científico, como yo…",
	"Parece que los dinos nos dan muchas salidas",
	"¿No lo crees?",
	"…",
	"Sabes estos de aquí no son dinos…",
	"Se les llama mamíferos, son dos bestias legendarias, destinadas a reinar después de los dinos",
	"¿Curioso no?",
	"…",
	"Te propongo algo, elige a uno y yo elegiré al otro",
	"Si me ganas en un combate yo dejare libre al mamífero que escoja, pero…",
	"¡Si yo gano, tomare tu mamífero y gobernare toda la era Cenozoica!",
]
const TEXTOS_SEKITA_PIERDE: Array[String] = [
	"Wow!! Haz avanzado bastante…",
	"Quien diría que dejar olvidados esos dinos en el cadáver de mi mejor amigo resultaría así…",
	"Pues bien, me has derrotado",
	"Cumpliré con mi promesa y dejare este mundo en paz…",
	"Adiós al trabajo de toda una vida.",
]
const TEXTOS_SEKITA_GANA: Array[String] = [
	"Jajajajajaja enserio perdiste?",
	"¿Sabes lo que hiciste? Condenaste a este mundo jajajajaja",
	"Y no, no hay segundas oportunidades esto acaba aquí y ahora…",
]
## Textos redactados para el juego (GDD 15.1).
const TEXTO_SEKITA_PRESENTACION: String = "Soy el Profesor Sekita, investigador de dinos."
const TEXTO_SE_UNE: String = "¡%s se une a tu equipo!"
const TEXTO_OTRA_BESTIA: String = "El Profesor Sekita se queda con %s."
const TEXTO_FINAL_PROVISIONAL: String = "El final de esta historia llegará muy pronto."

## Para las pruebas: resultado del combate final.
var resultados_sekita: Array[int] = []

@onready var sekita: Npc = $Entidades/Sekita
@onready var bestias: Dictionary[StringName, Sprite2D] = {
	&"saberbeast": $Entidades/Saberbeast, &"mamuthus": $Entidades/Mamuthus,
}


func _ready() -> void:
	super()
	_escena_final()


func _escena_final() -> void:
	jugador.bloqueado = true
	sekita.mirar(Vector2i.UP)
	while Transicion.ocupada:
		await get_tree().process_frame
	while jugador.casilla.y > FILA_ESCUCHAR:
		await jugador.paso_forzado(Vector2i.UP)
	await sekita.decir(TEXTO_SEKITA_INICIO)
	sekita.mirar(Vector2i.DOWN)
	sekita.presentacion = TEXTO_SEKITA_PRESENTACION
	await sekita.decir(TEXTOS_SEKITA)
	await _caminar(sekita, Vector2i.RIGHT, CASILLA_SEKITA_APARTE.x - sekita.casilla.x)
	sekita.mirar(Vector2i.LEFT)
	while jugador.casilla.y > FILA_BOCA:
		await jugador.paso_forzado(Vector2i.UP)
	var otra: StringName = await _elegir_bestia()
	var resultado: int = await _combatir(EstadoJuego.crear_equipo_sekita(otra), {
		"modo_ia": IaRival.MODO_LIDER,
		"nombre_entrenador": sekita.nombre,
		"quien": sekita.nombre,
		"retrato_entrenador": RETRATO_SEKITA,
		"premios_victoria": Array(TEXTOS_SEKITA_PIERDE),
		"textos_derrota": TEXTOS_SEKITA_GANA,
		"monedas_derrota": 0,
	})
	resultados_sekita.append(resultado)
	await _terminar()


## El jugador elige una bestia, que se une al equipo. Devuelve la otra.
func _elegir_bestia() -> StringName:
	var ids: Array[StringName] = bestias.keys()
	var pantalla: ElegirInicial = ESCENA_ELEGIR.instantiate()
	add_child(pantalla)
	var elegida: StringName = await pantalla.elegir(ids)
	var otra: StringName = ids[0] if elegida == ids[1] else ids[1]
	if EstadoJuego.agregar_dino(elegida):
		await Dialogo.decir(TEXTO_SE_UNE % Catalogo.obtener_especie(elegida).nombre.to_upper())
	pantalla.queue_free()
	await _bajar(bestias[elegida])
	await Dialogo.decir(TEXTO_OTRA_BESTIA % Catalogo.obtener_especie(otra).nombre.to_upper())
	await _bajar(bestias[otra])
	return otra


## La bestia deja su roca.
func _bajar(bestia: Sprite2D) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(bestia, "modulate:a", 0.0, 0.4)
	await tween.finished


## Provisional hasta el Hito 14. No guarda: "Continuar" vuelve a la última partida guardada.
func _terminar() -> void:
	if Transicion.esta_en_negro():
		await Transicion.desde_negro()
	await Dialogo.subtitulo(TEXTO_FINAL_PROVISIONAL)
	await Transicion.cambiar_escena(ESCENA_TITULO)
