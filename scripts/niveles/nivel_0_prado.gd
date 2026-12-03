extends Nivel
## Nivel 0 — Prado inicial (GDD 7.1).
## 1. El jugador aparece al sur. 2. Al revisar el esqueleto se abre la bolsa y salen
## Trice, T-Rey y Mozza (cartas). 3. Elige uno (sin vuelta atrás). 4. Combate tutorial
## contra el inicial débil frente al elegido, con explicaciones; si pierde, se cura y
## se repite. 5. Subtítulo final y se abre la salida norte.

const ESCENA_ELEGIR_INICIAL: PackedScene = preload("res://scenes/ui/elegir_inicial.tscn")

## En el orden de la historia: "Trice, T-Rey y Mozza".
const INICIALES: Array[StringName] = [&"trice", &"t_rey", &"mozza"]
## Rival del tutorial: el inicial débil contra el elegido (tabla de GDD 7.1).
const RIVAL_TUTORIAL: Dictionary[StringName, StringName] = {
	&"t_rey": &"trice",
	&"mozza": &"t_rey",
	&"trice": &"mozza",
}

## Textos de narración y del tutorial: la historia los describe pero no los escribe,
## así que se redactaron para el juego (GDD 15.1).
const TEXTOS_BOLSA: Array[String] = [
	"Es un esqueleto humano. Junto a él hay una bolsa de piel.",
	"Abres la bolsa…",
	"¡De la bolsa salen tres dinos: TRICE, T-REY y MOZZA!",
]
const TEXTO_SE_UNE: String = "¡%s se une a ti!"
const TEXTO_RIVAL: String = "¡%s no está de acuerdo y quiere pelear!"
const TEXTOS_TUTORIAL: Array[String] = [
	"Este es tu primer combate.",
	"En cada turno eliges una de 3 acciones.",
	"LUCHAR: aparecen los 4 ataques de tu dino. Cada ataque tiene PA: las veces que lo puedes usar.",
	"DINOS: aparece tu equipo. Puedes cambiar de dino, pero cambiar gasta tu turno.",
	"MOCHILA: ahí están tus pociones (empiezas con 5). Cada una cura 20 PS.",
]
## Explicación de los tipos, con la tabla encima: [tipo que se resalta, texto].
const TEXTOS_TIPOS: Array[Array] = [
	["", "Cada dino tiene un tipo. Esta tabla dice quién vence a quién."],
	["Fuego", "FUEGO: fuerte contra Planta y débil contra Agua."],
	["Agua", "AGUA: fuerte contra Fuego y débil contra Planta."],
	["Planta", "PLANTA: fuerte contra Agua y débil contra Fuego."],
	["Tierra", "TIERRA: fuerte y débil contra sí misma."],
	["", "Fuerte: sus ataques hacen más daño. Débil: recibe más daño."],
	["", "Puedes volver a ver la tabla en el menú (Esc), en TIPOS."],
]
const TEXTO_REINTENTO: String = "¡%s se recuperó! Vuelve a intentarlo."
## Subtítulo final, con las palabras de la historia ("…aventuras y peleas nuevas").
const TEXTO_FINAL: String = "Hacia arriba encontrarás un mundo lleno de aventuras y peleas nuevas."
const TEXTO_SALIDA_BLOQUEADA: String = "Antes de seguir, deberías revisar lo que hay junto al camino."
const TEXTO_ESQUELETO_VACIO: String = "Es un esqueleto humano. La bolsa ya está vacía."

## Para las pruebas: el último combate tutorial jugado (resultados en orden).
var resultados_tutorial: Array[int] = []

@onready var esqueleto: Interactuable = $Entidades/Esqueleto
@onready var salida_norte: Salida = $Salidas/SalidaNorte


func _ready() -> void:
	super()
	esqueleto.accion = _revisar_esqueleto
	salida_norte.mensaje_bloqueada = TEXTO_SALIDA_BLOQUEADA
	_actualizar_salida()


func _actualizar_salida() -> void:
	salida_norte.activa = EstadoJuego.bandera(EstadoJuego.BANDERA_TUTORIAL_HECHO)


func _revisar_esqueleto(_jugador: Node) -> void:
	if EstadoJuego.bandera(EstadoJuego.BANDERA_TUTORIAL_HECHO):
		await Dialogo.decir(TEXTO_ESQUELETO_VACIO)
		return
	if not EstadoJuego.bandera(EstadoJuego.BANDERA_BOLSA_ABIERTA):
		await Dialogo.decir(TEXTOS_BOLSA)
		var pantalla: ElegirInicial = ESCENA_ELEGIR_INICIAL.instantiate()
		add_child(pantalla)
		var id: StringName = await pantalla.elegir(INICIALES)
		EstadoJuego.dar_dino_inicial(id)
		EstadoJuego.poner_bandera(EstadoJuego.BANDERA_BOLSA_ABIERTA)
		Sonido.efecto(&"se_une")
		await Dialogo.decir(TEXTO_SE_UNE % EstadoJuego.dino_principal().nombre_mayusculas())
		pantalla.queue_free()
		await _explicar_tipos()
	await _combate_tutorial()
	EstadoJuego.poner_bandera(EstadoJuego.BANDERA_TUTORIAL_HECHO)
	_actualizar_salida()
	await Dialogo.subtitulo(TEXTO_FINAL)


func _explicar_tipos() -> void:
	var capa: CanvasLayer = CanvasLayer.new()
	add_child(capa)
	var tabla: PanelTipos = PanelTipos.new()
	capa.add_child(tabla)
	for paso: Array in TEXTOS_TIPOS:
		tabla.resaltar(paso[0])
		await Dialogo.decir(paso[1])
	capa.queue_free()


## Combate tutorial (GDD 7.1): IA suave y sin perder monedas; se repite hasta ganar.
func _combate_tutorial() -> void:
	var dino: DinoInstancia = EstadoJuego.dino_principal()
	var id_rival: StringName = RIVAL_TUTORIAL.get(dino.especie.id, &"trice")
	await Dialogo.decir(TEXTO_RIVAL % Catalogo.obtener_especie(id_rival).nombre.to_upper())
	var primera_vez: bool = true
	while true:
		var opciones: Dictionary = {
			"modo_ia": IaRival.MODO_SUAVE,
			"monedas_derrota": 0,
		}
		if primera_vez:
			opciones["mensajes_primer_turno"] = TEXTOS_TUTORIAL
		var pantalla: PantallaCombate = ESCENA_COMBATE.instantiate()
		add_child(pantalla)
		var resultado: int = await pantalla.combatir(EstadoJuego.equipo, [EstadoJuego.crear_dino(id_rival)] as Array[DinoInstancia], opciones)
		pantalla.queue_free()
		resultados_tutorial.append(resultado)
		if resultado == MotorCombate.Resultado.VICTORIA:
			return
		EstadoJuego.curar_equipo()
		primera_vez = false
		await Dialogo.decir(TEXTO_REINTENTO % dino.nombre_mayusculas())
