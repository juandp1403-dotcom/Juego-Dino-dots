extends PruebaBase
## Hito 4: reglas del motor de combate (GDD 10) y 100 combates simulados.
## Criterio: los 100 combates terminan sin errores y ningún dino con PS completos cae de un golpe.
## Las pruebas de reglas apagan los críticos (daño exacto); los combates simulados los usan.

const COMBATES_SIMULADOS: int = 100
const MAX_TURNOS: int = 300

var catalogo: Node
var rng: RandomNumberGenerator
var mensajes: PackedStringArray = []
var golpes: Array = []          # [lado, dano, ps_antes, ps_despues]
var usados: Array = []          # [lado, id_movimiento]
var objetos_usados: Array[StringName] = []


func ejecutar() -> void:
	catalogo = autoload("Catalogo")
	rng = RandomNumberGenerator.new()
	rng.seed = 777
	_prueba_formula()
	_prueba_golpe_unico()
	_prueba_quemadura()
	_prueba_retroceso()
	_prueba_recarga()
	_prueba_no_consecutivo()
	_prueba_robo_vida()
	_prueba_multigolpe()
	_prueba_forcejeo()
	_prueba_retroceso_al_fallar()
	_prueba_arctodus()
	_prueba_objetos()
	_prueba_equipo()
	_prueba_textos_entre_dinos()
	_prueba_etapas()
	_prueba_precision()
	_prueba_embestida()
	_prueba_tope_normal()
	_prueba_cambio_de_rival()
	_prueba_curacion()
	_prueba_criticos()
	_simular_combates()


# --- Utilidades ---

func _stats(ps: int, atq: int, def: int, atqe: int, defe: int, vel: int) -> Dictionary[String, int]:
	return {"ps": ps, "atq": atq, "def": def, "atqe": atqe, "defe": defe, "vel": vel}


## Especie copiada con otros movimientos (para probar un efecto concreto).
func _especie(id: StringName, ids_movs: Array = []) -> DinoEspecie:
	var base: DinoEspecie = catalogo.obtener_especie(id)
	if ids_movs.is_empty():
		return base
	var copia: DinoEspecie = base.duplicate()
	var movs: Array[Movimiento] = []
	for m: Variant in ids_movs:
		movs.append(m if m is Movimiento else catalogo.obtener_movimiento(StringName(m)))
	copia.movimientos = movs
	return copia


func _mov(id: StringName, cambios: Dictionary = {}) -> Movimiento:
	var copia: Movimiento = catalogo.obtener_movimiento(id).duplicate(true)
	for clave: String in cambios:
		copia.set(clave, cambios[clave])
	return copia


func _dino(especie: DinoEspecie, stats: Dictionary[String, int]) -> DinoInstancia:
	return DinoInstancia.crear(especie, stats)


func _motor(jugador: DinoInstancia, rivales: Array[DinoInstancia], opciones: Dictionary = {}) -> MotorCombate:
	mensajes.clear()
	golpes.clear()
	usados.clear()
	objetos_usados.clear()
	var opciones_motor: Dictionary = {"criticos": false}
	opciones_motor.merge(opciones, true)
	return _crear_motor([jugador] as Array[DinoInstancia], rivales, opciones_motor)


func _motor_equipo(equipo: Array, rivales: Array, opciones: Dictionary = {}) -> MotorCombate:
	var opciones_motor: Dictionary = {"criticos": false}
	opciones_motor.merge(opciones, true)
	var lista_j: Array[DinoInstancia] = []
	lista_j.assign(equipo)
	var lista_r: Array[DinoInstancia] = []
	lista_r.assign(rivales)
	return _crear_motor(lista_j, lista_r, opciones_motor)


func _crear_motor(equipo: Array[DinoInstancia], rivales: Array[DinoInstancia], opciones: Dictionary) -> MotorCombate:
	mensajes.clear()
	golpes.clear()
	usados.clear()
	objetos_usados.clear()
	var motor: MotorCombate = MotorCombate.new(equipo, rivales, opciones, rng)
	motor.mensaje.connect(func(t: String) -> void: mensajes.append(t))
	motor.golpe_recibido.connect(func(l: int, d: int, a: int, b: int, _m: int) -> void: golpes.append([l, d, a, b]))
	motor.movimiento_usado.connect(func(l: int, m: Movimiento) -> void: usados.append([l, m.id]))
	motor.objeto_usado.connect(func(id: StringName) -> void: objetos_usados.append(id))
	motor.iniciar()
	return motor


func _hay_mensaje(fragmento: String) -> bool:
	for m: String in mensajes:
		if fragmento in m:
			return true
	return false


func _usos(lado: int) -> int:
	return usados.filter(func(u: Array) -> bool: return u[0] == lado).size()


# --- Pruebas de reglas ---

func _prueba_formula() -> void:
	var a: Luchador = Luchador.new(_dino(_especie(&"t_rey"), _stats(60, 50, 40, 70, 30, 80)), 0, "A")
	var d: Luchador = Luchador.new(_dino(_especie(&"trice"), _stats(60, 50, 40, 70, 30, 80)), 1, "D")
	var motor: MotorCombate = MotorCombate.new([a.dino] as Array[DinoInstancia], [d.dino] as Array[DinoInstancia], {}, rng)
	var mov_normal: Movimiento = _mov(&"hojas_vibrantes", {"tipo": "Normal"})  # potencia 40
	# Ataque: (50 + 80) / 4 × 0.02 × 90 = 58.5. Daño: 40 × (58.5/40) × 0.4 = 23
	comprobar(motor.calcular_dano(a, d, mov_normal, 1.0) == 23, "Fórmula: 40 × 58.5/40 × 0.4 = 23")
	comprobar(motor.calcular_dano(a, d, mov_normal, 0.85) == 20, "Fórmula con azar 0.85 = 20")
	# Fuego (40) contra Planta: 40 × 70/30 × 0.4 × 1.5 = 56
	var mov_fuego: Movimiento = _mov(&"lanzallamas")
	comprobar(motor.calcular_dano(a, d, mov_fuego, 1.0) == 56, "Fuego vs Planta ×1.5 = 56 (obtenido %d)" % motor.calcular_dano(a, d, mov_fuego, 1.0))
	for i: int in 200:
		var dano: int = motor.calcular_dano(a, d, mov_normal)
		if not comprobar(dano >= 20 and dano <= 23, "El azar queda entre 0.85 y 1.00 (%d)" % dano):
			break
	var debil: Luchador = Luchador.new(_dino(_especie(&"trice"), _stats(60, 20, 300, 20, 300, 20)), 0, "DEBIL")
	comprobar(motor.calcular_dano(debil, d, _mov(&"coletazo", {"potencia": 1}), 0.85) == 1, "Daño mínimo = 1")


