extends PruebaNivel
## Hito 8: el Nivel 1 (Tribu Guanaco) se juega con teclas simuladas.
## Comprar con Arthur (cantidad, confirmación, sin monedas), curar con Josefina, perder
## contra Steller (−15 monedas, equipo curado, aparece junto a Josefina), volver a
## intentarlo y ganar (+100 monedas, Superpoción, Steller se aparta), salida norte abierta
## (lleva al Nivel 2) y que todo quede guardado.

const ESCENA: String = "res://scenes/niveles/nivel_1_guanaco.tscn"
const RUTA_PRUEBA: String = "user://prueba_nivel_1.json"
const ARTHUR: Vector2i = Vector2i(4, 4)
const JOSEFINA: Vector2i = Vector2i(10, 4)
const STELLER: Vector2i = Vector2i(7, 1)
const STELLER_APARTADO: Vector2i = Vector2i(6, 1)
const JUNTO_JOSEFINA: Vector2i = Vector2i(10, 5)
const ESCENA_NIVEL_2: String = "res://scenes/niveles/nivel_2_tesos.tscn"
## Casillas de tienda en el atlas (índices 11 a 14 de 8 columnas).
const CASILLAS_TIENDA: Array[Vector2i] = [Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1)]

func ejecutar() -> void:
	_preparar(RUTA_PRUEBA)
	rng.seed = 81
	var semilla: RandomNumberGenerator = RandomNumberGenerator.new()
	semilla.seed = 800
	estado.nueva_partida("hombre", "", semilla)
	estado.dar_dino_inicial(&"t_rey")
	estado.poner_bandera(estado.BANDERA_BOLSA_ABIERTA)
	estado.poner_bandera(estado.BANDERA_TUTORIAL_HECHO)
	estado.punto_entrada = &"Sur"
	await _cargar_nivel(ESCENA)

	_prueba_distribucion()
	await _prueba_steller_tapa_la_salida()
	await _prueba_arthur()
	await _prueba_josefina()
	await _prueba_derrota()
	await _prueba_victoria()
	await _prueba_salida_y_guardado()

	_limpiar(RUTA_PRUEBA)


# ------------------------------------------------------------------ pruebas

func _prueba_distribucion() -> void:
	comprobar(jugador.casilla == Vector2i(7, 8) and jugador.direccion == Vector2i.UP, "entra por el sur mirando al norte (%s)" % jugador.casilla)
	comprobar(nivel.arthur.casilla == ARTHUR, "Arthur está en el centro-izquierda %s" % nivel.arthur.casilla)
	comprobar(nivel.josefina.casilla == JOSEFINA, "Josefina está en el centro-derecha %s" % nivel.josefina.casilla)
	comprobar(nivel.steller.casilla == STELLER, "Steller tapa la salida norte %s" % nivel.steller.casilla)
	comprobar(nivel.arthur.sprite.texture != null and nivel.steller.sprite.texture != null, "los NPC tienen su hoja de sprites")
	comprobar(_hay_tienda_cerca(ARTHUR), "hay una tienda de pieles junto a Arthur")
	comprobar(_hay_tienda_cerca(JOSEFINA), "hay una tienda de pieles junto a Josefina")
	comprobar(not _hay_tienda_cerca(STELLER), "Steller no tiene tienda de pieles")


func _prueba_steller_tapa_la_salida() -> void:
	jugador.colocar(STELLER + Vector2i.DOWN, Vector2i.UP)
	await _fisica(2)
	await _mantener(&"mover_arriba", 30)
	comprobar(jugador.casilla == STELLER + Vector2i.DOWN, "Steller no deja pasar")
	# El hueco donde se apartará Steller no se puede ocupar antes.
	comprobar(not jugador.casilla_libre(STELLER_APARTADO + Vector2i.DOWN) and not jugador.casilla_libre(STELLER_APARTADO + Vector2i.LEFT),
			"el hueco de Steller está cerrado por el arbusto y el cráneo")


