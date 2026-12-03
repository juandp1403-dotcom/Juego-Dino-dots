extends PruebaBase
## Hitos 5 y 9: la pantalla de combate.
## 1) Combates completos con pulsaciones al azar (predomina `aceptar`): terminan sin errores y
##    la interfaz aplica premios, castigos y objetos. Incluye un 3 contra 3.
## 2) Con teclas concretas: DINOS → CAMBIAR gasta el turno; no se puede cambiar al que lucha;
##    la MOCHILA cura a un dino del banco; el cambio obligado no se puede cancelar; los puntos
##    del equipo; el entrenador habla con su retrato entre dinos. Ya no existe HUIR.

const ESCENA_COMBATE: String = "res://scenes/combate/pantalla_combate.tscn"
const MAX_SEGUNDOS: float = 120.0
const ESCALA_TIEMPO: float = 20.0
const MAX_CUADROS_ESPERA: int = 20000
const ACCIONES: Array[StringName] = [&"aceptar", &"aceptar", &"aceptar", &"aceptar", &"aceptar", &"aceptar",
	&"mover_abajo", &"mover_derecha", &"mover_arriba", &"mover_izquierda", &"cancelar"]

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _estado: Node
var _catalogo: Node
var _pantalla: Node
var _resultado: Array[int] = [-1]


func ejecutar() -> void:
	_rng.seed = 99
	Engine.time_scale = ESCALA_TIEMPO
	_estado = autoload("EstadoJuego")
	_catalogo = autoload("Catalogo")
	_estado.ruta_guardado = "user://prueba_pantalla.json"
	var juego_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	juego_rng.seed = 5
	_estado.nueva_partida(_estado.PERSONAJE_HOMBRE, "Prueba", juego_rng)

	# 1) Tutorial: T-Rey contra Trice, sin castigo.
	_estado.dar_dino_inicial(&"t_rey")
	var r1: int = await _jugar([_estado.crear_dino(&"trice")] as Array[DinoInstancia],
		{"modo_ia": IaRival.MODO_SUAVE, "monedas_derrota": 0}, juego_rng)
	comprobar(r1 in [MotorCombate.Resultado.VICTORIA, MotorCombate.Resultado.DERROTA], "Tutorial termina en victoria o derrota (%d)" % r1)
	var esperadas: int = Balance.MONEDAS_INICIALES + (Balance.MONEDAS_VICTORIA if r1 == MotorCombate.Resultado.VICTORIA else 0)
	comprobar(_estado.monedas == esperadas, "Monedas tras el tutorial: %d (esperadas %d)" % [_estado.monedas, esperadas])

	# 2) Líder con 2 dinos y premios de Steller.
	_estado.curar_equipo()
	var monedas_antes: int = _estado.monedas
	var super_antes: int = _estado.cantidad_objeto(Objetos.SUPERPOCION)
	var r2: int = await _jugar(_estado.crear_equipo_steller(), {"nombre_entrenador": "Steller", "modo_ia": IaRival.MODO_LIDER,
		"premios_victoria": ["Texto de victoria.", {"objeto": Objetos.SUPERPOCION}, {"monedas": 100}]}, juego_rng)
	if r2 == MotorCombate.Resultado.VICTORIA:
		comprobar(_estado.monedas == monedas_antes + 100, "Victoria contra el líder: +100 monedas (no +25)")
		comprobar(_estado.cantidad_objeto(Objetos.SUPERPOCION) == super_antes + 1, "Victoria contra el líder: +1 Superpoción")
	else:
		comprobar(r2 == MotorCombate.Resultado.DERROTA, "El combate de líder termina (%d)" % r2)
		comprobar(_estado.monedas == maxi(0, monedas_antes - Balance.MONEDAS_DERROTA), "Derrota: −%d monedas" % Balance.MONEDAS_DERROTA)

	# 3) Equipo de 3 contra 3, con pulsaciones al azar (cambios, mochila, cambio obligado…).
	_estado.curar_equipo()
	_estado.agregar_dino(&"mozza")
	_estado.agregar_dino(&"trice")
	var rivales: Array[DinoInstancia] = [_estado.crear_dino(&"mamuthus"), _estado.crear_dino(&"carnivex"), _estado.crear_dino(&"ictiorey")]
	var r3: int = await _jugar(rivales, {"modo_ia": IaRival.MODO_LIDER, "nombre_entrenador": "Rival"}, juego_rng)
	comprobar(r3 in [MotorCombate.Resultado.VICTORIA, MotorCombate.Resultado.DERROTA], "El 3 contra 3 termina (%d)" % r3)
	comprobar(_estado.cantidad_objeto(Objetos.POCION) <= 5, "Las pociones usadas se descuentan de la mochila")
	print("Resultados al azar: tutorial=%s, líder=%s, 3 contra 3=%s; monedas=%d; pociones=%d" % [
		MotorCombate.Resultado.keys()[r1], MotorCombate.Resultado.keys()[r2], MotorCombate.Resultado.keys()[r3],
		_estado.monedas, _estado.cantidad_objeto(Objetos.POCION)])

	await _prueba_cambio_por_teclado(juego_rng)
	await _prueba_cambio_obligado(juego_rng)
	await _prueba_entrenador_habla(juego_rng)
	Engine.time_scale = 1.0
	_estado.ruta_guardado = _estado.RUTA_GUARDADO_POR_DEFECTO


