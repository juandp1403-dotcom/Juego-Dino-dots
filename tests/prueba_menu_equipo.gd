extends PruebaBase
## Hito 9: el equipo en el menú de pausa (GDD 6.2 y 12.7), con teclas simuladas.
## DINOS: lista del equipo, DATOS (hoja del dino) y MOVER (cambia el orden).
## MOCHILA: la poción se usa en el dino elegido; sin efecto con los PS llenos.

const ESCENA_MENU: String = "res://scenes/ui/menu_pausa.tscn"
const MAX_CUADROS: int = 600

var _estado: Node
var _menu: Node
var _terminado: Array[bool] = [false]


func ejecutar() -> void:
	_estado = autoload("EstadoJuego")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 8
	_estado.nueva_partida(_estado.PERSONAJE_HOMBRE, "Prueba", rng)
	_estado.dar_dino_inicial(&"t_rey")
	_estado.agregar_dino(&"mozza")
	_estado.agregar_dino(&"trice")
	var t_rey: DinoInstancia = _estado.equipo[0]
	var mozza: DinoInstancia = _estado.equipo[1]
	var trice: DinoInstancia = _estado.equipo[2]
	mozza.ps_actual -= 30

	_menu = (load(ESCENA_MENU) as PackedScene).instantiate()
	root.add_child(_menu)
	_abrir_menu()
	await _cuadros(4)

	# DINOS → lista con los 3.
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo() != null and _equipo().lista.activo)
	comprobar(_equipo() != null and _equipo().dinos.size() == 3, "DINOS muestra a los 3 dinos del equipo")

	# DATOS del primero.
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo().submenu != null and _equipo().submenu.activo)
	comprobar(_equipo().submenu.get("_opciones") == PackedStringArray(["DATOS", "MOVER", "VOLVER"]), "Submenú DATOS / MOVER / VOLVER")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _hoja() != null)
	comprobar(_hoja() != null and _hoja().esta_abierta(), "DATOS abre la hoja del dino")
	await _hasta(func() -> bool: return _hoja().lista.activo)
	await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _hoja().detalle != null)
	comprobar(_hoja().detalle != null, "`aceptar` en un ataque muestra lo que hace")
	await _tocar(&"cancelar")
	await _hasta(func() -> bool: return _hoja().lista.activo)
	comprobar(_hoja().detalle == null and _hoja().lista.indice == 1, "Al cerrar el detalle se vuelve a la lista de ataques")
	await _tocar(&"cancelar")
	await _hasta(func() -> bool: return _equipo().lista.activo)
	comprobar(_hoja() == null or not _hoja().esta_abierta(), "La hoja se cierra con `cancelar`")

	# MOVER: el primero (T-Rey) cambia de lugar con el tercero (Trice).
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo().submenu != null and _equipo().submenu.activo)
	await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo().lista.activo)
	await _tocar(&"mover_abajo")
	await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo().lista.activo)
	comprobar(_estado.equipo[0] == trice and _estado.equipo[2] == t_rey, "MOVER cambia el orden del equipo")
	comprobar(_equipo().dinos[0] == trice, "La lista se actualiza tras MOVER")
	await _tocar(&"cancelar")
	await _hasta(func() -> bool: return _equipo() == null)
	comprobar(not _terminado[0], "Al salir de DINOS se vuelve al menú de pausa")

	# MOCHILA → Poción → TRICE (PS llenos): sin efecto.
	var pociones: int = _estado.cantidad_objeto(Objetos.POCION)
	await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _cuadros(6)
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo() != null and _equipo().lista.activo)
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo().esperando_aviso())
	comprobar(_equipo().esperando_aviso() and _estado.cantidad_objeto(Objetos.POCION) == pociones, "Con los PS llenos la poción no se gasta")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo().lista.activo)
	# → MOZZA (le faltan 30 PS): cura 20.
	await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo().esperando_aviso())
	comprobar(mozza.ps_actual == mozza.ps_max() - 10, "La poción cura 20 PS al dino elegido (%d/%d)" % [mozza.ps_actual, mozza.ps_max()])
	comprobar(_estado.cantidad_objeto(Objetos.POCION) == pociones - 1, "La poción se descuenta")
	comprobar(t_rey.ps_actual == t_rey.ps_max() and trice.ps_actual == trice.ps_max(), "Los demás dinos no cambian")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo() == null)
	await _tocar(&"cancelar")
	await _cuadros(6)

	# Hierba Med.: recupera los PA de un solo ataque.
	_estado.agregar_objeto(Objetos.HIERBA)
	trice.pa_actuales[0] = 0
	trice.pa_actuales[1] = 1
	await _tocar(&"aceptar")
	await _cuadros(6)
	await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo() != null and _equipo().lista.activo)
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo().submenu != null and _equipo().submenu.activo)
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo().esperando_aviso())
	comprobar(trice.pa_actuales[0] == trice.movimientos()[0].pa_max and trice.pa_actuales[1] == 1, "La Hierba Med. recupera los PA de un ataque")
	comprobar(_estado.cantidad_objeto(Objetos.HIERBA) == 0, "La Hierba Med. se gasta")
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return _equipo() == null)
	await _tocar(&"cancelar")
	await _cuadros(6)

	# TIPOS: la tabla de quién vence a quién.
	await _tocar(&"mover_abajo")
	await _tocar(&"aceptar")
	await _cuadros(6)
	comprobar(_menu.get_children().any(func(n: Node) -> bool: return n.has_method("resaltar")), "TIPOS muestra la tabla")
	await _hasta(func() -> bool: return _toca_hasta_cerrar())
	await _cuadros(4)
	await _tocar(&"cancelar")
	await _hasta(func() -> bool: return _terminado[0])
	comprobar(_terminado[0], "El menú de pausa se cierra")
	_menu.queue_free()
	await process_frame


func _abrir_menu() -> void:
	await _menu.abrir()
	_terminado[0] = true


func _equipo() -> Node:
	return _menu.pantalla_equipo


func _toca_hasta_cerrar() -> bool:
	var dialogo: Node = autoload("Dialogo")
	if dialogo.activo:
		_enviar(&"aceptar", Engine.get_process_frames() % 4 < 2)
		return false
	_enviar(&"aceptar", false)
	return true


func _hoja() -> Node:
	if _equipo() == null:
		return null
	for hijo: Node in _equipo().get_children():
		if hijo.has_method("esta_abierta") and not hijo.is_queued_for_deletion():
			return hijo
	return null


func _hasta(condicion: Callable) -> void:
	for i: int in MAX_CUADROS:
		if condicion.call():
			await _cuadros(2)
			return
		await process_frame
	comprobar(false, "Se cumplió la condición esperada antes del límite")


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


func _enviar(accion: StringName, pulsada: bool) -> void:
	var evento: InputEventAction = InputEventAction.new()
	evento.action = accion
	evento.pressed = pulsada
	Input.parse_input_event(evento)