func _prueba_golpe_unico() -> void:
	var fuerte: DinoInstancia = _dino(_especie(&"mamuthus", ["carga_pesada"]), _stats(60, 400, 50, 50, 50, 99))
	var fragil: DinoInstancia = _dino(_especie(&"trice", ["meneo"]), _stats(20, 20, 20, 20, 20, 10))
	var motor: MotorCombate = _motor(fuerte, [fragil] as Array[DinoInstancia])
	motor.rng = _rng_fijo(5)
	var carga: Movimiento = _mov(&"carga_pesada", {"precision": 100})
	fuerte.especie.movimientos = [carga] as Array[Movimiento]
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(fragil.ps_actual == 1, "Con PS completos, un golpe letal deja 1 PS (quedan %d)" % fragil.ps_actual)
	comprobar(_hay_mensaje("aguantó el golpe"), "Mensaje de 'aguantó el golpe'")
	comprobar(not motor.ha_terminado(), "El combate sigue tras aguantar")
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(fragil.ps_actual == 0, "Sin PS completos, el segundo golpe sí lo debilita")
	comprobar(motor.estado == MotorCombate.Estado.VICTORIA, "Victoria al debilitar al último rival")
	comprobar(_hay_mensaje("¡Ganaste!"), "Mensaje '¡Ganaste!'")


func _prueba_quemadura() -> void:
	var j: DinoInstancia = _dino(_especie(&"t_rey", ["meneo"]), _stats(60, 50, 50, 50, 50, 50))
	var r: DinoInstancia = _dino(_especie(&"trice", ["meneo"]), _stats(60, 50, 50, 50, 50, 50))
	var motor: MotorCombate = _motor(j, [r] as Array[DinoInstancia])
	motor._intentar_quemar(motor.rival)
	comprobar(motor.rival.quemadura_turnos == Balance.QUEMADURA_TURNOS, "La quemadura dura 3 turnos")
	var ps_inicial: int = r.ps_actual
	for t: int in 3:
		motor.elegir_accion({"tipo": "movimiento", "indice": 0})
		comprobar(r.ps_actual == ps_inicial - 3 * (t + 1), "Turno %d: la quemadura quita 3 PS (PS %d)" % [t + 1, r.ps_actual])
	comprobar(not motor.rival.esta_quemado(), "Tras 3 turnos ya no está quemado")
	comprobar(_hay_mensaje("ya no está quemado"), "Mensaje de fin de quemadura")
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(r.ps_actual == ps_inicial - 9, "El cuarto turno no quema")
	motor._intentar_quemar(motor.jugador)
	comprobar(not motor.jugador.esta_quemado(), "Los de tipo Fuego son inmunes a la quemadura")
	motor._intentar_quemar(motor.rival)
	motor.rival.quemadura_turnos = 1
	motor._intentar_quemar(motor.rival)
	comprobar(motor.rival.quemadura_turnos == 1, "No hay dos quemaduras a la vez (no se reinicia)")


func _prueba_retroceso() -> void:
	var pirico: Movimiento = _mov(&"mordisco_pirico", {"efectos": [{"efecto": "retroceso", "prob": 100}] as Array[Dictionary]})
	# El usuario actúa primero: el rival pierde su acción.
	var rapido: DinoInstancia = _dino(_especie(&"veloraz", [pirico]), _stats(80, 50, 50, 20, 50, 99))
	var lento: DinoInstancia = _dino(_especie(&"mozza", ["chapoteo"]), _stats(80, 50, 50, 50, 50, 10))
	var motor: MotorCombate = _motor(rapido, [lento] as Array[DinoInstancia])
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(_usos(MotorCombate.RIVAL) == 0, "Retroceso: el rival más lento pierde su acción")
	comprobar(_hay_mensaje("retrocedió"), "Mensaje de retroceso")
	# El usuario actúa segundo: no tiene efecto.
	var rapido2: DinoInstancia = _dino(_especie(&"mozza", ["chapoteo"]), _stats(80, 50, 50, 50, 50, 99))
	var lento2: DinoInstancia = _dino(_especie(&"veloraz", [pirico]), _stats(80, 50, 50, 20, 50, 10))
	motor = _motor(lento2, [rapido2] as Array[DinoInstancia])
	for i: int in 3:
		motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(_usos(MotorCombate.RIVAL) == 3 and not _hay_mensaje("perdió su turno"), "Retroceso: si el rival ya actuó, no pierde ningún turno")


