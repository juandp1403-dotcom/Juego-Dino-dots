extends PruebaNivel
## Hito 12: el Nivel 3 (Ladera del volcán) se juega con teclas simuladas y con las dos caras
## de la piedra: regalo, perder y ganar contra Lucía o Alfi, perder y ganar contra Kelvin, el
## fuego se apaga y todo queda guardado.

const ESCENA: String = "res://scenes/niveles/nivel_3_ladera.tscn"
const ESCENA_NIVEL_2: String = "res://scenes/niveles/nivel_2_tesos.tscn"
const ESCENA_NIVEL_4: String = "res://scenes/niveles/nivel_4_cueva.tscn"
const RUTA_PRUEBA: String = "user://prueba_nivel_3.json"
const CONTRAPARTE: Vector2i = Vector2i(7, 5)
const KELVIN: Vector2i = Vector2i(7, 2)
const JUNTO_JOSEFINA: Vector2i = Vector2i(4, 5)
const CARA: int = 0
const CRUZ: int = 1


func ejecutar() -> void:
	_preparar(RUTA_PRUEBA)
	rng.seed = 12
	_prueba_equipos()
	await _partida_nueva()
	await _prueba_contraparte()
	await _prueba_amigos(CRUZ)
	await _prueba_kelvin()
	await _prueba_salidas_y_guardado()
	# Otra partida, con la otra cara de la piedra.
	await _partida_nueva()
	estado.agregar_dino(&"ictiorey")
	estado.poner_bandera(estado.BANDERA_REGALO_NIVEL_3)
	await _cargar_nivel(ESCENA)
	comprobar(nivel.contraparte.casilla == Vector2i(5, 4), "con el regalo hecho, la contraparte está junto a Josefina")
	await _prueba_amigos(CARA)
	_limpiar(RUTA_PRUEBA)


func _partida_nueva() -> void:
	estado.nueva_partida("mujer", "", rng)
	estado.dar_dino_inicial(&"mozza")
	estado.agregar_dino(&"trice")
	for bandera: StringName in [estado.BANDERA_TUTORIAL_HECHO, estado.BANDERA_STELLER_VENCIDO, estado.BANDERA_REGALO_NIVEL_2, estado.BANDERA_ROSENDO_VENCIDO]:
		estado.poner_bandera(bandera)
	estado.punto_entrada = &"Sur"
	await _cargar_nivel(ESCENA)


func _prueba_equipos() -> void:
	for i: int in 30:
		estado.nueva_partida("hombre", "", rng)
		var kelvin: Array = _tipos_e_ids(estado.crear_equipo_kelvin())
		if kelvin[0] != ["Planta", "Fuego", "Fuego"] or kelvin[1][2] != &"dracobeast" or kelvin[1][1] == &"dracobeast":
			comprobar(false, "equipo de Kelvin no permitido: %s" % [kelvin])
		var lucia: Array = _tipos_e_ids(estado.crear_equipo_de_tipos(["Agua", "Planta"] as Array[String], [&"spirokraken", &"brontopress"] as Array[StringName]))
		lucia[0].sort()
		if lucia[0] != ["Agua", "Planta"] or &"spirokraken" in lucia[1] or &"brontopress" in lucia[1]:
			comprobar(false, "equipo de Lucía no permitido: %s" % [lucia])
	var datos: Dictionary = estado.a_diccionario()
	var antes: Array = estado.equipo_kelvin.duplicate()
	comprobar(estado.desde_diccionario(datos) and estado.equipo_kelvin == antes, "el equipo de Kelvin se guarda")
	datos.erase("equipo_kelvin")
	comprobar(estado.desde_diccionario(datos) and estado.crear_equipo_kelvin().size() == 3, "las partidas anteriores sortean el equipo de Kelvin")


func _tipos_e_ids(equipo: Array) -> Array:
	return [equipo.map(func(d: RefCounted) -> String: return d.especie.tipo), equipo.map(func(d: RefCounted) -> StringName: return d.especie.id)]


func _prueba_contraparte() -> void:
	comprobar(nivel.contraparte.sprite.texture.resource_path.ends_with("hombre.png"), "con la Mujer, la contraparte es Genaro")
	comprobar(not jugador.casilla_libre(CONTRAPARTE) and not jugador.casilla_libre(Vector2i(6, 6)) and not jugador.casilla_libre(Vector2i(8, 6)), "la contraparte cierra el paso")
	for i: int in 40:
		for id: StringName in nivel.sortear_regalo([] as Array[StringName]):
			if id in [&"mozza", &"trice"]:
				comprobar(false, "el regalo no repite dinos del equipo (%s)" % id)
	# No vuelve a ofrecer los iniciales, ni lo que ya ofreció, ni lo de la partida anterior.
	estado.regalos_ofrecidos = {"otro": ["parasiphon"]}
	estado.regalos_anteriores = {"regalo_nivel_3": ["carnivex"]}
	for i: int in 40:
		for id: StringName in nivel.sortear_regalo([] as Array[StringName], &"regalo_nivel_3"):
			if id in [&"parasiphon", &"carnivex", &"t_rey"]:
				comprobar(false, "el regalo no repite cartas ya vistas (%s)" % id)
	estado.regalos_ofrecidos = {}
	estado.regalos_anteriores = {}
	await _hablar_con(CONTRAPARTE)
	var regalo: Node = null
	for i: int in 3000:
		regalo = nivel.get_node_or_null("ElegirInicial")
		if regalo != null and regalo._activo:
			break
		if dialogo.activo:
			await _tocar(&"aceptar")
		await process_frame
	await _fisica(3)
	await _tocar(&"aceptar")
	await _hasta_pregunta()
	await _responder(0)
	for i: int in 3000:
		if not jugador.bloqueado:
			break
		if dialogo.activo:
			await _tocar(&"aceptar")
		await process_frame
	comprobar(estado.equipo.size() == 3, "se une el tercer dino")
	comprobar(nivel.contraparte.casilla == Vector2i(5, 4) and jugador.casilla_libre(CONTRAPARTE), "la contraparte se va junto a Josefina y deja pasar")
	await _hablar_con(Vector2i(5, 4))
	await _cerrar_dialogo()
	comprobar(estado.equipo.size() == 3, "no hay un segundo regalo")