# ------------------------------------------------------------------ con teclas concretas

## DINOS → CAMBIAR, aviso al elegir al que lucha y MOCHILA sobre un dino del banco.
func _prueba_cambio_por_teclado(juego_rng: RandomNumberGenerator) -> void:
	var t_rey: DinoInstancia = _estado.crear_dino(&"t_rey")
	var mozza: DinoInstancia = _estado.crear_dino(&"mozza")
	_estado.equipo = [t_rey, mozza] as Array[DinoInstancia]
	_estado.agregar_objeto(Objetos.POCION, 1)
	var rival: DinoInstancia = _dino_con(&"mamuthus", [_mov_preciso(&"embestida")], 10)
	_abrir([rival], {"modo_ia": IaRival.MODO_LIDER}, juego_rng)
	comprobar(_pantalla.menu_acciones.get("_opciones") == PackedStringArray(["LUCHAR", "DINOS", "MOCHILA"]),
		"Las acciones son LUCHAR, DINOS y MOCHILA (sin HUIR)")
	comprobar(_pantalla.puntos_jugador.estados() == ([true, true] as Array[bool]) and _pantalla.puntos_rival.estados() == ([true] as Array[bool]),
		"Puntos del equipo: 2 del jugador y 1 del rival")
	await _hasta(func() -> bool: return _pantalla.menu_acciones.activo)

	# DINOS → MOZZA → CAMBIAR.
	await _tocar(&"mover_derecha")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo() != null and _equipo().lista.activo)
	comprobar(_equipo() != null and _equipo().dinos.size() == 2 and _equipo().indice_activo == 0, "DINOS abre la pantalla del equipo con el que lucha marcado")
	await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo().submenu != null and _equipo().submenu.activo)
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _pantalla.caja_texto._etiqueta.text.begins_with("¡Adelante"))
	comprobar(_pantalla.nombre_jugador.text == "MOZZA" and _pantalla.ps_jugador.text == "%d/%d" % [mozza.ps_max(), mozza.ps_max()],
		"Con \"¡Adelante!\" se ve el dino con los PS que tenía al salir (%s)" % _pantalla.ps_jugador.text)
	await _hasta(func() -> bool: return _pantalla.menu_acciones.activo)
	comprobar(mozza.ps_actual < mozza.ps_max(), "El rival golpea al dino que acaba de entrar")
	comprobar(_pantalla.motor.jugador.dino == mozza and _pantalla.nombre_jugador.text == "MOZZA", "CAMBIAR envía al dino elegido")
	comprobar(_pantalla.motor.turno == 1, "Cambiar de dino gasta el turno")

	# Elegir al que ya lucha: aviso y no se gasta el turno.
	await _tocar(&"mover_derecha")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo() != null and _equipo().lista.activo)
	if _equipo().lista.indice != 1:
		await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo().submenu != null and _equipo().submenu.activo)
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo().esperando_aviso())
	comprobar(_equipo().esperando_aviso(), "Elegir al que ya lucha muestra un aviso")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo().lista.activo)
	await _tocar(&"cancelar")
	await _hasta(func() -> bool: return _pantalla.menu_acciones.activo)
	comprobar(_pantalla.motor.turno == 1 and _pantalla.motor.jugador.dino == mozza, "Cancelar la pantalla del equipo no gasta el turno")

	# MOCHILA → Poción → T-REY (en el banco).
	t_rey.ps_actual = t_rey.ps_max() - 25
	var pociones: int = _estado.cantidad_objeto(Objetos.POCION)
	if _pantalla.menu_acciones.indice != 2:
		await _tocar(&"mover_izquierda")
		await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _pantalla.menu_mochila.activo)
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo() != null and _equipo().lista.activo)
	if _equipo().lista.indice != 0:
		await _tocar(&"mover_arriba")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _pantalla.menu_acciones.activo)
	comprobar(t_rey.ps_actual == t_rey.ps_max() - 5, "La poción cura 20 PS al dino del banco (%d/%d)" % [t_rey.ps_actual, t_rey.ps_max()])
	comprobar(_estado.cantidad_objeto(Objetos.POCION) == pociones - 1, "La poción se descuenta de la mochila")
	comprobar(_pantalla.motor.jugador.dino == mozza and _pantalla.motor.turno == 2, "Usar un objeto gasta el turno y no cambia de dino")
	await _cerrar()


