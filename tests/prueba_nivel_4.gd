extends PruebaNivel
## Hito 13: el Nivel 4 (Cueva del volcán) se atraviesa con teclas simuladas, Albeiro habla y se
## aparta, la salida a la cima pregunta antes y la del sur vuelve al Nivel 3.

const ESCENA: String = "res://scenes/niveles/nivel_4_cueva.tscn"
const ESCENA_NIVEL_3: String = "res://scenes/niveles/nivel_3_ladera.tscn"
const ESCENA_NIVEL_5: String = "res://scenes/niveles/nivel_5_cima.tscn"
const RUTA_PRUEBA: String = "user://prueba_nivel_4.json"
## Recorrido desde la entrada hasta Albeiro: [dirección, casillas].
const CAMINO: Array = [
	[&"mover_arriba", 1], [&"mover_izquierda", 5], [&"mover_arriba", 2], [&"mover_derecha", 10],
	[&"mover_arriba", 2], [&"mover_izquierda", 5], [&"mover_arriba", 1],
]


func ejecutar() -> void:
	_preparar(RUTA_PRUEBA)
	rng.seed = 13
	estado.nueva_partida("hombre", "", rng)
	estado.dar_dino_inicial(&"trice")
	estado.poner_bandera(estado.BANDERA_KELVIN_VENCIDO)
	estado.punto_entrada = &"Sur"
	await _cargar_nivel(ESCENA)
	for casilla: Vector2i in [Vector2i(1, 1), Vector2i(12, 2), Vector2i(12, 8)]:
		comprobar(not jugador.casilla_libre(casilla), "la lava de %s no se pisa" % casilla)
	for tramo: Array in CAMINO:
		await _andar(tramo[0], tramo[1])
	comprobar(jugador.casilla == Vector2i(7, 2), "el camino en zigzag llega a la entrada de la cima (%s)" % jugador.casilla)
	await _esperar(func() -> bool: return dialogo.activo)
	comprobar("Bien, ya estamos" in _texto_dialogo().replace("\n", " ") and "Albeiro:" in _texto_dialogo(), "Albeiro habla al llegar frente a él")
	await _pasar(func() -> bool: return not jugador.bloqueado)
	comprobar(nivel.albeiro.casilla == Vector2i(8, 1) and jugador.casilla_libre(Vector2i(7, 1)), "Albeiro se aparta")

	await _hasta_la_salida()
	await _responder(1)
	await _esperar(func() -> bool: return not jugador.bloqueado)
	comprobar(jugador.casilla == Vector2i(7, 1) and current_scene.scene_file_path == ESCENA, "con NO, el jugador se queda en la cueva")

	estado.guardar()
	estado.reiniciar()
	comprobar(estado.cargar(), "se guarda y se carga la partida")
	await _cargar_nivel(ESCENA)
	comprobar(nivel.albeiro.casilla == Vector2i(8, 1), "al cargar, Albeiro sigue apartado")
	jugador.colocar(Vector2i(7, 8), Vector2i.DOWN)
	await _salir_hacia(&"mover_abajo")
	comprobar(current_scene.scene_file_path == ESCENA_NIVEL_3 and jugador.casilla == Vector2i(7, 1), "la salida sur vuelve al Nivel 3 (%s)" % jugador.casilla)
	await _salir_hacia(&"mover_arriba")
	comprobar(current_scene.scene_file_path == ESCENA and jugador.casilla == Vector2i(7, 8), "y se puede volver a entrar")

	jugador.colocar(Vector2i(7, 1), Vector2i.UP)
	await _fisica(2)
	await _hasta_la_salida()
	await _responder(0)
	await _esperar(func() -> bool: return not transicion.ocupada and current_scene != null and current_scene.scene_file_path == ESCENA_NIVEL_5)
	comprobar(current_scene.scene_file_path == ESCENA_NIVEL_5, "con SÍ, se llega a la cima")
	_limpiar(RUTA_PRUEBA)


func _hasta_la_salida() -> void:
	_tecla(&"mover_arriba", true)
	await _esperar(func() -> bool: return dialogo.activo)
	_tecla(&"mover_arriba", false)
	await _hasta_pregunta()
	comprobar("vuelta atrás" in _texto_dialogo().replace("\n", " "), "la salida avisa de que no hay vuelta atrás")


## Mantiene la tecla hasta avanzar esas casillas.
func _andar(accion: StringName, casillas: int) -> void:
	var inicio: Vector2i = jugador.casilla
	_tecla(accion, true)
	for i: int in 900:
		await physics_frame
		if absi(jugador.casilla.x - inicio.x) + absi(jugador.casilla.y - inicio.y) >= casillas:
			break
	_tecla(accion, false)
	await _esperar(func() -> bool: return not jugador.moviendo)


func _pasar(condicion: Callable) -> void:
	for i: int in 3000:
		if condicion.call():
			break
		if dialogo.activo:
			await _tocar(&"aceptar")
		await process_frame
