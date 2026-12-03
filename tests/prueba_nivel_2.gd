extends PruebaNivel
## Hito 11: el Nivel 2 (Tribu de los Tesos) se juega de la entrada a la salida con teclas
## simuladas: regalo de la contraparte, NPC, subordinado (perder y ganar), curarse antes del
## jefe, Rosendo (perder y ganar), la tribu se va y todo queda guardado.

const ESCENA: String = "res://scenes/niveles/nivel_2_tesos.tscn"
const ESCENA_NIVEL_1: String = "res://scenes/niveles/nivel_1_guanaco.tscn"
const RUTA_PRUEBA: String = "user://prueba_nivel_2.json"
const ROSENDO: Vector2i = Vector2i(7, 2)
const ALBEIRO: Vector2i = Vector2i(11, 4)
const JOSEFINA: Vector2i = Vector2i(4, 4)
const JUNTO_JOSEFINA: Vector2i = Vector2i(4, 5)
const NO_EN_REGALO: Array[StringName] = [&"brontopress", &"spirokraken", &"dracobeast", &"t_rey"]


func ejecutar() -> void:
	_preparar(RUTA_PRUEBA)
	rng.seed = 11
	estado.nueva_partida("hombre", "", rng)
	estado.dar_dino_inicial(&"t_rey")
	estado.poner_bandera(estado.BANDERA_TUTORIAL_HECHO)
	estado.poner_bandera(estado.BANDERA_STELLER_VENCIDO)
	estado.punto_entrada = &"Sur"
	_prueba_equipos()
	await _cargar_nivel(ESCENA)

	await _prueba_contraparte()
	await _prueba_mapa()
	await _prueba_subordinado()
	await _prueba_rosendo()
	await _prueba_salidas_y_guardado()
	_limpiar(RUTA_PRUEBA)


func _prueba_equipos() -> void:
	comprobar(estado.equipo_rosendo.size() == 2 and estado.equipo_rosendo[0] != estado.equipo_rosendo[1], "Rosendo tiene 2 dinos distintos")
	for dino: RefCounted in estado.crear_equipo_rosendo():
		comprobar(dino.especie.tipo == "Agua", "los dinos de Rosendo son de Agua (%s)" % dino.especie.id)
	for i: int in 20:
		var equipo: Array = estado.crear_equipo_subordinado()
		if equipo.size() != 1 or equipo[0].especie.tipo not in ["Fuego", "Agua", "Planta"]:
			comprobar(false, "el subordinado saca 1 dino de Fuego, Agua o Planta")
	# Una partida guardada antes de este nivel no tiene el equipo de Rosendo.
	var datos: Dictionary = estado.a_diccionario()
	datos.erase("equipo_rosendo")
	comprobar(estado.desde_diccionario(datos) and estado.crear_equipo_rosendo().size() == 2, "las partidas anteriores sortean el equipo de Rosendo")


func _prueba_contraparte() -> void:
	comprobar(nivel.en_escena and jugador.bloqueado, "la contraparte aparece al entrar")
	comprobar(nivel.contraparte.sprite.texture.resource_path.ends_with("mujer.png"), "con el Hombre, la contraparte es Rasputia")
	for i: int in 60:
		var cartas: Array = nivel.sortear_regalo(nivel.EXCLUIDAS_REGALO)
		var tipos: Array = cartas.map(func(id: StringName) -> String: return autoload("Catalogo").obtener_especie(id).tipo)
		if tipos != ["Fuego", "Agua", "Planta"] or cartas.any(func(id: StringName) -> bool: return id in NO_EN_REGALO):
			comprobar(false, "regalo no permitido: %s" % [cartas])
	var regalo: Node = null
	for i: int in 3000:
		regalo = nivel.get_node_or_null("ElegirInicial")
		if regalo != null and regalo._activo:
			break
		if dialogo.activo:
			await _tocar(&"aceptar")
		await process_frame
	comprobar(regalo != null and regalo._cartas.size() == 3, "salen 3 cartas de regalo")
	comprobar(nivel.contraparte.casilla == jugador.casilla + Vector2i.UP, "la contraparte está delante del jugador (%s)" % nivel.contraparte.casilla)
	await _fisica(3)
	await _tocar(&"mover_derecha")
	await _tocar(&"aceptar")
	await _hasta_pregunta()
	await _responder(1)
	comprobar(estado.equipo.size() == 1, "responder NO deja elegir otra vez")
	await _esperar(func() -> bool: return regalo._activo)
	await _fisica(2)
	await _tocar(&"aceptar")
	await _hasta_pregunta()
	var id_elegido: StringName = regalo._especies[regalo.indice].id
	await _responder(0)
	for i: int in 3000:
		if not nivel.en_escena:
			break
		if dialogo.activo:
			await _tocar(&"aceptar")
		await process_frame
	comprobar(estado.equipo.size() == 2 and estado.equipo[1].especie.id == id_elegido, "el regalo queda al final del equipo (%s)" % id_elegido)
	comprobar(estado.equipo[1].ps_actual == estado.equipo[1].ps_max() and estado.equipo[1].nivel == 5, "llega a nivel 5 con los PS llenos")
	await _fisica(3)
	comprobar(not jugador.bloqueado and nivel.get_node_or_null("Entidades/Contraparte") == null, "la contraparte se va y el jugador se mueve")