## Sube por el camino hasta que detienen al jugador; pierde y después gana.
func _prueba_amigos(lado: int) -> void:
	var nombre: String = "Alfi" if lado == CARA else "Lucía"
	comprobar(not jugador.casilla_libre(Vector2i(5, 3)) and not jugador.casilla_libre(Vector2i(9, 3)), "el segundo paso está cerrado por los lados")
	_fuerza(false)
	_fijar_piedra(lado)
	var monedas: int = estado.monedas
	await _subir_al_paso()
	comprobar(dialogo.activo and jugador.casilla == Vector2i(7, 4), "Lucía y Alfi detienen al jugador (%s)" % jugador.casilla)
	comprobar(await _jugar_combate(&"resultados_amigos") == [MotorCombate.Resultado.DERROTA], "pierde contra %s" % nombre)
	comprobar(nivel.ultima_piedra == lado, "la piedra cae en %s" % ("cara" if lado == CARA else "cruz"))
	comprobar(estado.monedas == maxi(0, monedas - 15) and jugador.casilla == JUNTO_JOSEFINA, "perder: −15 monedas y junto a Josefina")
	_fuerza(true)
	_fijar_piedra(lado)
	monedas = estado.monedas
	await _subir_al_paso()
	comprobar(await _jugar_combate(&"resultados_amigos") == [MotorCombate.Resultado.VICTORIA], "vence a %s" % nombre)
	comprobar(estado.monedas == monedas + 25, "vencer a %s da 25 monedas" % nombre)
	comprobar(nivel.alfi.casilla == Vector2i(8, 3) and jugador.casilla_libre(Vector2i(7, 3)), "dejan libre el paso hacia Kelvin")
	await _hablar_con(Vector2i(6, 3))
	await _cerrar_dialogo()
	comprobar(nivel.resultados_amigos.size() == 2 and not jugador.bloqueado, "ya no vuelven a luchar")


func _prueba_kelvin() -> void:
	for x: int in range(5, 10):
		comprobar(not jugador.casilla_libre(Vector2i(x, 1)), "el fuego tapa (%d,1)" % x)
	_fuerza(false)
	await _hablar_con(KELVIN)
	comprobar(await _jugar_combate(&"resultados_kelvin") == [MotorCombate.Resultado.DERROTA], "pierde contra Kelvin")
	comprobar(jugador.casilla == JUNTO_JOSEFINA and nivel.kelvin.direccion == Vector2i.UP, "reaparece junto a Josefina y Kelvin sigue mirando el fuego")
	_fuerza(true)
	var monedas: int = estado.monedas
	await _hablar_con(KELVIN)
	comprobar(await _jugar_combate(&"resultados_kelvin") == [MotorCombate.Resultado.VICTORIA], "vence a Kelvin")
	comprobar(estado.monedas == monedas + 100, "vencer a Kelvin da 100 monedas")
	await _fisica(3)
	for nodo: String in ["Kelvin", "Dracobeast", "Lucia", "Alfi", "Fuego"]:
		comprobar(nivel.get_node_or_null("Entidades/" + nodo) == null, "%s ya no está" % nodo)


func _prueba_salidas_y_guardado() -> void:
	jugador.colocar(Vector2i(7, 2), Vector2i.UP)
	await _fisica(2)
	await _salir_hacia(&"mover_arriba")
	comprobar(current_scene.scene_file_path == ESCENA_NIVEL_4 and jugador.casilla == Vector2i(7, 8), "la salida norte lleva a la cueva")
	await _cargar_nivel(ESCENA)
	jugador.colocar(Vector2i(7, 7), Vector2i.DOWN)
	nivel._guardar_posicion()
	estado.guardar()
	estado.reiniciar()
	comprobar(estado.cargar(), "se guarda y se carga la partida")
	await _cargar_nivel(ESCENA)
	comprobar(nivel.get_node_or_null("Entidades/Kelvin") == null and nivel.get_node_or_null("Entidades/Fuego") == null, "al cargar, el fuego sigue apagado")
	await _salir_hacia(&"mover_abajo")
	comprobar(current_scene.scene_file_path == ESCENA_NIVEL_2 and jugador.casilla == Vector2i(7, 1), "la salida sur vuelve al norte del Nivel 2 (%s)" % jugador.casilla)
	await _salir_hacia(&"mover_arriba")
	comprobar(current_scene.scene_file_path == ESCENA and jugador.casilla == Vector2i(7, 8), "y se puede volver a subir")


func _subir_al_paso() -> void:
	jugador.colocar(Vector2i(7, 5), Vector2i.UP)
	await _fisica(2)
	_tecla(&"mover_arriba", true)
	await _esperar(func() -> bool: return dialogo.activo)
	_tecla(&"mover_arriba", false)


## Busca una semilla con la que la próxima tirada dé ese lado.
func _fijar_piedra(lado: int) -> void:
	var prueba: RandomNumberGenerator = RandomNumberGenerator.new()
	for semilla: int in 100:
		prueba.seed = semilla
		if prueba.randi_range(CARA, CRUZ) == lado:
			nivel.rng.seed = semilla
			return
