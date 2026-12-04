extends PruebaBase
## Hito 10: título → cinemática → elegir personaje y nombre → Nivel 0, con teclas simuladas.

const TITULO: String = "res://scenes/ui/titulo.tscn"
const INTRO: String = "res://scenes/cinematicas/intro.tscn"
const ELEGIR: String = "res://scenes/ui/elegir_personaje.tscn"
const NIVEL_0: String = "res://scenes/niveles/nivel_0_prado.tscn"
const MAX_CUADROS: int = 6000

var _estado: Node
var _transicion: Node


func ejecutar() -> void:
	_estado = autoload("EstadoJuego")
	_transicion = autoload("Transicion")
	_estado.reiniciar()
	_estado.ruta_guardado = "user://prueba_inicio.json"
	comprobar(ProjectSettings.get_setting("application/run/main_scene") == TITULO, "El juego empieza en la pantalla de título")

	# Título → Nueva partida → cinemática completa, pasando las 6 escenas con `aceptar`.
	await _abrir(TITULO)
	await _hasta(func() -> bool: return current_scene.get("_menu").activo)
	await _tocar(&"aceptar")
	await _en_escena(INTRO)
	comprobar(not _estado.partida_iniciada, "La partida no empieza hasta elegir personaje")
	for i: int in 6:
		await _hasta(func() -> bool: return current_scene.indice == i and current_scene.get("_cortina").modulate.a <= 0.0)
		comprobar(current_scene.indice == i, "Se ve la escena %d de la cinemática" % (i + 1))
		comprobar(current_scene.get("_escena").capas[1].get_child_count() > 0, "La escena %d tiene dinos o gente en movimiento" % (i + 1))
		await _tocar(&"aceptar")   # completa el subtítulo
		await _cuadros(3)
		comprobar(current_scene.get("_texto").visible_ratio >= 1.0, "`aceptar` completa el subtítulo %d" % (i + 1))
		await _cuadros(2)
		await _tocar(&"aceptar")   # siguiente
	await _en_escena(ELEGIR)

	# Cancelar vuelve al título; la cinemática se salta con `menu` y manteniendo `aceptar`.
	await _hasta(func() -> bool: return current_scene.menu.activo)
	await _tocar(&"cancelar")
	await _en_escena(TITULO)
	await _hasta(func() -> bool: return current_scene.get("_menu").activo)
	await _tocar(&"aceptar")
	await _en_escena(INTRO)
	await _tocar(&"menu")
	await _en_escena(ELEGIR)
	comprobar(true, "`menu` salta la cinemática")
	await _hasta(func() -> bool: return current_scene.menu.activo)
	await _tocar(&"cancelar")
	await _en_escena(TITULO)
	await _hasta(func() -> bool: return current_scene.get("_menu").activo)
	await _tocar(&"aceptar")
	await _en_escena(INTRO)
	_enviar(&"aceptar", true)
	await _en_escena(ELEGIR)
	_enviar(&"aceptar", false)
	comprobar(true, "Mantener `aceptar` salta la cinemática")

	# Mujer, con nombre escrito en el teclado.
	await _hasta(func() -> bool: return current_scene.menu.activo)
	await _cuadros(3)
	await _tocar(&"mover_derecha")
	await _tocar(&"aceptar")
	var teclado: Node = current_scene.teclado
	await _hasta(func() -> bool: return teclado.visible)
	await _cuadros(2)
	comprobar(teclado.nombre == "Ara", "La Mujer trae el nombre por defecto Ara")
	for i: int in 3:
		await _tocar(&"cancelar")
	comprobar(teclado.nombre.is_empty(), "`cancelar` borra las letras")
	await _tocar(&"aceptar")
	comprobar(teclado.visible, "LISTO no acepta un nombre vacío")
	await _tocar(&"cancelar")
	await _hasta(func() -> bool: return current_scene.menu.activo)
	comprobar(not teclado.visible, "Con el nombre vacío, `cancelar` vuelve a elegir personaje")
	await _cuadros(3)
	await _tocar(&"aceptar")
	await _hasta(func() -> bool: return teclado.visible)
	await _cuadros(2)
	for i: int in 3:
		await _tocar(&"cancelar")
	teclado.fila = 1
	teclado.columna = 5
	await _tocar(&"aceptar")   # Ñ
	await _tocar(&"mover_arriba")
	await _tocar(&"mover_izquierda")
	await _tocar(&"aceptar")   # E
	comprobar(teclado.nombre == "Ñe", "Se escribe con mayúscula inicial ('%s')" % teclado.nombre)
	for i: int in 9:
		if teclado.fila < 3:
			await _tocar(&"aceptar")
	comprobar(teclado.nombre == "Ñeeeeeee" and teclado.fila == 3, "Máximo 8 letras, y el cursor salta a LISTO")
	await _tocar(&"aceptar")
	await _en_escena(NIVEL_0)
	comprobar(_estado.personaje == _estado.PERSONAJE_MUJER and _estado.nombre_jugador == "Ñeeeeeee", "El Nivel 0 empieza con la Mujer y su nombre")
	comprobar(_estado.partida_iniciada and _estado.equipo.is_empty(), "La partida es nueva")
	current_scene.queue_free()
	_estado.ruta_guardado = _estado.RUTA_GUARDADO_POR_DEFECTO
	await _cuadros(2)


func _abrir(ruta: String) -> void:
	change_scene_to_file(ruta)
	await _en_escena(ruta)


func _en_escena(ruta: String) -> void:
	await _hasta(func() -> bool: return current_scene != null and current_scene.scene_file_path == ruta and not _transicion.ocupada)
	comprobar(current_scene != null and current_scene.scene_file_path == ruta, "Se llega a %s" % ruta.get_file())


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
	await _cuadros(2)
	_enviar(accion, false)
	await _cuadros(2)


func _enviar(accion: StringName, pulsada: bool) -> void:
	var evento: InputEventAction = InputEventAction.new()
	evento.action = accion
	evento.pressed = pulsada
	Input.parse_input_event(evento)
