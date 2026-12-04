extends PruebaNivel
## Postgame: las dos rutas completas, desde "Continuar" en el título hasta su final.
## Buena: nota, regalo, Albeiro, Arctodus, perder, volver y ganar. Mala: contraparte, Albeiro
## tendido, trono, perder y ganar la revancha. Después, "Continuar" repite el final.

const RUTA_PRUEBA: String = "user://prueba_postgame.json"
const POSTGAME: String = "res://scenes/cinematicas/postgame.tscn"
const FINAL: String = "res://scenes/cinematicas/final.tscn"
const TITULO: String = "res://scenes/ui/titulo.tscn"
const LADERA: String = "res://scenes/niveles/nivel_3_ladera.tscn"
const CUEVA: String = "res://scenes/niveles/nivel_4_cueva.tscn"
const CIMA: String = "res://scenes/niveles/nivel_5_postgame.tscn"
enum Final { BUENO, MALO, POSTGAME, RENACER, RUINA }


func ejecutar() -> void:
	_preparar(RUTA_PRUEBA)
	rng.seed = 21
	_prueba_equipo()
	await _ruta_buena()
	await _ruta_mala()
	_limpiar(RUTA_PRUEBA)


func _prueba_equipo() -> void:
	estado.nueva_partida("hombre", "", rng)
	var ultimos: Dictionary = {}
	for i: int in 40:
		var ids: Array = estado.crear_equipo_sekita_postgame().map(func(d: RefCounted) -> StringName: return d.especie.id)
		if ids.size() != 5 or ids.slice(0, 3) != Array(estado.equipo_sekita) or &"mamuthus" not in ids.slice(3) or &"saberbeast" not in ids.slice(3):
			comprobar(false, "equipo de Sekita del postgame no permitido: %s" % [ids])
		ultimos[ids[4]] = true
	comprobar(ultimos.size() == 2, "las dos bestias cierran el equipo de Sekita en orden al azar")


func _empezar(personaje: String, bandera: StringName) -> void:
	estado.nueva_partida(personaje, "Ñoco", rng)
	for id: StringName in [&"mozza", &"dracobeast", &"parasiphon"]:
		estado.agregar_dino(id)
	for b: StringName in [&"kelvin_vencido", &"albeiro_cueva", &"regalo_nivel_3", &"amigos_vencidos", &"presentado_josefina", &"presentado_arthur", bandera]:
		estado.poner_bandera(b)
	estado.escena_actual = POSTGAME
	estado.guardar()
	await _continuar()


# ------------------------------------------------------------------ final bueno

func _ruta_buena() -> void:
	await _empezar("mujer", &"final_bueno")
	await _hasta_escena(LADERA)
	comprobar(jugador.casilla == Vector2i(7, 8) and estado.equipo.size() == 3, "después de la nota, la ladera con el equipo intacto")
	comprobar(not nivel.has_node("Entidades/Kelvin") and not nivel.has_node("Entidades/Fuego"), "no quedan ni la tribu ni el fuego")
	await _hablar_con(Vector2i(7, 5))
	await _hasta_cartas()
	var cartas: Array = nivel.get_node("ElegirInicial")._especies.map(func(e: Resource) -> StringName: return e.id)
	comprobar(cartas == [&"carnivex", &"brontopress", &"spirokraken"], "se elige entre los más fuertes que no se tienen (%s)" % [cartas])
	await _tocar(&"mover_derecha")
	await _tocar(&"aceptar")
	await _hasta_pregunta()
	await _responder(0)
	await _pasar(_libre)
	comprobar(estado.tiene_dino(&"brontopress") and nivel.contraparte.casilla == Vector2i(8, 5), "Brontopress se une y la contraparte se aparta")
	for npc: Node in [nivel.josefina, nivel.arthur]:
		for vez: int in 2:
			await _hablar_con(npc.casilla)
			await _esperar(func() -> bool: return dialogo._caja._etiqueta.text.length() > 0)
			comprobar(("salva" in _texto_dialogo()) == (vez == 0), "%s agradece solo la primera vez: %s" % [npc.nombre, _texto_dialogo()])
			await _hasta_pregunta()
			await _tocar(&"cancelar")
			await _pasar(_libre)

	await _cargar_en(CUEVA, &"Sur")
	var pociones: int = estado.cantidad_objeto(&"superpocion")
	jugador.colocar(Vector2i(7, 3), Vector2i.UP)
	await _mantener(&"mover_arriba", 3)
	await _pasar(func() -> bool: return _libre() and nivel.albeiro.casilla != Vector2i(7, 1))
	comprobar(estado.cantidad_objeto(&"superpocion") == pociones + 1, "Albeiro da una Superpoción")
	jugador.colocar(Vector2i(7, 1), Vector2i.UP)
	await _mantener(&"mover_arriba", 4)
	await _hasta_escena(CIMA)
	var monedas: int = estado.monedas
	await _hasta_combate()
	comprobar(estado.equipo.size() == 5 and estado.equipo[4].especie.id == &"arctodus", "Arctodus es el último del equipo")
	_fuerza(false)
	comprobar(await _jugar_combate(&"resultados_sekita", true) == [MotorCombate.Resultado.DERROTA], "se puede perder contra Sekita")
	await _hasta_escena(LADERA)
	await _pasar(_libre)
	comprobar(jugador.casilla == Vector2i(4, 5) and estado.equipo.all(func(d: RefCounted) -> bool: return d.ps_actual == d.ps_max()) and estado.monedas == monedas,
			"al perder se vuelve a la ladera con el equipo curado y las mismas monedas")

	await _cargar_en(CIMA, &"Sur")
	await _pasar(_libre)
	comprobar(jugador.casilla == Vector2i(7, 8) and not dialogo.activo, "al volver no se repiten los eventos")
	await _hablar_con(nivel.sekita.casilla)
	await _hasta_combate()
	_fuerza(true)
	comprobar(await _jugar_combate(&"resultados_sekita", true) == [MotorCombate.Resultado.VICTORIA], "se puede ganar hablándole de nuevo")
	await _hasta_final(Final.POSTGAME)
	comprobar(estado.tiene_dino(&"arctodus") and estado.equipo.size() == 5, "Arctodus se queda en el equipo")
	await _comprobar_epilogo(Final.POSTGAME)