func _prueba_recarga() -> void:
	var fragua: Movimiento = _mov(&"fragua_viva", {"precision": 100})
	var j: DinoInstancia = _dino(_especie(&"dracobeast", [fragua, "garrazo"]), _stats(200, 50, 200, 30, 200, 99))
	var r: DinoInstancia = _dino(_especie(&"mamuthus", ["meneo"]), _stats(200, 50, 200, 50, 200, 10))
	var motor: MotorCombate = _motor(j, [r] as Array[DinoInstancia])
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(motor.jugador_debe_recargar(), "Fragua viva obliga a recargar")
	var pa_antes: Array[int] = j.pa_actuales.duplicate()
	mensajes.clear()
	usados.clear()
	motor.elegir_accion({"tipo": "movimiento", "indice": 1})
	comprobar(_hay_mensaje("necesita descansar"), "Mensaje 'necesita descansar'")
	comprobar(_usos(MotorCombate.JUGADOR) == 0, "El turno de recarga no usa movimientos")
	comprobar(j.pa_actuales == pa_antes, "Recargar no gasta PA")
	comprobar(not motor.jugador_debe_recargar(), "La recarga dura un solo turno")
	motor.elegir_accion({"tipo": "movimiento", "indice": 1})
	comprobar(_usos(MotorCombate.JUGADOR) == 1, "Tras recargar vuelve a atacar")
	fragua.precision = 0
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(_hay_mensaje("falló") and not motor.jugador_debe_recargar(), "Si Fragua viva falla, no hay que descansar")


func _prueba_no_consecutivo() -> void:
	var j: DinoInstancia = _dino(_especie(&"dracobeast", ["grito_dragon", "garrazo"]), _stats(200, 50, 200, 50, 200, 99))
	var r: DinoInstancia = _dino(_especie(&"mamuthus", ["meneo"]), _stats(200, 50, 200, 50, 200, 10))
	var motor: MotorCombate = _motor(j, [r] as Array[DinoInstancia])
	comprobar(motor.movimiento_seleccionable(motor.jugador, 0), "Grito dragón disponible al inicio")
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(motor.jugador.etapas["atq"] == 1 and motor.jugador.etapas["atqe"] == 1, "Grito dragón sube Atq y AtqE")
	comprobar(not motor.movimiento_seleccionable(motor.jugador, 0), "No se puede usar dos turnos seguidos")
	comprobar(motor.movimiento_seleccionable(motor.jugador, 1), "Los demás movimientos siguen disponibles")
	motor.elegir_accion({"tipo": "movimiento", "indice": 1})
	comprobar(motor.movimiento_seleccionable(motor.jugador, 0), "Disponible de nuevo un turno después")


func _prueba_robo_vida() -> void:
	var j: DinoInstancia = _dino(_especie(&"estegostrius", ["placas_vitales"]), _stats(100, 80, 50, 20, 50, 99))
	var r: DinoInstancia = _dino(_especie(&"mozza", ["chapoteo"]), _stats(100, 50, 40, 20, 50, 10))
	var motor: MotorCombate = _motor(j, [r] as Array[DinoInstancia])
	j.ps_actual = 50
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	var dano: int = golpes[0][1]
	comprobar(j.ps_actual == 50 + roundi(dano * 0.4), "Placas vitales roba el 40%% del daño (%d de %d)" % [j.ps_actual - 50, dano])
	comprobar(_hay_mensaje("robó"), "Mensaje de robo de vida")


func _prueba_multigolpe() -> void:
	var conteo: Dictionary = {}
	for i: int in 60:
		var j: DinoInstancia = _dino(_especie(&"veloraz", ["corte_volcanico"]), _stats(100, 50, 50, 30, 50, 99))
		var r: DinoInstancia = _dino(_especie(&"mamuthus", ["meneo"]), _stats(300, 50, 300, 50, 300, 10))
		var motor: MotorCombate = _motor(j, [r] as Array[DinoInstancia])
		motor.elegir_accion({"tipo": "movimiento", "indice": 0})
		var n: int = golpes.filter(func(g: Array) -> bool: return g[0] == MotorCombate.RIVAL).size()
		conteo[n] = conteo.get(n, 0) + 1
		comprobar(n >= 3 and n <= 6, "Multigolpe da entre 3 y 6 golpes (%d)" % n)
		comprobar(_hay_mensaje("¡Golpeó %d veces!" % n), "Mensaje '¡Golpeó %d veces!'" % n)
	comprobar(conteo.size() >= 3, "El número de golpes varía (%s)" % conteo)


func _prueba_forcejeo() -> void:
	var j: DinoInstancia = _dino(_especie(&"t_rey"), _stats(100, 50, 50, 50, 50, 99))
	var r: DinoInstancia = _dino(_especie(&"mamuthus", ["meneo"]), _stats(100, 50, 50, 50, 50, 10))
	var motor: MotorCombate = _motor(j, [r] as Array[DinoInstancia])
	for i: int in j.pa_actuales.size():
		j.pa_actuales[i] = 0
	comprobar(motor.debe_usar_forcejeo(motor.jugador), "Sin PA se debe usar Forcejeo")
	var ps_antes: int = j.ps_actual
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(usados.has([MotorCombate.JUGADOR, &"forcejeo"]), "Se usó Forcejeo")
	var dano: int = golpes.filter(func(g: Array) -> bool: return g[0] == MotorCombate.RIVAL)[0][1]
	comprobar(ps_antes - j.ps_actual == maxi(1, roundi(dano * 0.25)), "Forcejeo: el usuario recibe 1/4 del daño")
	comprobar(j.pa_actuales.max() == 0, "Forcejeo no cambia los PA")


func _prueba_retroceso_al_fallar() -> void:
	var cuello: Movimiento = _mov(&"cuello_hoja", {"precision": 0})
	var j: DinoInstancia = _dino(_especie(&"brontopress", [cuello]), _stats(100, 60, 50, 50, 50, 99))
	var r: DinoInstancia = _dino(_especie(&"mozza", ["chapoteo"]), _stats(100, 50, 50, 50, 50, 10))
	var motor: MotorCombate = _motor(j, [r] as Array[DinoInstancia])
	var esperado_max: int = motor.calcular_dano_bruto(30.0, Movimiento.TIPO_NORMAL, motor.jugador, motor.jugador, 1.0)
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(_hay_mensaje("falló"), "Cuello hoja falla")
	comprobar(r.ps_actual == r.ps_max(), "Al fallar no daña al rival")
	var propio: Array = golpes.filter(func(g: Array) -> bool: return g[0] == MotorCombate.JUGADOR)
	comprobar(propio.size() == 1, "Al fallar, el usuario recibe un golpe")
	comprobar(propio.size() == 1 and propio[0][1] <= esperado_max and propio[0][1] >= roundi(esperado_max * 0.85) - 1,
		"El golpe propio equivale a potencia 30 Normal (%s)" % [propio])
	comprobar(j.ps_actual < j.ps_max(), "El usuario perdió PS")


