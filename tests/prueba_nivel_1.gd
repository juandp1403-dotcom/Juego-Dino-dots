extends PruebaBase
## Hito 8: el Nivel 1 (Tribu Guanaco) se juega con teclas simuladas.
## Comprar con Arthur (cantidad, confirmación, sin monedas), curar con Josefina, perder
## contra Steller (−15 monedas, equipo curado, aparece junto a Josefina), volver a
## intentarlo y ganar (+100 monedas, Superpoción, Steller se aparta), salida norte abierta
## ("Próximamente…") y que todo quede guardado.

const ESCENA: String = "res://scenes/niveles/nivel_1_guanaco.tscn"
const RUTA_PRUEBA: String = "user://prueba_nivel_1.json"
const ARTHUR: Vector2i = Vector2i(4, 4)
const JOSEFINA: Vector2i = Vector2i(10, 4)
const STELLER: Vector2i = Vector2i(7, 1)
const STELLER_APARTADO: Vector2i = Vector2i(6, 1)
const JUNTO_JOSEFINA: Vector2i = Vector2i(10, 5)
const SALIDA_NORTE: Vector2i = Vector2i(7, 0)
## Casillas de tienda en el atlas (índices 11 a 14 de 8 columnas).
const CASILLAS_TIENDA: Array[Vector2i] = [Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1)]
const MAX_SEGUNDOS: float = 300.0
const MAX_CUADROS_COMBATE: int = 30000
const ESCALA_TIEMPO: float = 10.0

var nivel: Node2D
var jugador: Node2D
var dialogo: Node
var estado: Node
var transicion: Node
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func ejecutar() -> void:
	create_timer(MAX_SEGUNDOS, true, false, true).timeout.connect(func() -> void:
		printerr("  FALLO: la prueba superó %d s (¿se quedó atascada?)" % MAX_SEGUNDOS)
		quit(1))
	dialogo = autoload("Dialogo")
	estado = autoload("EstadoJuego")
	transicion = autoload("Transicion")
	estado.ruta_guardado = RUTA_PRUEBA
	Engine.time_scale = ESCALA_TIEMPO
	rng.seed = 81
	var semilla: RandomNumberGenerator = RandomNumberGenerator.new()
	semilla.seed = 800
	estado.nueva_partida("hombre", "", semilla)
	estado.dar_dino_inicial(&"t_rey")
	estado.poner_bandera(estado.BANDERA_BOLSA_ABIERTA)
	estado.poner_bandera(estado.BANDERA_TUTORIAL_HECHO)
	estado.punto_entrada = &"Sur"
	await _cargar_nivel()

	_prueba_distribucion()
	await _prueba_steller_tapa_la_salida()
	await _prueba_arthur()
	await _prueba_josefina()
	await _prueba_derrota()
	await _prueba_victoria()
	await _prueba_salida_y_guardado()

	Engine.time_scale = 1.0
	estado.ruta_guardado = estado.RUTA_GUARDADO_POR_DEFECTO
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA_PRUEBA))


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
	dino.ps_actual = 1  # así pierde enseguida
	var monedas: int = estado.monedas
	await _hablar_con(STELLER)
	var resultado: Array[int] = await _jugar_combate()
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
	var resultado: Array[int] = await _jugar_combate()
	comprobar(resultado == [MotorCombate.Resultado.VICTORIA], "gana contra Steller (%s)" % [resultado])
	comprobar(estado.monedas == monedas + 100, "vencer a Steller da 100 monedas en lugar de 25 (%d → %d)" % [monedas, estado.monedas])
	comprobar(estado.cantidad_objeto(&"superpocion") == superpociones + 1, "Steller entrega 1 Superpoción")
	comprobar(estado.bandera(estado.BANDERA_STELLER_VENCIDO), "bandera steller_vencido")
	comprobar(nivel.steller.casilla == STELLER_APARTADO, "Steller se corre una casilla a la izquierda (%s)" % nivel.steller.casilla)
	comprobar(nivel.steller.position.is_equal_approx(Vector2(STELLER_APARTADO * 16) + Vector2(8, 8)), "Steller queda alineado en su casilla")
	comprobar(jugador.casilla_libre(STELLER), "la casilla de Steller queda libre")
	# Hablarle otra vez: "Suerte en tu viaje guerrero." y no hay otro combate.
	jugador.colocar(STELLER, Vector2i.LEFT)
	await _tocar(&"aceptar")
	await _fisica(6)
	await _hasta_ultimo_texto()
	comprobar("Suerte en tu viaje guerrero." in _texto_dialogo(), "después, Steller dice «Suerte en tu viaje guerrero.»")
	await _cerrar_dialogo()
	comprobar(nivel.resultados_steller.size() == 2, "no hay otro combate tras vencerlo")


