extends PruebaBase
## Hito 5: juega combates completos en la pantalla de combate simulando el teclado
## (pulsaciones al azar con predominio de `aceptar`). Comprueba que terminan sin errores
## y que la interfaz aplica premios, castigos y objetos.

const ESCENA_COMBATE: String = "res://scenes/combate/pantalla_combate.tscn"
const MAX_SEGUNDOS: float = 120.0
const ESCALA_TIEMPO: float = 20.0
const ACCIONES: Array[StringName] = [&"aceptar", &"aceptar", &"aceptar", &"aceptar", &"aceptar", &"aceptar",
	&"mover_abajo", &"mover_derecha", &"mover_arriba", &"mover_izquierda", &"cancelar"]

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func ejecutar() -> void:
	_rng.seed = 99
	Engine.time_scale = ESCALA_TIEMPO
	var estado: Node = autoload("EstadoJuego")
	estado.ruta_guardado = "user://prueba_pantalla.json"
	var juego_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	juego_rng.seed = 5
	estado.nueva_partida(estado.PERSONAJE_HOMBRE, "Prueba", juego_rng)

	# 1) Tutorial: T-Rey contra Trice, sin huir y sin castigo.
	estado.dar_dino_inicial(&"t_rey")
	var r1: int = await _jugar([estado.crear_dino(&"trice")] as Array[DinoInstancia],
		{"modo_ia": IaRival.MODO_SUAVE, "puede_huir": false, "monedas_derrota": 0}, juego_rng)
	comprobar(r1 in [MotorCombate.Resultado.VICTORIA, MotorCombate.Resultado.DERROTA], "Tutorial termina en victoria o derrota (%d)" % r1)
	var esperadas: int = Balance.MONEDAS_INICIALES + (Balance.MONEDAS_VICTORIA if r1 == MotorCombate.Resultado.VICTORIA else 0)
	comprobar(estado.monedas == esperadas, "Monedas tras el tutorial: %d (esperadas %d)" % [estado.monedas, esperadas])

	# 2) Líder con 2 dinos y premios de Steller.
	estado.curar_equipo()
	var monedas_antes: int = estado.monedas
	var super_antes: int = estado.cantidad_objeto(Objetos.SUPERPOCION)
	var r2: int = await _jugar(estado.crear_equipo_steller(), {"nombre_entrenador": "Steller", "modo_ia": IaRival.MODO_LIDER,
		"puede_huir": false, "premios_victoria": ["Texto de victoria.", {"objeto": Objetos.SUPERPOCION}, {"monedas": 100}]}, juego_rng)
	if r2 == MotorCombate.Resultado.VICTORIA:
		comprobar(estado.monedas == monedas_antes + 100, "Victoria contra el líder: +100 monedas (no +25)")
		comprobar(estado.cantidad_objeto(Objetos.SUPERPOCION) == super_antes + 1, "Victoria contra el líder: +1 Superpoción")
	else:
		comprobar(r2 == MotorCombate.Resultado.DERROTA, "El combate de líder termina (%d)" % r2)
		comprobar(estado.monedas == maxi(0, monedas_antes - Balance.MONEDAS_DERROTA), "Derrota: −%d monedas" % Balance.MONEDAS_DERROTA)

	# 3) Combate normal en el que se puede huir.
	estado.curar_equipo()
	var r3: int = await _jugar([estado.crear_dino(&"mamuthus")] as Array[DinoInstancia], {"modo_ia": IaRival.MODO_LIDER}, juego_rng)
	comprobar(r3 in [0, 1, 2], "El combate normal termina (%d)" % r3)
	comprobar(estado.cantidad_objeto(Objetos.POCION) <= 5, "Las pociones usadas se descuentan de la mochila")
	print("Resultados: tutorial=%s, líder=%s, normal=%s; monedas=%d; pociones=%d" % [
		MotorCombate.Resultado.keys()[r1], MotorCombate.Resultado.keys()[r2], MotorCombate.Resultado.keys()[r3],
		estado.monedas, estado.cantidad_objeto(Objetos.POCION)])
	Engine.time_scale = 1.0
	estado.ruta_guardado = estado.RUTA_GUARDADO_POR_DEFECTO


func _jugar(rivales: Array[DinoInstancia], opciones: Dictionary, juego_rng: RandomNumberGenerator) -> int:
	# Sin tipo PantallaCombate: así su script se compila al cargar la escena, con los autoloads ya registrados.
	var pantalla: Node = (load(ESCENA_COMBATE) as PackedScene).instantiate()
	root.add_child(pantalla)
	var resultado: Array[int] = [-1]
	pantalla.combate_finalizado.connect(func(r: int) -> void: resultado[0] = r)
	pantalla.combatir(autoload("EstadoJuego").dino_principal(), rivales, opciones, juego_rng)
	var tiempo: float = 0.0
	var accion: StringName = &""
	var cuadros: int = 0
	while resultado[0] < 0 and tiempo < MAX_SEGUNDOS:
		await process_frame
		cuadros += 1
		if OS.has_environment("DEPURAR_PRUEBA") and cuadros % 3000 == 0:
			var m: Variant = pantalla.get("motor")
			print("  [depuración] cuadro %d, t=%.1f s, turno %s, estado %s, texto '%s'" % [cuadros, tiempo,
				m.turno if m else "-", m.estado if m else "-", pantalla.get_node("CajaTexto")._etiqueta.text.replace("
", " ")])
		tiempo += root.get_process_delta_time() / ESCALA_TIEMPO
		if accion != &"":
			_enviar(accion, false)
			accion = &""
		else:
			accion = ACCIONES[_rng.randi_range(0, ACCIONES.size() - 1)]
			_enviar(accion, true)
	if accion != &"":
		_enviar(accion, false)
	comprobar(resultado[0] >= 0, "El combate terminó antes del límite de tiempo")
	pantalla.queue_free()
	await process_frame
	return resultado[0]


## Simula una tecla real: el evento entra al principio del siguiente cuadro, como el teclado.
## (Input.action_press() desde una corrutina puede no verse en las corrutinas que ya corrieron.)
func _enviar(accion: StringName, pulsada: bool) -> void:
	var evento: InputEventAction = InputEventAction.new()
	evento.action = accion
	evento.pressed = pulsada
	Input.parse_input_event(evento)