func _prueba_arctodus() -> void:
	# Abrazo de oso: va antes que un rival más rápido, que pierde su acción; no se repite.
	var j: DinoInstancia = _dino(_especie(&"arctodus", [_mov(&"abrazo_de_oso", {"precision": 100}), _mov(&"garrazo")]), _stats(100, 50, 50, 50, 50, 5))
	var r: DinoInstancia = _dino(_especie(&"mozza", ["mordisco"]), _stats(100, 50, 50, 50, 50, 99))
	var motor: MotorCombate = _motor(j, [r] as Array[DinoInstancia])
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(_usos(MotorCombate.RIVAL) == 0 and _hay_mensaje("soltarse del abrazo"), "Abrazo de oso: actúa primero y el rival no se mueve")
	comprobar(r.ps_actual < r.ps_max(), "Abrazo de oso hace daño")
	comprobar(not motor.movimiento_seleccionable(motor.jugador, 0), "Abrazo de oso no se puede usar seguido")
	motor.elegir_accion({"tipo": "movimiento", "indice": 1})
	comprobar(_usos(MotorCombate.RIVAL) == 1, "El abrazo dura un solo turno")

	# Si falla, se puede repetir hasta que acierte.
	j.especie.movimientos[0].precision = 0
	for i: int in 2:
		motor.elegir_accion({"tipo": "movimiento", "indice": 0})
		comprobar(motor.movimiento_seleccionable(motor.jugador, 0), "Si Abrazo de oso falla, se puede volver a usar")
	j.especie.movimientos[0].precision = 100
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(not motor.movimiento_seleccionable(motor.jugador, 0), "Cuando acierta, ya no se puede repetir")

	# RompeHuesos: el retroceso solo cuenta en el turno del ataque.
	var golpe: Movimiento = _mov(&"rompehuesos", {"potencia": 5, "efectos": [{"efecto": "retroceso", "prob": 100}] as Array[Dictionary]})
	j = _dino(_especie(&"arctodus", [golpe, _mov(&"meneo")]), _stats(100, 50, 50, 50, 50, 5))
	r = _dino(_especie(&"mozza", ["mordisco"]), _stats(100, 50, 50, 50, 50, 99))
	motor = _motor(j, [r] as Array[DinoInstancia])
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(_usos(MotorCombate.RIVAL) == 1 and not _hay_mensaje("retrocedió"), "RompeHuesos golpea a un rival que ya actuó")
	motor.elegir_accion({"tipo": "movimiento", "indice": 1})
	comprobar(_usos(MotorCombate.RIVAL) == 2 and not _hay_mensaje("retrocedió"), "En el turno siguiente se mueve con normalidad")


func _prueba_objetos() -> void:
	var j: DinoInstancia = _dino(_especie(&"trice", ["meneo"]), _stats(100, 50, 50, 50, 50, 5))
	var r: DinoInstancia = _dino(_especie(&"mozza", ["chapoteo"]), _stats(100, 50, 50, 50, 50, 99))
	var motor: MotorCombate = _motor(j, [r] as Array[DinoInstancia])
	j.ps_actual = 50
	comprobar(motor.puede_usar_objeto(Objetos.POCION), "Se puede usar una poción con PS incompletos")
	motor.elegir_accion({"tipo": "objeto", "id": Objetos.POCION})
	comprobar(objetos_usados.size() == 1 and objetos_usados[0] == Objetos.POCION, "Se emite objeto_usado")
	comprobar(usados.size() == 1 and usados[0][0] == MotorCombate.RIVAL, "El rival actúa después del objeto")
	comprobar(mensajes.find("¡Usaste Poción!") < mensajes.find("¡MOZZA rival usó CHAPOTEO!"), "El objeto va primero aunque el jugador sea más lento")
	comprobar(j.ps_actual == 70, "La poción cura 20 PS")
	j.ps_actual = j.ps_max() - 5
	motor.elegir_accion({"tipo": "objeto", "id": Objetos.SUPERPOCION})
	comprobar(j.ps_actual == j.ps_max(), "La curación no pasa del máximo")
	comprobar(not motor.puede_usar_objeto(Objetos.POCION), "Con PS completos no se puede usar un objeto")
	j.pa_actuales[0] = 0
	comprobar(motor.puede_usar_objeto(Objetos.HIERBA), "La Hierba Med. sirve si faltan PA")
	motor.elegir_accion({"tipo": "objeto", "id": Objetos.HIERBA, "ataque": 0})
	comprobar(j.pa_actuales[0] == j.movimientos()[0].pa_max, "La Hierba Med. recupera los PA del ataque elegido")
	comprobar(not MotorCombate.Resultado.has("HUIDA") and not MotorCombate.Estado.has("HUIDA"), "Ya no existe Huir (GDD 10.1)")


