extends PruebaBase
## Hito 3: guardar, "cerrar" (una instancia nueva y vacía de EstadoJuego) y cargar
## mantiene monedas, mochila, stats, equipo, equipo de Steller, banderas y posición.

const RUTA_PRUEBA: String = "user://prueba_save.json"
const SCRIPT_ESTADO: String = "res://scripts/autoload/estado_juego.gd"


func ejecutar() -> void:
	var estado: Node = autoload("EstadoJuego")
	var catalogo: Node = autoload("Catalogo")
	if not comprobar(estado != null, "El autoload EstadoJuego no está cargado"):
		return
	estado.ruta_guardado = RUTA_PRUEBA
	_borrar_archivo()

	# --- Partida nueva ---
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	estado.nueva_partida(estado.PERSONAJE_MUJER, "  Nombrelargo  ", rng)
	comprobar(estado.nombre_jugador == "Nombrela", "El nombre se recorta a 8 caracteres: '%s'" % estado.nombre_jugador)
	comprobar(estado.monedas == 150, "Monedas iniciales = 150")
	comprobar(estado.cantidad_objeto(Objetos.POCION) == 5, "5 pociones iniciales")
	comprobar(estado.cantidad_objeto(Objetos.SUPERPOCION) == 0, "0 superpociones iniciales")
	comprobar(estado.stats_especies.size() == 15, "Stats generadas para las 15 especies")
	for id: String in estado.stats_especies:
		var stats: Dictionary[String, int] = {}
		for stat: String in DinoEspecie.STATS:
			stats[stat] = estado.stats_especies[id][stat]
		comprobar(GeneradorStats.es_valido(catalogo.obtener_especie(StringName(id)), stats), "Stats válidas para %s" % id)
	comprobar(estado.equipo_steller.size() == 1, "Steller tiene 1 dino")
	for id: StringName in estado.equipo_steller:
		comprobar(id in estado.CANDIDATOS_STELLER, "%s es un candidato de Planta" % id)
		comprobar(catalogo.obtener_especie(id).tipo == "Planta", "%s es de tipo Planta" % id)
	comprobar(estado.limpiar_nombre("   ", estado.PERSONAJE_HOMBRE) == "Kum", "Nombre por defecto si se deja vacío")

	# --- Jugar un poco ---
	estado.dar_dino_inicial(&"mozza")
	var dino: DinoInstancia = estado.dino_principal()
	comprobar(dino != null and dino.especie.id == &"mozza", "El dino inicial es Mozza")
	comprobar(dino.ps_actual == dino.ps_max() and dino.ps_max() == dino.stats["ps"] + 30, "PS máx = PS + 30")
	dino.ps_actual -= 17
	dino.pa_actuales[2] -= 3
	comprobar(estado.comprar(Objetos.POCION, Balance.PRECIO_POCION), "Se puede comprar una poción")
	comprobar(estado.monedas == 100 and estado.cantidad_objeto(Objetos.POCION) == 6, "Compra: 100 monedas y 6 pociones")
	estado.agregar_objeto(Objetos.SUPERPOCION)
	estado.poner_bandera(estado.BANDERA_BOLSA_ABIERTA)
	estado.poner_bandera(estado.BANDERA_TUTORIAL_HECHO)
	estado.escena_actual = "res://scenes/niveles/nivel_1_guanaco.tscn"
	estado.posicion_jugador = Vector2i(7, 12)
	estado.direccion_jugador = Vector2i.LEFT
	estado.ultimo_rival = "El Jefe Rosendo"
	var antes: String = JSON.stringify(estado.a_diccionario())

	comprobar(estado.guardar() == OK, "guardar() devuelve OK")
	var lista: Dictionary = estado.partida_guardada()
	comprobar(lista["nombre"] == "Nombrela" and lista["nivel"].begins_with("Nivel ") and lista["dinos"] == ["mozza"], "La lista de Continuar muestra nombre, nivel y dinos: %s" % lista)
	comprobar(estado.existe_partida(), "El archivo de guardado existe")

	# --- "Cerrar" el juego: instancia nueva y vacía que lee el archivo ---
	var nuevo: Node = (load(SCRIPT_ESTADO) as GDScript).new()
	nuevo.ruta_guardado = RUTA_PRUEBA
	comprobar(nuevo.monedas == 0 and nuevo.equipo.is_empty(), "La instancia nueva empieza vacía")
	comprobar(nuevo.cargar(), "cargar() devuelve true")
	comprobar(nuevo.ultima_visita() == "En la última visita, Nombrela derrotó al Jefe Rosendo con ayuda de su Mozza.", nuevo.ultima_visita())
	var despues: String = JSON.stringify(nuevo.a_diccionario())
	comprobar(antes == despues, "El estado cargado es idéntico al guardado")
	comprobar(nuevo.monedas == 100, "Monedas tras cargar = 100")
	comprobar(nuevo.bandera(nuevo.BANDERA_TUTORIAL_HECHO), "Bandera tutorial_hecho tras cargar")
	comprobar(not nuevo.bandera(nuevo.BANDERA_STELLER_VENCIDO), "Bandera steller_vencido sigue en false")
	comprobar(nuevo.dino_principal().ps_actual == dino.ps_actual, "PS actuales tras cargar")
	comprobar(nuevo.dino_principal().pa_actuales == dino.pa_actuales, "PA actuales tras cargar")
	comprobar(nuevo.posicion_jugador == Vector2i(7, 12), "Posición tras cargar")
	comprobar(nuevo.equipo_steller == estado.equipo_steller, "Equipo de Steller tras cargar")
	comprobar(JSON.stringify(nuevo.stats_especies) == JSON.stringify(estado.stats_especies), "Stats de especies tras cargar")
	nuevo.free()

	# --- Base de datos: cada partida tiene su id, aunque se repita el nombre ---
	var ficha: Dictionary = estado.a_ficha()
	comprobar(ficha["escenario"] == "1 Steller" and ficha["dinos"] == [3], "La ficha lleva el escenario y los dinos: %s %s" % [ficha["escenario"], ficha["dinos"]])
	comprobar(ficha["pocion"] == 6 and ficha["superpocion"] == 1 and ficha["dinero"] == 100, "La ficha lleva la mochila y el dinero")
	var tocayo: Node = (load(SCRIPT_ESTADO) as GDScript).new()
	tocayo.ruta_guardado = RUTA_PRUEBA
	tocayo.nueva_partida(estado.PERSONAJE_MUJER, estado.nombre_jugador)
	comprobar(tocayo.nombre_jugador == estado.nombre_jugador and tocayo.id_partida.length() == 32, "Otra partida con el mismo nombre")
	comprobar(tocayo.id_partida != estado.id_partida, "Dos partidas con el mismo nombre tienen id distinto")
	tocayo.free()
	for escena: String in DirAccess.get_files_at("res://scenes/niveles"):
		comprobar(escena.get_extension() != "tscn" or estado.ESCENARIOS.has(escena.get_basename()), "%s tiene nombre en la base de datos" % escena)

	# --- Equipo de hasta 5 dinos (GDD 8.5) ---
	for id: StringName in [&"trice", &"t_rey", &"veloraz"]:
		comprobar(estado.agregar_dino(id), "Se agrega %s al equipo" % id)
	comprobar(estado.agregar_dino(&"ictiorey"), "Se agrega el quinto dino")
	comprobar(estado.equipo.size() == Balance.MAX_EQUIPO and estado.equipo_lleno(), "El equipo tiene 5 dinos y está lleno")
	comprobar(not estado.agregar_dino(&"carnivex") and estado.equipo.size() == 5, "No se puede pasar de 5 dinos")
	estado.intercambiar_dinos(0, 3)
	comprobar(estado.equipo[0].especie.id == &"veloraz" and estado.equipo[3].especie.id == &"mozza", "MOVER intercambia dos dinos")
	estado.equipo[1].ps_actual = 0
	comprobar(estado.equipo_puede_luchar(), "El equipo puede luchar con un dino debilitado")
	estado.guardar()
	var otro: Node = (load(SCRIPT_ESTADO) as GDScript).new()
	otro.ruta_guardado = RUTA_PRUEBA
	comprobar(otro.cargar(), "Se carga la partida con 5 dinos")
	var orden: Array = otro.equipo.map(func(d: DinoInstancia) -> StringName: return d.especie.id)
	comprobar(orden == [&"veloraz", &"trice", &"t_rey", &"mozza", &"ictiorey"], "El orden del equipo se guarda (%s)" % [orden])
	comprobar(otro.equipo[1].ps_actual == 0, "El dino debilitado sigue debilitado tras cargar")
	otro.free()
	estado.equipo = [dino] as Array[DinoInstancia]

	# --- Una partida nueva no repite los rivales de la anterior ---
	estado.regalos_ofrecidos = {"regalo_nivel_2": ["parasiphon"]}
	for i: int in 30:
		estado.guardar()
		var previos: Dictionary = {}
		for clave: String in estado.MAX_REPETIDOS:
			previos[clave] = estado.get(clave).duplicate()
		estado.nueva_partida(estado.PERSONAJE_HOMBRE, "")
		for clave: String in previos:
			var repetidos: int = estado.get(clave).filter(func(id: StringName) -> bool: return id in previos[clave]).size()
			comprobar(repetidos <= estado.MAX_REPETIDOS[clave], "%s cambia en la partida nueva (%d repetidos)" % [clave, repetidos])
		if i == 0:
			comprobar(estado.regalos_anteriores == {"regalo_nivel_2": ["parasiphon"]}, "Se recuerdan los regalos de la partida anterior")
	estado.equipo = [dino] as Array[DinoInstancia]

	# --- Reglas de monedas ---
	estado.monedas = 5
	estado.restar_monedas(Balance.MONEDAS_DERROTA)
	comprobar(estado.monedas == 0, "Las monedas nunca bajan de 0")
	comprobar(not estado.comprar(Objetos.POCION, Balance.PRECIO_POCION), "Sin monedas no se puede comprar")

	# --- Curación del equipo ---
	estado.curar_equipo()
	comprobar(dino.ps_actual == dino.ps_max() and dino.pa_actuales[2] == dino.movimientos()[2].pa_max, "curar_equipo restaura PS y PA")

	# --- Guardado dañado: no cambia el estado ---
	var archivo: FileAccess = FileAccess.open(RUTA_PRUEBA, FileAccess.WRITE)
	archivo.store_string("{esto no es json")
	archivo.close()
	var monedas_antes: int = estado.monedas
	comprobar(not estado.cargar(), "Un guardado dañado no se carga")
	comprobar(estado.monedas == monedas_antes, "Un guardado dañado no cambia el estado")

	_borrar_archivo()
	comprobar(not estado.cargar(), "Sin archivo, cargar() devuelve false")
	estado.ruta_guardado = estado.RUTA_GUARDADO_POR_DEFECTO


func _borrar_archivo() -> void:
	if FileAccess.file_exists(RUTA_PRUEBA):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA_PRUEBA))