func _prueba_arthur() -> void:
	var pociones: int = estado.cantidad_objeto(&"pocion")
	var veces: Dictionary = {"n": 0}
	nivel.arthur.revisado.connect(func(_j: Node) -> void: veces["n"] += 1)
	# 150 monedas: el máximo es 3; abajo desde 1 da la vuelta a 3, arriba vuelve a 1 y sube a 2.
	await _hablar_con(ARTHUR)
	await _hasta_pregunta()
	comprobar(dialogo._panel_opciones.visible, "Arthur saluda y pregunta (COMPRAR / SALIR)")
	await _responder(0)
	var tienda: Node = await _esperar_nodo("Tienda")
	comprobar(tienda != null, "COMPRAR abre la tienda")
	if tienda == null:
		return
	await _esperar(func() -> bool: return tienda.lista.activo)
	await _tocar(&"aceptar")  # POCIÓN
	await _esperar(func() -> bool: return tienda.eligiendo_cantidad)
	comprobar(tienda.cantidad == 1, "la cantidad empieza en 1")
	await _tocar(&"mover_abajo")
	comprobar(tienda.cantidad == 3, "abajo desde 1 da la vuelta al máximo (3 con 150 monedas): %d" % tienda.cantidad)
	await _tocar(&"mover_arriba")
	await _tocar(&"mover_arriba")
	comprobar(tienda.cantidad == 2, "arriba suma 1 (%d)" % tienda.cantidad)
	await _tocar(&"aceptar")
	await _hasta_pregunta()
	comprobar(dialogo._panel_opciones.visible, "pide confirmar la compra")
	await _responder(0)
	await _cerrar_dialogo()
	comprobar(estado.monedas == 50, "2 pociones cuestan 100 monedas (quedan %d)" % estado.monedas)
	comprobar(estado.cantidad_objeto(&"pocion") == pociones + 2, "se reciben 2 pociones")
	# Cancelar en la cantidad no compra nada.
	await _esperar(func() -> bool: return tienda.lista.activo)
	await _tocar(&"aceptar")
	await _esperar(func() -> bool: return tienda.eligiendo_cantidad)
	await _tocar(&"cancelar")
	await _fisica(4)
	comprobar(estado.monedas == 50, "cancelar la cantidad no compra")
	# Comprar 1 más (máximo 1 con 50 monedas) y responder NO primero.
	await _esperar(func() -> bool: return tienda.lista.activo)
	await _tocar(&"aceptar")
	await _esperar(func() -> bool: return tienda.eligiendo_cantidad)
	await _tocar(&"mover_derecha")
	comprobar(tienda.cantidad == 1, "con 50 monedas solo se puede comprar 1")
	await _tocar(&"aceptar")
	await _hasta_pregunta()
	await _responder(1)
	await _fisica(4)
	comprobar(estado.monedas == 50, "responder NO no compra")
	await _esperar(func() -> bool: return tienda.lista.activo)
	await _tocar(&"aceptar")
	await _esperar(func() -> bool: return tienda.eligiendo_cantidad)
	await _tocar(&"aceptar")
	await _hasta_pregunta()
	await _responder(0)
	await _cerrar_dialogo()
	comprobar(estado.monedas == 0 and estado.cantidad_objeto(&"pocion") == pociones + 3, "compra la última poción (monedas %d)" % estado.monedas)
	# Sin monedas: avisa y no compra.
	await _esperar(func() -> bool: return tienda.lista.activo)
	await _tocar(&"aceptar")
	await _fisica(6)
	comprobar(dialogo.activo and "suficientes monedas" in _texto_dialogo(), "sin monedas: «No tienes suficientes monedas.»")
	await _cerrar_dialogo()
	comprobar(estado.cantidad_objeto(&"pocion") == pociones + 3, "sin monedas no se compra")
	# Arthur también vende Hierba Med.
	estado.sumar_monedas(80)
	await _esperar(func() -> bool: return tienda.lista.activo)
	await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _esperar(func() -> bool: return tienda.eligiendo_cantidad)
	await _tocar(&"aceptar")
	await _hasta_pregunta()
	await _responder(0)
	await _cerrar_dialogo()
	comprobar(estado.monedas == 5 and estado.cantidad_objeto(&"hierba_med") == 1, "la Hierba Med. cuesta 75 (monedas %d)" % estado.monedas)
	estado.restar_monedas(5)
	# SALIR cierra la tienda y Arthur se despide.
	await _esperar(func() -> bool: return tienda.lista.activo)
	await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _fisica(4)
	await _cerrar_dialogo()
	await _fisica(4)
	comprobar(nivel.get_node_or_null("Tienda") == null, "SALIR cierra la tienda")
	comprobar(not jugador.bloqueado and not dialogo.activo, "tras hablar con Arthur el jugador vuelve a moverse")
	comprobar(nivel.arthur.direccion == Vector2i.DOWN, "Arthur mira al jugador (que le habla desde abajo)")
	await _fisica(20)
	comprobar(veces["n"] == 1 and not dialogo.activo, "la tecla que cierra el último texto no vuelve a hablar con Arthur (%d veces)" % veces["n"])
	estado.sumar_monedas(100)