## Equipo y cambio de dino (GDD 8.5 y 10.1.1).
func _prueba_equipo() -> void:
	# Cambio voluntario: gasta el turno y el rival ataca al que entra.
	var a: DinoInstancia = _dino(_especie(&"t_rey", ["meneo"]), _stats(100, 50, 50, 50, 50, 99))
	var b: DinoInstancia = _dino(_especie(&"mozza", ["mordisco"]), _stats(100, 50, 50, 50, 50, 99))
	var c: DinoInstancia = _dino(_especie(&"trice", ["embestida"]), _stats(100, 50, 50, 50, 50, 99))
	var r: DinoInstancia = _dino(_especie(&"carnivex", [_mov(&"garrazo", {"precision": 100})]), _stats(200, 60, 60, 50, 60, 10))
	var motor: MotorCombate = _motor_equipo([a, b, c], [r])
	var retirados: Array = []
	var enviados: Array = []
	motor.jugador_retirado.connect(func(l: Luchador) -> void: retirados.append(l.dino))
	motor.jugador_enviado.connect(func(l: Luchador) -> void: enviados.append(l.dino))
	comprobar(motor.jugador.dino == a and motor.indice_activo == 0, "Sale el primer dino del equipo")
	comprobar(motor.dinos_para_cambio() == ([1, 2] as Array[int]), "Se puede cambiar a los otros dos")
	comprobar(not motor.puede_cambiar_a(0), "No se puede cambiar al que ya lucha")
	motor.jugador.etapas["atq"] = 2
	motor.jugador.bloqueado = &"meneo"
	motor.jugador.quemadura_turnos = 2
	var luchador_a: Luchador = motor.jugador
	motor.elegir_accion({"tipo": "cambio", "indice": 1})
	comprobar(motor.turno == 1, "Cambiar de dino gasta el turno")
	comprobar(motor.jugador.dino == b and motor.indice_activo == 1, "Entra el dino elegido")
	comprobar(retirados == [a] and enviados == [b], "Señales de retirada y entrada")
	comprobar(mensajes.find("¡Vuelve, T-REY!") >= 0 and mensajes.find("¡Vuelve, T-REY!") < mensajes.find("¡Adelante, MOZZA!"), "Mensajes '¡Vuelve, X!' y '¡Adelante, Y!'")
	comprobar(mensajes.find("¡Adelante, MOZZA!") < mensajes.find("¡CARNIVEX rival usó GARRAZO!"), "El cambio va antes que el ataque del rival, aunque el jugador sea más rápido")
	comprobar(golpes.size() == 1 and golpes[0][0] == MotorCombate.JUGADOR and b.ps_actual < b.ps_max() and a.ps_actual == a.ps_max(),
		"El rival ataca al dino que acaba de entrar")
	comprobar(_usos(MotorCombate.JUGADOR) == 0, "Al cambiar, el jugador no ataca ese turno")
	comprobar(luchador_a.etapas["atq"] == 2 and luchador_a.bloqueado == &"", "Al salir se queda con sus etapas y pierde el bloqueo")
	comprobar(_motor_equipo([a, b, c], [r]).jugador.etapas["atq"] == 0, "Un combate nuevo empieza sin etapas")
	comprobar(luchador_a.quemadura_turnos == 2, "La quemadura se queda con el dino que sale y no avanza en el banco")
	# Cambio imposible: se rechaza sin gastar el turno.
	motor.elegir_accion({"tipo": "cambio", "indice": 1})
	comprobar(motor.turno == 1 and motor.estado == MotorCombate.Estado.ELEGIR_ACCION, "Cambiar al que ya lucha no gasta el turno")
	c.ps_actual = 0
	comprobar(not motor.puede_cambiar_a(2), "No se puede cambiar a un dino debilitado")
	motor.elegir_accion({"tipo": "cambio", "indice": 2})
	comprobar(motor.turno == 1, "Cambiar a un debilitado no gasta el turno")
	# Al volver, la quemadura sigue con sus turnos.
	motor.elegir_accion({"tipo": "cambio", "indice": 0})
	comprobar(motor.jugador == luchador_a and motor.jugador.esta_quemado(), "Al volver a entrar sigue quemado")
	comprobar(_hay_mensaje("¡T-REY sufre por la quemadura!"), "La quemadura vuelve a avanzar al luchar")

	# Objeto sobre un dino del banco.
	c.ps_actual = 0
	b.ps_actual = 40
	comprobar(motor.puede_usar_objeto(Objetos.POCION, 1), "Se puede curar a un dino del banco")
	comprobar(not motor.puede_usar_objeto(Objetos.POCION, 2), "No se puede curar a un debilitado")
	var ps_activo: int = motor.jugador.dino.ps_actual
	motor.elegir_accion({"tipo": "objeto", "id": Objetos.POCION, "objetivo": 1})
	comprobar(b.ps_actual == 60, "La poción cura al dino elegido del banco")
	comprobar(_hay_mensaje("¡MOZZA recuperó 20 PS!"), "Mensaje de curación con el nombre del dino del banco")
	comprobar(motor.jugador.dino.ps_actual <= ps_activo, "El dino que lucha no se cura")

	# Recarga: mientras descansa no puede cambiar.
	var fragua: Movimiento = _mov(&"fragua_viva", {"precision": 100})
	var d1: DinoInstancia = _dino(_especie(&"dracobeast", [fragua]), _stats(200, 50, 200, 30, 200, 99))
	var d2: DinoInstancia = _dino(_especie(&"mozza", ["mordisco"]), _stats(200, 50, 200, 50, 200, 99))
	var lento: DinoInstancia = _dino(_especie(&"mamuthus", ["meneo"]), _stats(300, 50, 300, 50, 300, 10))
	motor = _motor_equipo([d1, d2], [lento])
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(motor.jugador_debe_recargar(), "Fragua viva obliga a descansar")
	motor.elegir_accion({"tipo": "cambio", "indice": 1})
	comprobar(motor.jugador.dino == d1 and _hay_mensaje("necesita descansar"), "Un dino que descansa no puede cambiarse ese turno")

	# Cambio obligado y derrota solo con todo el equipo debilitado.
	var x: DinoInstancia = _dino(_especie(&"trice", ["meneo"]), _stats(20, 20, 20, 20, 20, 10))
	var y: DinoInstancia = _dino(_especie(&"trice", ["meneo"]), _stats(20, 20, 20, 20, 20, 10))
	var z: DinoInstancia = _dino(_especie(&"mozza", ["meneo"]), _stats(20, 20, 20, 20, 20, 10))
	var fuerte: DinoInstancia = _dino(_especie(&"t_rey", [_mov(&"explosion_de_almas", {"precision": 100, "pa_max": 50})]), _stats(100, 50, 50, 900, 50, 99))
	motor = _motor_equipo([x, y, z], [fuerte])
	for dino: DinoInstancia in [x, y, z]:
		dino.ps_actual = dino.ps_max() - 1
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(x.esta_debilitado() and motor.estado == MotorCombate.Estado.CAMBIO_OBLIGADO, "Si cae el dino y quedan otros, hay cambio obligado")
	comprobar(not motor.ha_terminado(), "El combate sigue mientras quedan dinos")
	comprobar(not motor.elegir_cambio_obligado(0), "No se puede enviar a un dino debilitado")
	var turno_antes: int = motor.turno
	comprobar(motor.elegir_cambio_obligado(2), "El cambio obligado acepta un dino que puede luchar")
	comprobar(motor.jugador.dino == z and motor.estado == MotorCombate.Estado.ELEGIR_ACCION and motor.turno == turno_antes,
		"El cambio obligado no gasta turno")
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	motor.elegir_cambio_obligado(1)
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(motor.estado == MotorCombate.Estado.DERROTA, "Se pierde cuando caen todos los dinos del equipo")
	comprobar(_hay_mensaje("¡No te quedan dinos que puedan luchar!"), "Mensaje de equipo sin dinos")
	comprobar(motor.estado_equipo_jugador() == ([false, false, false] as Array[bool]), "Puntos del equipo: los 3 debilitados")

	# Empieza el primero que puede luchar.
	var caido: DinoInstancia = _dino(_especie(&"trice", ["meneo"]), _stats(50, 50, 50, 50, 50, 50))
	caido.ps_actual = 0
	motor = _motor_equipo([caido, b], [r])
	comprobar(motor.jugador.dino == b and _hay_mensaje("¡Adelante, MOZZA!"), "Si el primero está debilitado, sale el siguiente")