## Si cae el dino y quedan otros, la pantalla del equipo se abre y no se puede cancelar.
func _prueba_cambio_obligado(juego_rng: RandomNumberGenerator) -> void:
	var trice: DinoInstancia = _estado.crear_dino(&"trice")
	var mozza: DinoInstancia = _estado.crear_dino(&"mozza")
	trice.ps_actual = 1
	_estado.equipo = [trice, mozza] as Array[DinoInstancia]
	var rival: DinoInstancia = _dino_con(&"t_rey", [_mov_preciso(&"explosion_de_almas")], 99, 900)
	_abrir([rival], {"modo_ia": IaRival.MODO_LIDER}, juego_rng)
	await _hasta(func() -> bool: return _pantalla.menu_acciones.activo)
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _pantalla.menu_movimientos.activo)
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo() != null and _equipo().lista.activo)
	comprobar(trice.esta_debilitado() and _equipo() != null and not _equipo().lista.permite_cancelar, "Cambio obligado: se abre el equipo sin poder cancelar")
	comprobar(_pantalla.puntos_jugador.estados() == ([false, true] as Array[bool]), "Los puntos muestran al dino debilitado")
	await _tocar(&"cancelar")
	await _cuadros(4)
	comprobar(_equipo() != null and _equipo().lista.activo, "`cancelar` no cierra el cambio obligado")
	# Elegir al debilitado: aviso.
	if _equipo().lista.indice != 0:
		await _tocar(&"mover_arriba")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo().submenu != null and _equipo().submenu.activo)
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo().esperando_aviso())
	comprobar(_equipo().esperando_aviso(), "Un dino debilitado no puede entrar")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo().lista.activo)
	await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo().submenu != null and _equipo().submenu.activo)
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _pantalla.menu_acciones.activo or _resultado[0] >= 0)
	comprobar(_pantalla.motor.jugador.dino == mozza, "Entra el dino elegido en el cambio obligado")
	comprobar(_pantalla.motor.turno == 1, "El cambio obligado no gasta turno")
	await _cerrar()


## El entrenador aparece con su retrato y habla antes de su segundo dino.
func _prueba_entrenador_habla(juego_rng: RandomNumberGenerator) -> void:
	var fuerte: DinoInstancia = _dino_con(&"t_rey", [_mov_preciso(&"explosion_de_almas")], 99, 900)
	_estado.equipo = [fuerte] as Array[DinoInstancia]
	var rivales: Array[DinoInstancia] = [_dino_con(&"trice", ["meneo"], 10), _dino_con(&"parasiphon", ["meneo"], 10)]
	var textura: Texture2D = load("res://assets/sprites/personajes/retratos/steller.png")
	_abrir(rivales, {"modo_ia": IaRival.MODO_LIDER, "nombre_entrenador": "Steller", "retrato_entrenador": textura,
		"textos_entre_dinos": {1: ["Texto entre dinos."]}, "premios_victoria": ["Texto final."]}, juego_rng)
	var vio_entre: bool = false
	var vio_final: bool = false
	for i: int in MAX_CUADROS_ESPERA:
		if _resultado[0] >= 0:
			break
		var texto: String = _pantalla.caja_texto._etiqueta.text
		var con_retrato: bool = _pantalla.retrato.visible and _pantalla.retrato.texture == textura
		vio_entre = vio_entre or (con_retrato and texto == "Texto entre dinos.")
		vio_final = vio_final or (con_retrato and texto == "Texto final.")
		if _pantalla.caja_texto.esperando or _pantalla.menu_acciones.activo or _pantalla.menu_movimientos.activo:
			await _tocar(&"aceptar")
		else:
			await process_frame
	comprobar(vio_entre, "El entrenador aparece con su retrato y habla entre dinos")
	comprobar(vio_final, "El entrenador vencido aparece con su retrato al final")
	comprobar(_resultado[0] == MotorCombate.Resultado.VICTORIA, "El combate termina en victoria")
	await _cerrar()


# ------------------------------------------------------------------ utilidades

func _equipo() -> Node:
	return _pantalla.pantalla_equipo


## Dino con otros movimientos (copia de la especie) y su Velocidad / AtqE.
func _dino_con(id: StringName, movs: Array, vel: int, atqe: int = 50) -> DinoInstancia:
	var especie: DinoEspecie = _catalogo.obtener_especie(id).duplicate()
	var lista: Array[Movimiento] = []
	for m: Variant in movs:
		lista.append(m if m is Movimiento else _catalogo.obtener_movimiento(StringName(m)))
	especie.movimientos = lista
	var stats: Dictionary[String, int] = {"ps": 60, "atq": 50, "def": 50, "atqe": atqe, "defe": 50, "vel": vel}
	return DinoInstancia.crear(especie, stats)