func _prueba_josefina() -> void:
	var dino: RefCounted = estado.dino_principal()
	dino.ps_actual = 3
	dino.pa_actuales[0] = 0
	# SALIR no cura.
	await _hablar_con(JOSEFINA)
	await _hasta_pregunta()
	await _responder(1)
	await _cerrar_dialogo()
	comprobar(dino.ps_actual == 3, "SALIR no cura")
	await _hablar_con(JOSEFINA)
	await _hasta_pregunta()
	comprobar(dialogo._panel_opciones.visible, "Josefina saluda y pregunta (CURAR / SALIR)")
	await _responder(0)
	await _cerrar_dialogo()
	comprobar(dino.ps_actual == dino.ps_max(), "CURAR restaura los PS (%d/%d)" % [dino.ps_actual, dino.ps_max()])
	comprobar(dino.pa_actuales[0] == dino.movimientos()[0].pa_max, "CURAR restaura los PA")
	comprobar(estado.monedas == 100, "curar es gratis")


func _prueba_derrota() -> void:
	var dino: RefCounted = estado.dino_principal()
	_fuerza(false)  # así pierde enseguida
	var monedas: int = estado.monedas
	await _hablar_con(STELLER)
	var resultado: Array[int] = await _jugar_combate(&"resultados_steller")
	comprobar(resultado == [MotorCombate.Resultado.DERROTA], "con 1 PS pierde contra Steller (%s)" % [resultado])
	comprobar(estado.monedas == monedas - 15, "perder quita 15 monedas (%d → %d)" % [monedas, estado.monedas])
	comprobar(dino.ps_actual == dino.ps_max(), "tras perder, el equipo está curado")
	comprobar(jugador.casilla == JUNTO_JOSEFINA and jugador.direccion == Vector2i.UP, "reaparece junto a Josefina (%s)" % jugador.casilla)
	comprobar(not transicion.esta_en_negro(), "la pantalla vuelve a verse")
	comprobar(not estado.bandera(estado.BANDERA_STELLER_VENCIDO), "perder no marca a Steller como vencido")
	comprobar(nivel.steller.casilla == STELLER, "Steller sigue tapando la salida")
	comprobar(estado.escena_actual == ESCENA and estado.posicion_jugador == JUNTO_JOSEFINA, "la posición junto a Josefina queda guardada")