# ------------------------------------------------------------------ final malo

func _ruta_mala() -> void:
	await _empezar("mujer", &"final_malo")
	await _hasta_escena(CUEVA)
	comprobar(jugador.sprite.texture.resource_path.ends_with("hombre.png") and estado.nombre_visible() == "Genaro", "se juega con la contraparte")
	comprobar(not nivel.salida_sur.activa, "no se puede volver atrás")
	await _hablar_con(Vector2i(8, 1))
	await _pasar(_libre)
	comprobar(estado.cantidad_objeto(&"superpocion") == 1, "Albeiro tenía una Superpoción")
	await _hablar_con(Vector2i(8, 1))
	await _pasar(_libre)
	comprobar(estado.cantidad_objeto(&"superpocion") == 1, "solo una")
	jugador.colocar(Vector2i(7, 1), Vector2i.UP)
	await _mantener(&"mover_arriba", 4)
	await _hasta_escena(CIMA)
	await _hasta_combate()
	var presa: RefCounted = estado.equipo[3]
	comprobar(estado.equipo.size() == 5 and presa.especie.id in [&"brontopress", &"spirokraken"] and estado.equipo[4].especie.id == &"arctodus",
			"el dino que traía Arctodus y Arctodus se unen")
	comprobar(presa.ps_actual == ceili(presa.ps_max() * 0.75), "el dino que traía Arctodus tiene el 75 %% de sus PS (%d/%d)" % [presa.ps_actual, presa.ps_max()])
	_fuerza(false)
	comprobar(await _jugar_combate(&"resultados_sekita", true) == [MotorCombate.Resultado.DERROTA], "se puede perder contra Sekita en su trono")
	await _hasta_final(Final.RUINA)
	await _hasta_titulo()

	await _continuar()
	await _hasta_escena(CIMA)
	await _hasta_combate()
	comprobar(estado.equipo.size() == 5 and estado.equipo.all(func(d: RefCounted) -> bool: return d.ps_actual == d.ps_max()), "la revancha empieza con el equipo listo")
	_fuerza(true)
	comprobar(await _jugar_combate(&"resultados_sekita", true) == [MotorCombate.Resultado.VICTORIA], "se puede ganar la revancha")
	await _hasta_final(Final.RENACER)
	comprobar(estado.equipo.size() == 4 and not estado.tiene_dino(&"arctodus"), "Arctodus vuelve a su roca")
	await _comprobar_epilogo(Final.RENACER)


# ------------------------------------------------------------------ utilidades

func _comprobar_epilogo(tipo: int) -> void:
	await _hasta_titulo()
	await _continuar()
	comprobar(current_scene.scene_file_path == POSTGAME, "Continuar abre el prado")
	await _hasta_final(tipo)
	await _hasta_titulo()


func _continuar() -> void:
	estado.reiniciar()
	if current_scene == null or current_scene.scene_file_path != TITULO:
		change_scene_to_file(TITULO)
	await _esperar(func() -> bool: return current_scene != null and current_scene.scene_file_path == TITULO and current_scene._menu.activo)
	await _tocar(&"aceptar")
	await _esperar(func() -> bool: return current_scene._lista_partidas != null)
	await _tocar(&"aceptar")
	await _esperar(func() -> bool: return current_scene != null and current_scene.scene_file_path != TITULO)


func _cargar_en(escena: String, punto: StringName) -> void:
	estado.punto_entrada = punto
	await _cargar_nivel(escena)


func _libre() -> bool:
	return not dialogo.activo and not jugador.bloqueado and not transicion.ocupada


## Pulsa `aceptar` de vez en cuando hasta que se cumple la condición.
func _pasar(condicion: Callable) -> void:
	for i: int in 12000:
		if condicion.call():
			return
		if i % 6 == 0:
			await _tocar(&"aceptar")
		await process_frame
	comprobar(false, "la escena sigue avanzando")


func _hasta_escena(ruta: String) -> void:
	await _pasar(func() -> bool: return current_scene != null and current_scene.scene_file_path == ruta)
	nivel = current_scene
	jugador = nivel.get_node("Entidades/Jugador")
	if ruta != CIMA:
		await _esperar(func() -> bool: return not transicion.ocupada)
	await _fisica(3)


func _hasta_cartas() -> void:
	await _pasar(func() -> bool: return nivel.has_node("ElegirInicial") and not nivel.get_node("ElegirInicial")._cartas.is_empty())
	await _esperar(func() -> bool: return nivel.get_node("ElegirInicial")._activo)


func _hasta_combate() -> void:
	await _pasar(func() -> bool: return nivel.has_node("PantallaCombate") and nivel.get_node("PantallaCombate").motor != null)


func _hasta_final(tipo: int) -> void:
	await _pasar(func() -> bool: return current_scene != null and current_scene.scene_file_path == FINAL and not transicion.ocupada)
	comprobar(current_scene.tipo == tipo, "empieza el final %s" % Final.keys()[tipo])


func _hasta_titulo() -> void:
	await _pasar(func() -> bool: return current_scene != null and current_scene.scene_file_path == TITULO and not transicion.ocupada)