func _mov_preciso(id: StringName) -> Movimiento:
	var mov: Movimiento = _catalogo.obtener_movimiento(id).duplicate()
	mov.precision = 100
	mov.pa_max = 50
	return mov


func _abrir(rivales: Array, opciones: Dictionary, juego_rng: RandomNumberGenerator) -> void:
	_pantalla = (load(ESCENA_COMBATE) as PackedScene).instantiate()
	root.add_child(_pantalla)
	_resultado = [-1]
	_pantalla.combate_finalizado.connect(func(r: int) -> void: _resultado[0] = r)
	var lista: Array[DinoInstancia] = []
	lista.assign(rivales)
	opciones["criticos"] = false
	_pantalla.combatir(_estado.equipo, lista, opciones, juego_rng)


## Avanza los textos con `aceptar` hasta que se cumple la condición.
func _hasta(condicion: Callable) -> void:
	for i: int in MAX_CUADROS_ESPERA:
		if condicion.call():
			await _cuadros(2)
			return
		if _pantalla.caja_texto.esperando:
			await _tocar(&"aceptar")
		else:
			await process_frame
	comprobar(false, "Se cumplió la condición esperada antes del límite")


## Termina el combate abierto pulsando `aceptar` (LUCHAR, primer movimiento) y lo cierra.
func _cerrar() -> void:
	# Para no depender de los PA del primer movimiento: el rival queda a un golpe.
	for dino: DinoInstancia in _pantalla.motor.dinos_rivales:
		dino.ps_actual = mini(dino.ps_actual, 1)
	for i: int in MAX_CUADROS_ESPERA:
		if _resultado[0] >= 0:
			break
		var equipo: Node = _equipo()
		if equipo != null and equipo.lista.activo and equipo.dinos[equipo.lista.indice].esta_debilitado():
			await _tocar(&"mover_abajo")
		elif _pantalla.menu_acciones.activo and _pantalla.menu_acciones.indice != 0:
			await _tocar(&"mover_arriba" if _pantalla.menu_acciones.indice >= 2 else &"mover_izquierda")
		elif _pantalla.menu_mochila.activo:
			await _tocar(&"cancelar")
		elif _pantalla.caja_texto.esperando or _pantalla.menu_acciones.activo or _pantalla.menu_movimientos.activo \
				or (equipo != null and (equipo.lista.activo or (equipo.submenu != null and equipo.submenu.activo) or equipo.esperando_aviso())):
			await _tocar(&"aceptar")
		else:
			await process_frame
	var equipo_final: Node = _equipo()
	comprobar(_resultado[0] >= 0, "El combate terminó antes del límite (estado %s, texto '%s', acciones %s, movs %s, equipo %s)" % [
		_pantalla.motor.estado, _pantalla.caja_texto._etiqueta.text, _pantalla.menu_acciones.activo,
		_pantalla.menu_movimientos.activo, "-" if equipo_final == null else "lista %s aviso %s" % [equipo_final.lista.activo, equipo_final.esperando_aviso()]])
	_pantalla.queue_free()
	await process_frame


func _cuadros(n: int) -> void:
	for i: int in n:
		await process_frame


func _tocar(accion: StringName) -> void:
	_enviar(accion, true)
	await process_frame
	await process_frame
	_enviar(accion, false)
	await process_frame
	await process_frame


# ------------------------------------------------------------------ al azar

func _jugar(rivales: Array[DinoInstancia], opciones: Dictionary, juego_rng: RandomNumberGenerator) -> int:
	# Sin tipo PantallaCombate: así su script se compila al cargar la escena, con los autoloads ya registrados.
	var pantalla: Node = (load(ESCENA_COMBATE) as PackedScene).instantiate()
	root.add_child(pantalla)
	var resultado: Array[int] = [-1]
	pantalla.combate_finalizado.connect(func(r: int) -> void: resultado[0] = r)
	pantalla.combatir(_estado.equipo, rivales, opciones, juego_rng)
	var tiempo: float = 0.0
	var accion: StringName = &""
	var cuadros: int = 0
	while resultado[0] < 0 and tiempo < MAX_SEGUNDOS:
		await process_frame
		cuadros += 1
		if OS.has_environment("DEPURAR_PRUEBA") and cuadros % 3000 == 0:
			var m: Variant = pantalla.get("motor")
			print("  [depuración] cuadro %d, t=%.1f s, turno %s, estado %s, texto '%s'" % [cuadros, tiempo,
				m.turno if m else "-", m.estado if m else "-", pantalla.get_node("CajaTexto")._etiqueta.text.replace("\n", " ")])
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