## El entrenador habla antes de enviar a un dino concreto (Rosendo, Kelvin).
func _prueba_textos_entre_dinos() -> void:
	var j: DinoInstancia = _dino(_especie(&"t_rey", [_mov(&"explosion_de_almas", {"precision": 100, "pa_max": 50})]), _stats(100, 50, 50, 900, 50, 99))
	var rivales: Array[DinoInstancia] = []
	for id: StringName in [&"trice", &"parasiphon", &"brontopress"]:
		rivales.append(_dino(_especie(id, ["meneo"]), _stats(60, 50, 50, 50, 10, 10)))
	var motor: MotorCombate = _motor(j, rivales, {"nombre_entrenador": "Kelvin", "textos_entre_dinos": {2: ["¡No puede ser!"]}})
	var dichos: Array = []
	motor.entrenador_habla.connect(func(t: Array) -> void:
		dichos.append(t)
		mensajes.append("<habla>"))
	comprobar(motor.estado_equipo_rival() == ([true, true, true] as Array[bool]), "Puntos del rival: 3 dinos")
	while not motor.ha_terminado() and motor.turno < 10:
		motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(dichos == [["¡No puede ser!"]], "El entrenador habla una sola vez (%s)" % [dichos])
	var habla: int = mensajes.find("<habla>")
	comprobar(habla > mensajes.find("¡Kelvin envía a PARASIPHON!") and habla < mensajes.find("¡Kelvin envía a BRONTOPRESS!"),
		"Habla justo antes de enviar al tercer dino")
	comprobar(motor.estado == MotorCombate.Estado.VICTORIA, "Victoria tras vencer a los 3")


func _prueba_etapas() -> void:
	var j: DinoInstancia = _dino(_especie(&"parasiphon", ["salto_agil"]), _stats(100, 50, 50, 50, 50, 99))
	var r: DinoInstancia = _dino(_especie(&"mozza", ["chapoteo"]), _stats(100, 50, 50, 50, 50, 10))
	var motor: MotorCombate = _motor(j, [r] as Array[DinoInstancia])
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(motor.jugador.etapas["vel"] == 1, "Salto ágil: Vel +1")
	comprobar(motor.jugador.etapas["atq"] == -1, "Chapoteo del rival: Atq −1")
	comprobar(_hay_mensaje("¡La Velocidad de PARASIPHON subió!"), "Mensaje de subida de etapa")
	comprobar(_hay_mensaje("¡El Ataque de PARASIPHON bajó!"), "Mensaje de bajada de etapa")
	for i: int in 8:
		motor.cambiar_etapa(motor.jugador, "vel", 1)
	comprobar(motor.jugador.etapas["vel"] == 6, "Las etapas no pasan de +6")
	comprobar(_hay_mensaje("no puede subir más"), "Mensaje de tope de etapa")
	motor.cambiar_etapa(motor.rival, "def", 2)
	comprobar(_hay_mensaje("subió mucho"), "Mensaje de +2")


func _prueba_precision() -> void:
	var j: DinoInstancia = _dino(_especie(&"spirokraken", [_mov(&"tintazo")]), _stats(900, 50, 50, 50, 50, 99))
	var r: DinoInstancia = _dino(_especie(&"mozza", ["chapoteo"]), _stats(900, 50, 50, 50, 50, 10))
	var motor: MotorCombate = _motor(j, [r] as Array[DinoInstancia])
	motor.cambiar_etapa(motor.jugador, "prec", -0.5)
	comprobar(motor.jugador.etapas["prec"] == -0.5 and _hay_mensaje("¡La Precisión de SPIROKRAKEN bajó!"), "Tintazo: la Precisión baja 0,5 puntos")
	var aciertos: Dictionary[String, int] = {"tintazo": 0, "tsunami": 0, "salto_agil": 0}
	var movimientos: Dictionary = {"tintazo": _mov(&"tintazo", {"precision": 100}), "tsunami": _mov(&"tsunami"), "salto_agil": _mov(&"salto_agil")}
	for i: int in 2000:
		for id: String in aciertos:
			aciertos[id] += int(motor._acierta(motor.jugador, movimientos[id]))
	comprobar(absf(aciertos["tintazo"] / 2000.0 - 0.8) < 0.04, "Con −0,5 acierta 8 de cada 10 veces (%d de 2000)" % aciertos["tintazo"])
	comprobar(aciertos["tsunami"] == 2000, "Tsunami nunca falla")
	comprobar(aciertos["salto_agil"] == 2000, "Lo que el dino hace sobre sí mismo no falla")