func _prueba_victoria() -> void:
	# Un dino muy fuerte para ganar seguro (las reglas del combate se prueban en prueba_combate).
	var dino: RefCounted = estado.dino_principal()
	for stat: String in dino.stats:
		dino.stats[stat] = 400
	dino.curar_todo()
	var monedas: int = estado.monedas
	var superpociones: int = estado.cantidad_objeto(&"superpocion")
	await _hablar_con(STELLER)
	var resultado: Array[int] = await _jugar_combate(&"resultados_steller")
	comprobar(resultado == [MotorCombate.Resultado.VICTORIA], "gana contra Steller (%s)" % [resultado])
	comprobar(estado.ultima_visita().begins_with("En la última visita, %s derrotó a Steller con ayuda de su " % estado.nombre_jugador), estado.ultima_visita())
	comprobar(estado.monedas == monedas + 100, "vencer a Steller da 100 monedas en lugar de 25 (%d → %d)" % [monedas, estado.monedas])
	comprobar(estado.cantidad_objeto(&"superpocion") == superpociones + 1, "Steller entrega 1 Superpoción")
	comprobar(estado.bandera(estado.BANDERA_STELLER_VENCIDO), "bandera steller_vencido")
	comprobar(nivel.steller.casilla == STELLER_APARTADO, "Steller se corre una casilla a la izquierda (%s)" % nivel.steller.casilla)
	comprobar(nivel.steller.position.is_equal_approx(Vector2(STELLER_APARTADO * 16) + Vector2(8, 8)), "Steller queda alineado en su casilla")
	comprobar(jugador.casilla_libre(STELLER), "la casilla de Steller queda libre")
	# Hablarle otra vez: "Suerte en tu viaje, guerrero." y no hay otro combate.
	jugador.colocar(STELLER, Vector2i.LEFT)
	await _tocar(&"aceptar")
	await _fisica(6)
	await _hasta_ultimo_texto()
	comprobar("Suerte en tu viaje, guerrero." in _texto_dialogo(), "después, Steller dice «Suerte en tu viaje, guerrero.»")
	await _cerrar_dialogo()
	comprobar(nivel.resultados_steller.size() == 2, "no hay otro combate tras vencerlo")


func _prueba_salida_y_guardado() -> void:
	jugador.colocar(STELLER + Vector2i.DOWN, Vector2i.UP)
	await _fisica(2)
	await _salir_hacia(&"mover_arriba")
	comprobar(current_scene.scene_file_path == ESCENA_NIVEL_2, "la salida norte lleva al Nivel 2 (%s)" % current_scene.scene_file_path)
	await _cargar_nivel(ESCENA)
	# Guardar, cargar y volver a entrar: Steller sigue apartado.
	jugador.colocar(Vector2i(7, 3), Vector2i.UP)
	await _fisica(2)
	nivel._guardar_posicion()
	comprobar(estado.guardar() == OK, "se guarda la partida")
	estado.reiniciar()
	comprobar(estado.cargar(), "se carga la partida")
	await _cargar_nivel(ESCENA)
	comprobar(nivel.steller.casilla == STELLER_APARTADO, "al cargar, Steller sigue apartado")
	comprobar(jugador.casilla == Vector2i(7, 3), "al cargar, el jugador aparece donde guardó")
	comprobar(estado.cantidad_objeto(&"superpocion") >= 1, "la Superpoción queda guardada")
	# Una partida nueva vuelve a tener a Steller en la salida.
	estado.nueva_partida("hombre", "", rng)
	estado.dar_dino_inicial(&"mozza")
	estado.punto_entrada = &"Sur"
	await _cargar_nivel(ESCENA)
	comprobar(nivel.steller.casilla == STELLER, "en una partida nueva Steller tapa la salida")


func _hay_tienda_cerca(c: Vector2i) -> bool:
	var obstaculos: TileMapLayer = nivel.get_node("Obstaculos")
	for dx: int in range(-2, 3):
		for dy: int in range(-2, 3):
			if obstaculos.get_cell_atlas_coords(c + Vector2i(dx, dy)) in CASILLAS_TIENDA:
				return true
	return false