func _prueba_mapa() -> void:
	comprobar(nivel.josefina.casilla == JOSEFINA and nivel.albeiro.casilla == ALBEIRO and nivel.rosendo.casilla == ROSENDO, "Josefina, Albeiro y Rosendo en su sitio")
	for i: int in 5:
		comprobar(not jugador.casilla_libre(Vector2i(5 + i, 1)), "el subordinado %d tapa el hueco" % (i + 1))
	comprobar(not jugador.casilla_libre(Vector2i(4, 1)) and not jugador.casilla_libre(Vector2i(10, 1)), "los árboles cierran los lados del hueco")
	await _hablar_con(Vector2i(5, 1))
	comprobar(dialogo.activo, "los subordinados responden")
	await _cerrar_dialogo()
	await _hablar_con(ALBEIRO)
	comprobar(dialogo.activo, "Albeiro habla")
	await _cerrar_dialogo()
	estado.equipo[0].ps_actual = 1
	await _hablar_con(JOSEFINA)
	await _hasta_pregunta()
	await _responder(0)
	await _cerrar_dialogo()
	comprobar(estado.equipo[0].ps_actual == estado.equipo[0].ps_max(), "Josefina cura al equipo")
	# El camino del oeste no lleva a ningún sitio: avisa y devuelve al jugador.
	jugador.colocar(Vector2i(1, 5), Vector2i.LEFT)
	await _fisica(2)
	_tecla(&"mover_izquierda", true)
	await _esperar(func() -> bool: return dialogo.activo)
	_tecla(&"mover_izquierda", false)
	comprobar(dialogo.activo, "el camino del oeste avisa")
	await _cerrar_dialogo()
	await _esperar(func() -> bool: return not jugador.bloqueado)
	comprobar(jugador.casilla == Vector2i(1, 5), "y devuelve al jugador (%s)" % jugador.casilla)


func _prueba_subordinado() -> void:
	_fuerza(false)
	var monedas: int = estado.monedas
	await _hablar_con(ROSENDO)
	comprobar(await _jugar_combate(&"resultados_subordinado") == [MotorCombate.Resultado.DERROTA], "pierde contra el subordinado")
	comprobar(estado.monedas == monedas - 15, "perder quita 15 monedas")
	comprobar(jugador.casilla == JUNTO_JOSEFINA and estado.equipo[0].ps_actual == estado.equipo[0].ps_max(), "reaparece curado junto a Josefina")
	comprobar(nivel.subordinados[3].casilla == Vector2i(8, 1), "el subordinado vuelve a su sitio")
	comprobar(not estado.bandera(estado.BANDERA_SUBORDINADO_VENCIDO), "perder no lo marca como vencido")
	# Gana hablando desde cada lado de Rosendo: sale otro subordinado.
	_fuerza(true)
	monedas = estado.monedas
	jugador.colocar(Vector2i(6, 2), Vector2i.RIGHT)
	await _fisica(2)
	await _tocar(&"aceptar")
	comprobar(await _jugar_combate(&"resultados_subordinado", true) == [MotorCombate.Resultado.VICTORIA], "vence al subordinado")
	comprobar(estado.monedas == monedas + 25, "vencerlo da 25 monedas (%d → %d)" % [monedas, estado.monedas])
	await _hasta_pregunta()
	comprobar(nivel.subordinados[0].casilla == Vector2i(5, 1), "vuelve a su sitio tras perder")
	await _responder(1)
	await _cerrar_dialogo()
	comprobar(not jugador.bloqueado and nivel.resultados_rosendo.is_empty(), "con NO se puede ir a curar a sus dinos")