func _prueba_embestida() -> void:
	var rival: DinoInstancia = _dino(_especie(&"mozza", ["chapoteo"]), _stats(900, 50, 50, 50, 50, 10))
	var embestida: Movimiento = _mov(&"embestida")
	for vida: int in [100, 300]:
		var motor: MotorCombate = _motor(_dino(_especie(&"estegostrius", [embestida]), _stats(vida, 50, 50, 50, 50, 99)), [rival] as Array[DinoInstancia])
		var esperado: int = motor.calcular_dano_bruto(embestida.potencia + (vida + Balance.BONO_PS) * 0.15, embestida.tipo, motor.jugador, motor.rival, 1.0)
		comprobar(motor.calcular_dano(motor.jugador, motor.rival, embestida, 1.0) == esperado, "Embestida suma a su potencia el 15 %% de los PS máximos (Vida %d)" % vida)


## Ni con crítico ni con el Ataque al máximo un ataque Normal quita más del 40 % de los PS máximos.
func _prueba_tope_normal() -> void:
	var r: DinoInstancia = _dino(_especie(&"trice", ["meneo"]), _stats(100, 50, 20, 50, 20, 50))
	for id: StringName in catalogo.ids_movimientos():
		var mov: Movimiento = _mov(id)
		if mov.tipo != Movimiento.TIPO_NORMAL or not mov.es_de_dano():
			continue
		var motor: MotorCombate = _motor(_dino(_especie(&"t_rey", [mov]), _stats(300, 300, 50, 50, 50, 300)), [r] as Array[DinoInstancia], {"criticos": true})
		motor.jugador.etapas["atq"] = 6
		for i: int in 40:
			r.ps_actual = r.ps_max()
			golpes.clear()
			motor._ataque_con_dano(motor.jugador, motor.rival, mov)
			if not comprobar(golpes[0][1] == 52, "%s no pasa del 40 %% (%d de 130)" % [mov.nombre, golpes[0][1]]):
				break


func _prueba_cambio_de_rival() -> void:
	var j: DinoInstancia = _dino(_especie(&"t_rey", [_mov(&"explosion_de_almas", {"precision": 100, "pa_max": 50})]), _stats(100, 50, 50, 900, 50, 99))
	var r1: DinoInstancia = _dino(_especie(&"trice", ["meneo"]), _stats(60, 50, 50, 50, 10, 10))
	var r2: DinoInstancia = _dino(_especie(&"parasiphon", ["coletazo"]), _stats(60, 50, 50, 50, 10, 10))
	var enviados: Array = []
	var motor: MotorCombate = _motor(j, [r1, r2] as Array[DinoInstancia], {"nombre_entrenador": "Steller"})
	motor.rival_enviado.connect(func(l: Luchador) -> void: enviados.append(l.dino.especie.id))
	comprobar(_hay_mensaje("¡Steller envía a TRICE!"), "Mensaje de entrada del líder")
	comprobar(mensajes[0].begins_with("¡Adelante, ") and mensajes[1] == "¡Steller envía a TRICE!", "Primero sale el dino del jugador: %s" % [mensajes.slice(0, 2)])
	var guardia: int = 0
	while not motor.ha_terminado() and guardia < 10:
		motor.elegir_accion({"tipo": "movimiento", "indice": 0})
		guardia += 1
	comprobar(enviados == [&"parasiphon"], "El líder envía a su segundo dino")
	comprobar(_hay_mensaje("¡Steller envía a PARASIPHON!"), "Mensaje '¡Steller envía a PARASIPHON!'")
	comprobar(motor.estado == MotorCombate.Estado.VICTORIA, "Victoria tras vencer a los 2 dinos")
	comprobar(motor.rival.etapas["def"] == 0, "El dino nuevo empieza sin etapas")


func _prueba_curacion() -> void:
	var foto: Movimiento = _mov(&"fotosintesis", {"precision": 100})
	var j: DinoInstancia = _dino(_especie(&"trice", [foto]), _stats(100, 50, 50, 50, 50, 99))
	var r: DinoInstancia = _dino(_especie(&"mozza", ["chapoteo"]), _stats(100, 50, 50, 50, 50, 10))
	var motor: MotorCombate = _motor(j, [r] as Array[DinoInstancia])
	j.ps_actual = 30
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(j.ps_actual == 95, "Fotosíntesis cura la mitad de los PS máximos (65 de 130)")
	j.ps_actual = j.ps_max() - 10
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(j.ps_actual == j.ps_max(), "Fotosíntesis no pasa del máximo")
	motor.elegir_accion({"tipo": "movimiento", "indice": 0})
	comprobar(_hay_mensaje("ya están al máximo"), "Mensaje con PS al máximo")


