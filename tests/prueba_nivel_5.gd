extends PruebaNivel
## Hito 13: el Nivel 5 (Cima) se juega de principio a fin con cada bestia: Sekita habla, el
## jugador se acerca a la boca del volcán, elige, gana o pierde el combate final y ve su final.

const ESCENA: String = "res://scenes/niveles/nivel_5_cima.tscn"
const ESCENA_FINAL: String = "res://scenes/cinematicas/final.tscn"
const ESCENA_TITULO: String = "res://scenes/ui/titulo.tscn"
const RUTA_PRUEBA: String = "user://prueba_nivel_5.json"


func ejecutar() -> void:
	_preparar(RUTA_PRUEBA)
	rng.seed = 14
	_prueba_equipo()
	await _prueba_final(0, true)
	await _prueba_final(1, false)
	_limpiar(RUTA_PRUEBA)


func _prueba_equipo() -> void:
	for i: int in 60:
		estado.nueva_partida("hombre", "", rng)
		var equipo: Array = estado.crear_equipo_sekita(&"mamuthus").map(func(d: RefCounted) -> Resource: return d.especie)
		var ids: Dictionary = {}
		for especie: Resource in equipo:
			ids[especie.id] = true
		var correcto: bool = equipo.size() == 4 and ids.size() == 4 and equipo[0].es_inicial and not equipo[1].es_inicial \
				and equipo[1].tipo != equipo[0].tipo and equipo[2].tipo != "Tierra" and equipo[1].tipo != "Tierra" and equipo[3].id == &"mamuthus"
		if not correcto:
			comprobar(false, "equipo de Sekita no permitido: %s" % [ids.keys()])
	var datos: Dictionary = estado.a_diccionario()
	var antes: Array = estado.equipo_sekita.duplicate()
	comprobar(antes.size() == 3 and estado.desde_diccionario(datos) and estado.equipo_sekita == antes, "el equipo de Sekita se guarda")
	datos.erase("equipo_sekita")
	comprobar(estado.desde_diccionario(datos) and estado.crear_equipo_sekita(&"saberbeast").size() == 4, "las partidas anteriores sortean el equipo de Sekita")


func _prueba_final(carta: int, gana: bool) -> void:
	var bestia: StringName = [&"saberbeast", &"mamuthus"][carta]
	var otra: StringName = [&"mamuthus", &"saberbeast"][carta]
	estado.nueva_partida("mujer", "", rng)
	estado.dar_dino_inicial(&"mozza")
	estado.agregar_dino(&"trice")
	estado.agregar_dino(&"carnivex")
	estado.punto_entrada = &"Sur"
	await _cargar_nivel(ESCENA)
	var monedas: int = estado.monedas
	comprobar(jugador.bloqueado, "Sekita empieza a hablar solo")
	for i: int in 6000:
		var pantalla: Node = nivel.get_node_or_null("ElegirInicial")
		if pantalla != null and pantalla._activo:
			break
		if dialogo.activo:
			await _tocar(&"aceptar")
		await process_frame
	comprobar(jugador.casilla == Vector2i(7, 4), "el jugador queda frente a la boca del volcán (%s)" % jugador.casilla)
	comprobar(nivel.get_node("ElegirInicial")._cartas.size() == 2, "se elige entre las dos bestias")
	await _fisica(3)
	if carta == 1:
		await _tocar(&"mover_derecha")
	await _tocar(&"aceptar")
	await _hasta_pregunta()
	await _responder(0)
	comprobar(estado.equipo.size() == 4 and estado.equipo[3].especie.id == bestia, "%s se une al equipo" % bestia)
	_fuerza(gana)
	for i: int in 4000:
		if nivel.get_node_or_null("PantallaCombate") != null and nivel.get_node("PantallaCombate").motor != null:
			break
		if dialogo.activo:
			await _tocar(&"aceptar")
		await process_frame
	var rivales: Array = nivel.get_node("PantallaCombate").motor.dinos_rivales
	comprobar(rivales.size() == 4 and rivales[3].especie.id == otra, "Sekita lucha con la otra bestia (%s)" % otra)
	var esperado: int = MotorCombate.Resultado.VICTORIA if gana else MotorCombate.Resultado.DERROTA
	comprobar(await _jugar_combate(&"resultados_sekita", true) == [esperado], "el combate final se juega hasta el final (%s)" % ("ganar" if gana else "perder"))
	comprobar(estado.monedas == monedas, "el combate final no cambia las monedas")
	for i: int in 4000:
		if current_scene != null and current_scene.scene_file_path == ESCENA_FINAL and not transicion.ocupada:
			break
		if dialogo.activo:
			await _tocar(&"aceptar")
		await process_frame
	comprobar(current_scene.scene_file_path == ESCENA_FINAL and current_scene.tipo == (0 if gana else 1), "empieza el final %s" % ("bueno" if gana else "malo"))
	comprobar(estado.equipo.size() == 3, "la bestia deja el equipo")
	await _hasta_titulo()
	comprobar(current_scene.scene_file_path == ESCENA_TITULO, "después se vuelve al título")

	# "Continuar" empieza el postgame.
	estado.reiniciar()
	await _fisica(6)
	await _tocar(&"aceptar")
	await _fisica(6)
	await _tocar(&"aceptar")   # la partida de la lista
	for i: int in 600:
		if current_scene != null and current_scene.scene_file_path == estado.ESCENA_POSTGAME and not transicion.ocupada:
			break
		await process_frame
	comprobar(current_scene.scene_file_path == estado.ESCENA_POSTGAME, "Continuar empieza el postgame")
	comprobar(estado.equipo.size() == 3 and estado.personaje == "mujer", "la partida guardada conserva al equipo")


func _hasta_titulo() -> void:
	for i: int in 6000:
		if current_scene != null and current_scene.scene_file_path == ESCENA_TITULO and not transicion.ocupada:
			break
		if current_scene != null and current_scene.scene_file_path == ESCENA_FINAL and i % 20 == 0:
			await _tocar(&"aceptar")
		await process_frame