func _prueba_rosendo() -> void:
	_fuerza(false)
	var monedas: int = estado.monedas
	await _hablar_con(ROSENDO)
	comprobar(await _jugar_combate(&"resultados_rosendo") == [MotorCombate.Resultado.DERROTA], "después lucha directo con Rosendo (y pierde)")
	comprobar(nivel.resultados_subordinado.size() == 2, "el subordinado vencido no repite")
	comprobar(estado.monedas == monedas - 15 and jugador.casilla == JUNTO_JOSEFINA, "perder contra Rosendo: −15 y junto a Josefina")
	_fuerza(true)
	monedas = estado.monedas
	await _hablar_con(ROSENDO)
	comprobar(await _jugar_combate(&"resultados_rosendo") == [MotorCombate.Resultado.VICTORIA], "vence a Rosendo")
	comprobar(estado.monedas == monedas + 100, "vencer a Rosendo da 100 monedas (%d → %d)" % [monedas, estado.monedas])
	await _fisica(3)
	comprobar(nivel.get_node_or_null("Entidades/Rosendo") == null and nivel.get_node_or_null("Entidades/Subordinado3") == null, "Rosendo y sus hombres se van")
	comprobar(estado.bandera(estado.BANDERA_ROSENDO_VENCIDO), "bandera rosendo_vencido")


func _prueba_salidas_y_guardado() -> void:
	jugador.colocar(Vector2i(5, 2), Vector2i.UP)
	await _fisica(2)
	_tecla(&"mover_arriba", true)
	await _esperar(func() -> bool: return dialogo.activo)
	_tecla(&"mover_arriba", false)
	comprobar(jugador.casilla == Vector2i(5, 0) and "Próximamente" in _texto_dialogo(), "la salida norte queda abierta en todo el hueco (%s)" % jugador.casilla)
	await _cerrar_dialogo()
	jugador.colocar(Vector2i(7, 4), Vector2i.UP)
	nivel._guardar_posicion()
	comprobar(estado.guardar() == OK, "se guarda la partida")
	estado.reiniciar()
	comprobar(estado.cargar(), "se carga la partida")
	comprobar(estado.equipo_rosendo.size() == 2, "el equipo de Rosendo queda guardado")
	await _cargar_nivel(ESCENA)
	comprobar(nivel.get_node_or_null("Entidades/Rosendo") == null and not nivel.en_escena, "al cargar, la tribu no está y la contraparte no vuelve")
	comprobar(jugador.casilla == Vector2i(7, 4), "el jugador aparece donde guardó")
	# Ida y vuelta al Nivel 1 por el camino real.
	jugador.colocar(Vector2i(7, 8), Vector2i.DOWN)
	await _fisica(2)
	await _salir_hacia(&"mover_abajo")
	comprobar(current_scene.scene_file_path == ESCENA_NIVEL_1 and jugador.casilla == Vector2i(7, 1), "la salida sur vuelve al norte del Nivel 1 (%s)" % jugador.casilla)
	await _salir_hacia(&"mover_arriba")
	comprobar(current_scene.scene_file_path == ESCENA and jugador.casilla == Vector2i(7, 8), "y se puede volver a subir (%s)" % jugador.casilla)


## Equipo invencible o a punto de caer (las reglas del combate se prueban en prueba_combate).
func _fuerza(gana: bool) -> void:
	for dino: RefCounted in estado.equipo:
		for stat: String in dino.stats:
			dino.stats[stat] = 400 if gana else 5
		dino.curar_todo()
		if not gana:
			dino.ps_actual = 1