## Golpe crítico: 7.8 % por golpe, ×1.5 de daño y mensaje tras el golpe.
func _prueba_criticos() -> void:
	var j: DinoInstancia = _dino(_especie(&"t_rey", ["aranazo"]), _stats(60, 50, 50, 50, 50, 50))
	var r: DinoInstancia = _dino(_especie(&"trice", ["meneo"]), _stats(2000, 50, 50, 50, 50, 50))
	var motor: MotorCombate = _motor(j, [r] as Array[DinoInstancia], {"criticos": true})
	motor.rng = _rng_fijo(31)
	var mov: Movimiento = _mov(&"aranazo")
	var normal_max: int = motor.calcular_dano(motor.jugador, motor.rival, mov, 1.0)
	var normal_min: int = motor.calcular_dano(motor.jugador, motor.rival, mov, 0.85)
	var intentos: int = 4000
	var criticos: int = 0
	var rangos_ok: bool = true
	var orden_ok: bool = true
	for i: int in intentos:
		r.ps_actual = r.ps_max() - 1
		mensajes.clear()
		golpes.clear()
		motor._ataque_con_dano(motor.jugador, motor.rival, mov)
		var dano: int = golpes[0][1]
		if mensajes.has("¡Un golpe crítico!"):
			criticos += 1
			orden_ok = orden_ok and mensajes[0] == "¡Un golpe crítico!"
			rangos_ok = rangos_ok and dano >= roundi(normal_min * 1.5) - 1 and dano <= roundi(normal_max * 1.5) + 1
		else:
			rangos_ok = rangos_ok and dano >= normal_min and dano <= normal_max
	var tasa: float = criticos / float(intentos)
	comprobar(tasa > 0.06 and tasa < 0.10, "Los críticos salen cerca del 7.8 %% (%.1f %%)" % (tasa * 100.0))
	comprobar(rangos_ok, "El crítico multiplica el daño ×1.5; el golpe normal no")
	comprobar(orden_ok, "El mensaje del crítico va justo después del golpe")
	motor.criticos = false
	var hubo: bool = false
	for i: int in 300:
		r.ps_actual = r.ps_max() - 1
		mensajes.clear()
		motor._ataque_con_dano(motor.jugador, motor.rival, mov)
		hubo = hubo or mensajes.has("¡Un golpe crítico!")
	comprobar(not hubo, "Con la opción \"criticos\" apagada no hay críticos")


# --- 100 combates simulados ---

func _simular_combates() -> void:
	var ids: Array[StringName] = catalogo.ids_especies()
	var forcejeo: Movimiento = catalogo.movimiento_forcejeo()
	var terminados: int = 0
	# Las lambdas capturan las variables locales por valor: se usa un Dictionary como contador.
	var cayeron: Dictionary = {"n": 0}
	var turnos_totales: int = 0
	var turnos_1v1: Array[int] = []
	var resultados: Dictionary = {}
	for n: int in COMBATES_SIMULADOS:
		var stats_partida: Dictionary = {}
		for id: StringName in ids:
			stats_partida[id] = GeneradorStats.generar(catalogo.obtener_especie(id), rng)
		# Equipos de 1, 2 o 3 dinos por lado; solo los 1 contra 1 cuentan para el balance de turnos.
		var tamano: int = [1, 2, 3][n % 3]
		var es_lider: bool = tamano > 1
		var equipo: Array[DinoInstancia] = []
		var rivales: Array[DinoInstancia] = []
		for k: int in tamano:
			var id_j: StringName = ids[rng.randi_range(0, ids.size() - 1)]
			equipo.append(_dino(catalogo.obtener_especie(id_j), stats_partida[id_j]))
			var id_r: StringName = ids[rng.randi_range(0, ids.size() - 1)]
			rivales.append(_dino(catalogo.obtener_especie(id_r), stats_partida[id_r]))
		var motor: MotorCombate = MotorCombate.new(equipo, rivales, {
			"modo_ia": IaRival.MODO_LIDER if es_lider else [IaRival.MODO_SUAVE, IaRival.MODO_AZAR, IaRival.MODO_ENTRENADOR][(n / 3) % 3],
			"nombre_entrenador": "Steller" if es_lider else "",
			"textos_entre_dinos": {1: ["¡Sigue!"]}, "forcejeo": forcejeo}, rng)
		motor.golpe_recibido.connect(func(_lado: int, _d: int, antes: int, despues: int, ps_max: int) -> void:
			if antes >= ps_max and despues <= 0:
				cayeron["n"] += 1)
		motor.iniciar()
		var modo_jugador: String = [IaRival.MODO_LIDER, IaRival.MODO_AZAR][n % 2]
		while not motor.ha_terminado() and motor.turno < MAX_TURNOS:
			if motor.esperando_cambio_obligado():
				motor.elegir_cambio_obligado(motor.dinos_para_cambio()[0])
				continue
			var opciones_cambio: Array[int] = motor.dinos_para_cambio()
			if not opciones_cambio.is_empty() and rng.randf() < 0.1:
				motor.elegir_accion({"tipo": "cambio", "indice": opciones_cambio[rng.randi_range(0, opciones_cambio.size() - 1)]})
				continue
			var indice: int = IaRival.elegir(modo_jugador, motor.jugador, motor.rival, motor.movimientos_disponibles(motor.jugador), rng)
			motor.elegir_accion({"tipo": "movimiento", "indice": maxi(indice, 0)})
		if motor.ha_terminado():
			terminados += 1
		turnos_totales += motor.turno
		if not es_lider:
			turnos_1v1.append(motor.turno)
		var nombre_resultado: String = MotorCombate.Estado.keys()[motor.estado]
		resultados[nombre_resultado] = resultados.get(nombre_resultado, 0) + 1

	turnos_1v1.sort()
	var promedio_1v1: float = turnos_1v1.reduce(func(a: int, b: int) -> int: return a + b, 0) / float(turnos_1v1.size())
	print("")
	print("Combates simulados: %d, terminados: %d, resultados: %s" % [COMBATES_SIMULADOS, terminados, resultados])
	print("Turnos promedio: %.1f en total; 1 contra 1: promedio %.1f, mediana %d (mín %d, máx %d)" % [
		float(turnos_totales) / COMBATES_SIMULADOS, promedio_1v1, turnos_1v1[turnos_1v1.size() / 2], turnos_1v1[0], turnos_1v1[-1]])
	print("")
	comprobar(terminados == COMBATES_SIMULADOS, "Todos los combates terminan (%d de %d)" % [terminados, COMBATES_SIMULADOS])
	comprobar(cayeron["n"] == 0, "Ningún dino con PS completos cae de un golpe (%d casos)" % cayeron["n"])


func _rng_fijo(semilla: int) -> RandomNumberGenerator:
	var r: RandomNumberGenerator = RandomNumberGenerator.new()
	r.seed = semilla
	return r
