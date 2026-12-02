extends Control
## Escena de prueba manual (F6): elige un combate y juégalo con el teclado.
## No forma parte del juego; sirve para probar el Hito 5 sin los niveles.

const ESCENA_COMBATE: PackedScene = preload("res://scenes/combate/pantalla_combate.tscn")
const ESCENARIOS: PackedStringArray = [
	"Tutorial: T-Rey vs Trice",
	"Tutorial: Mozza vs T-Rey",
	"Tutorial: Trice vs Mozza",
	"Líder Steller (2 de Planta)",
	"Aleatorio 1 vs 1 (puedes huir)",
	"Curar a tu dino",
	"Volver al inicio",
]
const ESCENA_INICIO: String = "res://scenes/arranque.tscn"

@onready var menu: MenuOpciones = $Panel/Menu
@onready var estado: Label = $Estado


func _ready() -> void:
	if not EstadoJuego.partida_iniciada:
		EstadoJuego.nueva_partida(EstadoJuego.PERSONAJE_HOMBRE, "")
		EstadoJuego.dar_dino_inicial(&"t_rey")
	menu.configurar(ESCENARIOS, 1)
	menu.permite_cancelar = false
	_bucle()


func _bucle() -> void:
	while true:
		_actualizar_estado()
		var eleccion: int = await menu.elegir()
		match eleccion:
			0:
				await _tutorial(&"t_rey", &"trice")
			1:
				await _tutorial(&"mozza", &"t_rey")
			2:
				await _tutorial(&"trice", &"mozza")
			3:
				await _combate(EstadoJuego.crear_equipo_steller(), {
					"nombre_entrenador": "Steller", "modo_ia": IaRival.MODO_LIDER, "puede_huir": false,
					"mensaje_no_huir": "¡No puedes huir de un combate contra un líder!",
					"premios_victoria": ["Wow si que eres fuerte, de seguro eres un líder nato.",
						"Jajajaja he perdido, por eso te entrego esto: Super pocion",
						{"objeto": Objetos.SUPERPOCION}, "Suerte en tu viaje guerrero.",
						{"monedas": Balance.MONEDAS_STELLER}]})
			4:
				var ids: Array[StringName] = Catalogo.ids_especies()
				var id: StringName = ids[randi_range(0, ids.size() - 1)]
				await _combate([EstadoJuego.crear_dino(id)] as Array[DinoInstancia], {"modo_ia": IaRival.MODO_LIDER})
			5:
				EstadoJuego.curar_equipo()
			6:
				get_tree().change_scene_to_file(ESCENA_INICIO)
				return


func _tutorial(inicial: StringName, rival: StringName) -> void:
	EstadoJuego.dar_dino_inicial(inicial)
	await _combate([EstadoJuego.crear_dino(rival)] as Array[DinoInstancia], {
		"modo_ia": IaRival.MODO_SUAVE, "puede_huir": false, "monedas_derrota": 0})


func _combate(rivales: Array[DinoInstancia], opciones: Dictionary) -> void:
	visible = false
	var pantalla: PantallaCombate = ESCENA_COMBATE.instantiate()
	add_child(pantalla)
	var resultado: int = await pantalla.combatir(EstadoJuego.dino_principal(), rivales, opciones)
	pantalla.queue_free()
	visible = true
	estado.text = "Resultado: %s" % MotorCombate.Resultado.keys()[resultado]
	await get_tree().create_timer(0.1).timeout


func _actualizar_estado() -> void:
	var dino: DinoInstancia = EstadoJuego.dino_principal()
	$Info.text = "%s PS %d/%d · %d monedas · Pociones %d · Superp. %d" % [
		dino.nombre_mayusculas(), dino.ps_actual, dino.ps_max(), EstadoJuego.monedas,
		EstadoJuego.cantidad_objeto(Objetos.POCION), EstadoJuego.cantidad_objeto(Objetos.SUPERPOCION)]