func _prueba_salida_y_guardado() -> void:
	jugador.colocar(STELLER + Vector2i.DOWN, Vector2i.UP)
	await _fisica(2)
	_tecla(&"mover_arriba", true)
	for i: int in 300:
		await physics_frame
		if dialogo.activo:
			break
	_tecla(&"mover_arriba", false)
	comprobar(jugador.casilla == SALIDA_NORTE, "la salida norte queda abierta (llega a %s)" % jugador.casilla)
	comprobar(dialogo.activo and "Próximamente" in _texto_dialogo(), "la salida norte muestra «Próximamente…»")
	await _cerrar_dialogo()
	# Guardar, cargar y volver a entrar: Steller sigue apartado.
	jugador.colocar(Vector2i(7, 3), Vector2i.UP)
	await _fisica(2)
	nivel._guardar_posicion()
	comprobar(estado.guardar() == OK, "se guarda la partida")
	estado.reiniciar()
	comprobar(estado.cargar(), "se carga la partida")
	await _cargar_nivel()
	comprobar(nivel.steller.casilla == STELLER_APARTADO, "al cargar, Steller sigue apartado")
	comprobar(jugador.casilla == Vector2i(7, 3), "al cargar, el jugador aparece donde guardó")
	comprobar(estado.cantidad_objeto(&"superpocion") >= 1, "la Superpoción queda guardada")
	# Una partida nueva vuelve a tener a Steller en la salida.
	estado.nueva_partida("hombre", "", rng)
	estado.dar_dino_inicial(&"mozza")
	estado.punto_entrada = &"Sur"
	await _cargar_nivel()
	comprobar(nivel.steller.casilla == STELLER, "en una partida nueva Steller tapa la salida")


# ------------------------------------------------------------------ combate

## Juega el combate que empieza al hablar con Steller: LUCHAR con el ataque de más
## potencia, y `aceptar` para pasar textos. Devuelve los resultados nuevos.
func _jugar_combate() -> Array[int]:
	var antes: int = nivel.resultados_steller.size()
	var cuadros: int = 0
	while cuadros < MAX_CUADROS_COMBATE:
		cuadros += 1
		if nivel.resultados_steller.size() > antes and not dialogo.activo and not jugador.bloqueado and not transicion.ocupada \
				and nivel.get_node_or_null("PantallaCombate") == null:
			break
		var pc: Node = nivel.get_node_or_null("PantallaCombate")
		if pc != null and pc.menu_movimientos.activo:
			var objetivo: int = _mejor_movimiento(pc.motor.jugador.dino)
			while pc.menu_movimientos.activo and pc.menu_movimientos.indice != objetivo:
				await _tocar(&"mover_abajo" if pc.menu_movimientos.indice < objetivo else &"mover_arriba")
			await _tocar(&"aceptar")
			continue
		if pc != null and pc.menu_acciones.activo and pc.menu_acciones.indice != 0:
			await _tocar(&"mover_arriba" if pc.menu_acciones.indice >= 2 else &"mover_izquierda")
			continue
		await _tocar(&"aceptar")
	comprobar(cuadros < MAX_CUADROS_COMBATE, "el combate contra Steller termina")
	await _fisica(4)
	var nuevos: Array[int] = []
	for r: int in nivel.resultados_steller.slice(antes):
		nuevos.append(r)
	return nuevos


