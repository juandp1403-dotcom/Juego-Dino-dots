extends Control
## Escena de prueba manual (F6): elige un combate y juégalo con el teclado.
## No forma parte del juego; sirve para probar el combate (Hitos 5 y 9) sin los niveles.

const ESCENA_COMBATE: PackedScene = preload("res://scenes/combate/pantalla_combate.tscn")
const ESCENARIOS: PackedStringArray = [
	"Tuto T-Rey/Trice",
	"Tuto Mozza/T-Rey",
	"Tuto Trice/Mozza",
	"Líder Steller",
	"Rival de 1 dino",
	"Rival de 3 dinos",
	"Dar dino (máx 5)",
	"Curar equipo",
	"Volver al inicio",
]
const ESCENA_INICIO: String = "res://scenes/ui/titulo.tscn"

@onready var menu: MenuOpciones = $Panel/Menu
@onready var estado: Label = $Estado


func _ready() -> void:
	if not EstadoJuego.partida_iniciada:
		EstadoJuego.nueva_partida(EstadoJuego.PERSONAJE_HOMBRE, "")
		EstadoJuego.dar_dino_inicial(&"t_rey")
	menu.ancho_columna = 110.0
	menu.configurar(ESCENARIOS, 2)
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
					"nombre_entrenador": "Steller", "modo_ia": IaRival.MODO_LIDER,
					"retrato_entrenador": load("res://assets/sprites/personajes/retratos/steller.png"),
					"premios_victoria": ["Wow, sí que eres fuerte, de seguro eres un líder nato.",
						"Jajajaja, he perdido, por eso te entrego esto: Superpoción",
						{"objeto": Objetos.SUPERPOCION}, "Suerte en tu viaje, guerrero.",
						{"monedas": Balance.MONEDAS_LIDER}]})
			4:
				var ids: Array[StringName] = Catalogo.ids_especies()
				var id: StringName = ids[randi_range(0, ids.size() - 1)]
				await _combate([EstadoJuego.crear_dino(id)] as Array[DinoInstancia], {"modo_ia": IaRival.MODO_LIDER})
			5:
				var rivales: Array[DinoInstancia] = []
				for k: int in 3:
					rivales.append(EstadoJuego.crear_dino(_especie_al_azar()))
				await _combate(rivales, {"modo_ia": IaRival.MODO_LIDER, "nombre_entrenador": "Steller",
					"retrato_entrenador": load("res://assets/sprites/personajes/retratos/steller.png"),
					"textos_entre_dinos": {2: ["¿Ya van dos?", "¡Este es el último!"]},
					"premios_victoria": ["¡Me ganaste!", {"monedas": Balance.MONEDAS_LIDER}]})
			6:
				if not EstadoJuego.agregar_dino(_especie_al_azar()):
					estado.text = "El equipo ya tiene %d dinos." % Balance.MAX_EQUIPO
			7:
				EstadoJuego.curar_equipo()
			8:
				get_tree().change_scene_to_file(ESCENA_INICIO)
				return


func _tutorial(inicial: StringName, rival: StringName) -> void:
	EstadoJuego.dar_dino_inicial(inicial)
	await _combate([EstadoJuego.crear_dino(rival)] as Array[DinoInstancia], {
		"modo_ia": IaRival.MODO_SUAVE, "monedas_derrota": 0})


func _combate(rivales: Array[DinoInstancia], opciones: Dictionary) -> void:
	visible = false
	var pantalla: PantallaCombate = ESCENA_COMBATE.instantiate()
	add_child(pantalla)
	var resultado: int = await pantalla.combatir(EstadoJuego.equipo, rivales, opciones)
	pantalla.queue_free()
	visible = true
	estado.text = "Resultado: %s" % MotorCombate.Resultado.keys()[resultado]
	await get_tree().create_timer(0.1).timeout


func _especie_al_azar() -> StringName:
	var ids: Array[StringName] = Catalogo.ids_especies()
	return ids[randi_range(0, ids.size() - 1)]


func _actualizar_estado() -> void:
	var dino: DinoInstancia = EstadoJuego.dino_principal()
	$Info.text = "Equipo %d · %s PS %d/%d · %d monedas · Pociones %d · Superp. %d" % [
		EstadoJuego.equipo.size(), dino.nombre_mayusculas(), dino.ps_actual, dino.ps_max(), EstadoJuego.monedas,
		EstadoJuego.cantidad_objeto(Objetos.POCION), EstadoJuego.cantidad_objeto(Objetos.SUPERPOCION)]