func _mejor_movimiento(dino: RefCounted) -> int:
	var mejor: int = 0
	var movs: Array = dino.movimientos()
	for i: int in movs.size():
		if dino.pa_actuales[i] > 0 and movs[i].potencia > movs[mejor].potencia:
			mejor = i
	return mejor


# ------------------------------------------------------------------ utilidades

func _cargar_nivel() -> void:
	if current_scene != null and is_instance_valid(current_scene):
		current_scene.queue_free()
		await process_frame
	nivel = (load(ESCENA) as PackedScene).instantiate()
	root.add_child(nivel)
	current_scene = nivel
	await _fisica(3)
	jugador = nivel.get_node("Entidades/Jugador")


func _hay_tienda_cerca(c: Vector2i) -> bool:
	var obstaculos: TileMapLayer = nivel.get_node("Obstaculos")
	for dx: int in range(-2, 3):
		for dy: int in range(-2, 3):
			if obstaculos.get_cell_atlas_coords(c + Vector2i(dx, dy)) in CASILLAS_TIENDA:
				return true
	return false


## Se pone debajo del NPC, mirando hacia arriba, y pulsa `aceptar`.
func _hablar_con(npc: Vector2i) -> void:
	jugador.colocar(npc + Vector2i.DOWN, Vector2i.UP)
	await _fisica(2)
	await _tocar(&"aceptar")
	await _fisica(4)


func _texto_dialogo() -> String:
	return dialogo._caja._etiqueta.text


## Pasa textos con `aceptar` hasta que aparecen las opciones de una pregunta. Solo pulsa
## cuando una página está completa y esperando: si pulsara mientras se escribe la pregunta,
## la pulsación podría elegir la primera opción en cuanto aparecen.
func _hasta_pregunta() -> void:
	for i: int in 3000:
		if dialogo._panel_opciones.visible:
			await _fisica(2)
			return
		if dialogo.activo and dialogo._caja.visible and dialogo._caja._etiqueta.visible_characters == -1:
			await _tocar(&"aceptar")
			await _fisica(2)
		else:
			await process_frame


## Pasa textos hasta la última página del diálogo actual (sin cerrarlo).
func _hasta_ultimo_texto() -> void:
	for i: int in 10:
		await _fisica(20)


func _responder(indice: int) -> void:
	for i: int in indice:
		await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _fisica(3)


func _cerrar_dialogo() -> void:
	for i: int in 80:
		if not dialogo.activo:
			break
		await _tocar(&"aceptar")
		await _fisica(3)
	await _fisica(3)


## Espera a que se cumpla la condición y luego 2 cuadros más: los menús ignoran el cuadro
## en que se activan (la pulsación que los abrió no debe elegir nada).
func _esperar(condicion: Callable, maximo: int = 600) -> void:
	for i: int in maximo:
		if condicion.call():
			break
		await process_frame
	await process_frame
	await process_frame


func _esperar_nodo(nombre: String) -> Node:
	for i: int in 300:
		var nodo: Node = nivel.get_node_or_null(nombre)
		if nodo != null:
			return nodo
		await process_frame
	return null


func _mantener(accion: StringName, cuadros: int) -> void:
	_tecla(accion, true)
	await _fisica(cuadros)
	_tecla(accion, false)
	await _fisica(2)


func _tecla(accion: StringName, pulsada: bool) -> void:
	var evento: InputEventAction = InputEventAction.new()
	evento.action = accion
	evento.pressed = pulsada
	Input.parse_input_event(evento)


## Pulsa y suelta. Espera un cuadro más al final para que los `_process` de la interfaz
## hayan leído la tecla antes de comprobar nada.
func _tocar(accion: StringName) -> void:
	_tecla(accion, true)
	await process_frame
	await physics_frame
	_tecla(accion, false)
	await process_frame
	await process_frame


func _fisica(cuadros: int) -> void:
	for i: int in cuadros:
		await physics_frame
