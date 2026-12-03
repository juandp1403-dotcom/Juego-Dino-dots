class_name MotorCombate
extends RefCounted
## Lógica del combate por turnos (GDD 10), sin nodos visuales.
## La interfaz escucha las señales y las muestra EN ORDEN (todas se emiten de forma síncrona
## mientras se resuelve el turno). Así la lógica se puede probar sin la interfaz.
##
## Máquina de estados (GDD 12.3):
## INTRO → ELEGIR_ACCION → RESOLVER_TURNO → FIN_DE_TURNO → (ELEGIR_ACCION | CAMBIO_RIVAL | VICTORIA | DERROTA | HUIDA)
## (ELEGIR_MOVIMIENTO y MOCHILA son submenús de la interfaz dentro de ELEGIR_ACCION.)

signal mensaje(texto: String)
signal ps_cambiado(lado: int, ps_actual: int, ps_max: int)
## Cada golpe de un movimiento (no la quemadura ni el retroceso de Forcejeo).
signal golpe_recibido(lado: int, dano: int, ps_antes: int, ps_despues: int, ps_max: int)
signal movimiento_usado(lado: int, movimiento: Movimiento)
signal estado_cambiado(lado: int, quemado: bool)
signal etapa_cambiada(lado: int, stat: String, etapa: int)
signal dino_debilitado(lado: int)
signal rival_enviado(luchador: Luchador)
## El jugador usó un objeto: quien creó el motor debe descontarlo de la mochila.
signal objeto_usado(id: StringName)
signal combate_terminado(resultado: int)

enum Estado { INTRO, ELEGIR_ACCION, RESOLVER_TURNO, FIN_DE_TURNO, CAMBIO_RIVAL, VICTORIA, DERROTA, HUIDA }
enum Resultado { VICTORIA, DERROTA, HUIDA }

const RUTA_FORCEJEO: String = "res://data/movimientos/forcejeo.tres"

const JUGADOR: int = 0
const RIVAL: int = 1

const ACCION_MOVIMIENTO: String = "movimiento"
const ACCION_OBJETO: String = "objeto"
const ACCION_HUIR: String = "huir"
const ACCION_RECARGAR: String = "recargar"
const ACCION_FORCEJEO: String = "forcejeo"

const NOMBRES_STATS_LARGOS: Dictionary[String, String] = {
	"atq": "el Ataque", "def": "la Defensa", "atqe": "el Ataque Especial",
	"defe": "la Defensa Especial", "vel": "la Velocidad",
}

var estado: Estado = Estado.INTRO
var jugador: Luchador
var rival: Luchador
var rivales_pendientes: Array[DinoInstancia] = []
var turno: int = 0
var rng: RandomNumberGenerator

## Opciones del combate.
var puede_huir: bool = true
var mensaje_no_huir: String = "¡Ahora no puedes huir!"
var modo_ia: String = IaRival.MODO_LIDER
var nombre_entrenador: String = ""
var movimiento_forcejeo: Movimiento
## Golpes críticos activos (las pruebas de daño exacto los apagan).
var criticos: bool = true


## opciones: {"puede_huir": bool, "mensaje_no_huir": String, "modo_ia": String,
##            "nombre_entrenador": String, "forcejeo": Movimiento, "criticos": bool}
func _init(dino_jugador: DinoInstancia, dinos_rivales: Array[DinoInstancia], opciones: Dictionary = {}, p_rng: RandomNumberGenerator = null) -> void:
	rng = p_rng
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	puede_huir = opciones.get("puede_huir", true)
	mensaje_no_huir = opciones.get("mensaje_no_huir", mensaje_no_huir)
	modo_ia = opciones.get("modo_ia", IaRival.MODO_LIDER)
	nombre_entrenador = opciones.get("nombre_entrenador", "")
	movimiento_forcejeo = opciones.get("forcejeo", null)
	criticos = opciones.get("criticos", true)
	if movimiento_forcejeo == null:
		movimiento_forcejeo = load(RUTA_FORCEJEO) as Movimiento
	jugador = Luchador.new(dino_jugador, JUGADOR, dino_jugador.nombre_mayusculas())
	rivales_pendientes = dinos_rivales.duplicate()
	rival = _siguiente_rival()


## Emite los mensajes de entrada y deja el motor listo para la primera acción.
func iniciar() -> void:
	estado = Estado.INTRO
	if nombre_entrenador.is_empty():
		mensaje.emit("¡%s te desafía!" % rival.dino.nombre_mayusculas())
	else:
		mensaje.emit("¡%s quiere luchar!" % nombre_entrenador)
		mensaje.emit("¡%s envía a %s!" % [nombre_entrenador, rival.dino.nombre_mayusculas()])
	mensaje.emit("¡Adelante, %s!" % jugador.etiqueta)
	estado = Estado.ELEGIR_ACCION


func ha_terminado() -> bool:
	return estado in [Estado.VICTORIA, Estado.DERROTA, Estado.HUIDA]


# --- Consultas para la interfaz ---

## Índices de los movimientos que se pueden elegir (con PA y sin bloqueo no consecutivo).
func movimientos_disponibles(luchador: Luchador) -> Array[int]:
	var lista: Array[int] = []
	var movs: Array[Movimiento] = luchador.dino.movimientos()
	for i: int in movs.size():
		if movimiento_seleccionable(luchador, i):
			lista.append(i)
	return lista


func movimiento_seleccionable(luchador: Luchador, indice: int) -> bool:
	var mov: Movimiento = luchador.dino.movimientos()[indice]
	return luchador.dino.pa_actuales[indice] > 0 and mov.id != luchador.bloqueado


## Sin PA en ningún movimiento seleccionable: se usa Forcejeo (GDD 10.5).
func debe_usar_forcejeo(luchador: Luchador) -> bool:
	return movimientos_disponibles(luchador).is_empty()


func jugador_debe_recargar() -> bool:
	return jugador.debe_recargar


## Un objeto se puede usar si el dino no está debilitado y no tiene los PS al máximo.
func puede_usar_objeto(_id: StringName) -> bool:
	return not jugador.esta_debilitado() and not jugador.ps_completos()


# --- Turno ---

## Acción del jugador: {"tipo":"movimiento","indice":i} | {"tipo":"objeto","id":&"pocion"} |
## {"tipo":"huir"} | {"tipo":"recargar"} | {"tipo":"forcejeo"}.
## Si el dino debe recargar o no tiene PA, el motor corrige la acción.
func elegir_accion(accion: Dictionary) -> void:
	if estado != Estado.ELEGIR_ACCION:
		push_error("MotorCombate: elegir_accion() fuera de ELEGIR_ACCION")
		return
	var tipo_accion: String = accion.get("tipo", "")
	if tipo_accion == ACCION_HUIR:
		if not puede_huir:
			mensaje.emit(mensaje_no_huir)
			return
		mensaje.emit("¡Escapaste sin problemas!")
		_terminar(Resultado.HUIDA)
		return

	estado = Estado.RESOLVER_TURNO
	turno += 1
	var accion_jugador: Dictionary = _corregir_accion(jugador, accion)
	var accion_rival: Dictionary = _accion_de_la_ia()

	# Objetos primero; después, por Velocidad (empate al azar).
	var orden: Array = []
	if accion_jugador["tipo"] == ACCION_OBJETO:
		orden = [[jugador, accion_jugador], [rival, accion_rival]]
	elif _actua_primero(jugador, rival):
		orden = [[jugador, accion_jugador], [rival, accion_rival]]
	else:
		orden = [[rival, accion_rival], [jugador, accion_jugador]]

	for par: Array in orden:
		var luchador: Luchador = par[0]
		if jugador.esta_debilitado() or rival.esta_debilitado():
			break
		_ejecutar(luchador, par[1])
		_anunciar_debilitados()

	_fin_de_turno()


func _corregir_accion(luchador: Luchador, accion: Dictionary) -> Dictionary:
	if luchador.debe_recargar:
		return {"tipo": ACCION_RECARGAR}
	var tipo_accion: String = accion.get("tipo", "")
	if tipo_accion == ACCION_OBJETO:
		return accion
	if debe_usar_forcejeo(luchador):
		return {"tipo": ACCION_FORCEJEO}
	if tipo_accion == ACCION_MOVIMIENTO and movimiento_seleccionable(luchador, int(accion.get("indice", -1))):
		return accion
	push_warning("MotorCombate: acción no válida %s; se usa el primer movimiento disponible" % accion)
	return {"tipo": ACCION_MOVIMIENTO, "indice": movimientos_disponibles(luchador)[0]}


func _accion_de_la_ia() -> Dictionary:
	if rival.debe_recargar:
		return {"tipo": ACCION_RECARGAR}
	var indice: int = IaRival.elegir(modo_ia, rival, jugador, movimientos_disponibles(rival), rng)
	if indice < 0:
		return {"tipo": ACCION_FORCEJEO}
	return {"tipo": ACCION_MOVIMIENTO, "indice": indice}


func _actua_primero(a: Luchador, b: Luchador) -> bool:
	var vel_a: float = a.stat_efectiva("vel")
	var vel_b: float = b.stat_efectiva("vel")
	if is_equal_approx(vel_a, vel_b):
		return rng.randi_range(0, 1) == 0
	return vel_a > vel_b


func _ejecutar(luchador: Luchador, accion: Dictionary) -> void:
	var objetivo: Luchador = rival if luchador == jugador else jugador
	match accion["tipo"]:
		ACCION_RECARGAR:
			luchador.debe_recargar = false
			mensaje.emit("¡%s necesita descansar!" % luchador.etiqueta)
		ACCION_OBJETO:
			_usar_objeto(StringName(accion["id"]))
		ACCION_FORCEJEO:
			if luchador.retrocedio:
				_anunciar_retroceso(luchador)
				return
			mensaje.emit("¡A %s no le quedan PA!" % luchador.etiqueta)
			_usar_movimiento(luchador, objetivo, movimiento_forcejeo, -1)
		ACCION_MOVIMIENTO:
			if luchador.retrocedio:
				_anunciar_retroceso(luchador)
				return
			var indice: int = int(accion["indice"])
			_usar_movimiento(luchador, objetivo, luchador.dino.movimientos()[indice], indice)


func _anunciar_retroceso(luchador: Luchador) -> void:
	mensaje.emit("¡%s retrocedió y no pudo moverse!" % luchador.etiqueta)


func _usar_objeto(id: StringName) -> void:
	objeto_usado.emit(id)
	mensaje.emit("¡Usaste %s!" % Objetos.nombre(id))
	var curado: int = jugador.dino.curar_ps(Objetos.cura(id))
	ps_cambiado.emit(JUGADOR, jugador.dino.ps_actual, jugador.dino.ps_max())
	mensaje.emit("¡%s recuperó %d PS!" % [jugador.etiqueta, curado])


func _usar_movimiento(usuario: Luchador, objetivo: Luchador, mov: Movimiento, indice: int) -> void:
	if indice >= 0 and mov.pa_max > 0:
		usuario.dino.pa_actuales[indice] = maxi(0, usuario.dino.pa_actuales[indice] - 1)
	mensaje.emit("¡%s usó %s!" % [usuario.etiqueta, mov.nombre.to_upper()])
	movimiento_usado.emit(usuario.lado, mov)
	if mov.tiene_efecto(Movimiento.EFECTO_NO_CONSECUTIVO):
		usuario.no_consecutivo_este_turno = mov.id
	if mov.tiene_efecto(Movimiento.EFECTO_RECARGA):
		usuario.debe_recargar = true

	if not _acierta(mov):
		mensaje.emit("¡El ataque de %s falló!" % usuario.etiqueta)
		var al_fallar: Dictionary = mov.obtener_efecto(Movimiento.EFECTO_RETROCESO_AL_FALLAR)
		if not al_fallar.is_empty():
			var dano: int = calcular_dano_bruto(int(al_fallar["potencia"]), Movimiento.TIPO_NORMAL, usuario, usuario, -1.0)
			mensaje.emit("¡%s se golpeó por el impulso!" % usuario.etiqueta)
			_aplicar_golpe(usuario, dano)
		return

	match mov.categoria:
		Movimiento.CATEGORIA_ESTADO:
			_aplicar_etapas(usuario, objetivo, mov)
		Movimiento.CATEGORIA_CURACION:
			_curar_con_movimiento(usuario, mov)
		_:
			_ataque_con_dano(usuario, objetivo, mov)


func _acierta(mov: Movimiento) -> bool:
	return rng.randf() * 100.0 < mov.precision


func _ataque_con_dano(usuario: Luchador, objetivo: Luchador, mov: Movimiento) -> void:
	var golpes: int = 1
	var multigolpe: Dictionary = mov.obtener_efecto(Movimiento.EFECTO_MULTIGOLPE)
	if not multigolpe.is_empty():
		golpes = rng.randi_range(int(multigolpe["min"]), int(multigolpe["max"]))
	var dano_total: int = 0
	var golpes_dados: int = 0
	for i: int in golpes:
		if objetivo.esta_debilitado():
			break
		var dano: int = calcular_dano(usuario, objetivo, mov)
		var critico: bool = _es_critico()
		if critico:
			dano = maxi(Balance.DANO_MINIMO, roundi(dano * Balance.MULTIPLICADOR_CRITICO))
		dano_total += _aplicar_golpe(objetivo, dano, critico)
		golpes_dados += 1

	var efectividad: float = TablaTipos.efectividad(mov.tipo, objetivo.tipo())
	if TablaTipos.es_muy_eficaz(efectividad):
		mensaje.emit("¡Es muy eficaz!")
	elif TablaTipos.es_poco_eficaz(efectividad):
		mensaje.emit("No es muy eficaz…")
	if not multigolpe.is_empty():
		mensaje.emit("¡Golpeó %d veces!" % golpes_dados)

	var robo: Dictionary = mov.obtener_efecto(Movimiento.EFECTO_ROBO_VIDA)
	if not robo.is_empty() and dano_total > 0 and not usuario.esta_debilitado():
		var cura: int = maxi(1, roundi(dano_total * float(robo["porcentaje"]) / 100.0))
		var curado: int = usuario.dino.curar_ps(cura)
		if curado > 0:
			ps_cambiado.emit(usuario.lado, usuario.dino.ps_actual, usuario.dino.ps_max())
			mensaje.emit("¡%s robó %d PS a %s!" % [usuario.etiqueta, curado, objetivo.etiqueta])

	var autodano: Dictionary = mov.obtener_efecto(Movimiento.EFECTO_AUTODANO)
	if not autodano.is_empty() and dano_total > 0:
		var retroceso: int = maxi(1, roundi(dano_total * float(autodano["fraccion"])))
		mensaje.emit("¡%s se hirió con el retroceso!" % usuario.etiqueta)
		_aplicar_dano_directo(usuario, retroceso)

	if not objetivo.esta_debilitado():
		var quemar: Dictionary = mov.obtener_efecto(Movimiento.EFECTO_QUEMAR)
		if not quemar.is_empty() and _probabilidad(int(quemar["prob"])):
			_intentar_quemar(objetivo)
		var retroceso_efecto: Dictionary = mov.obtener_efecto(Movimiento.EFECTO_RETROCESO)
		if not retroceso_efecto.is_empty() and _probabilidad(int(retroceso_efecto["prob"])):
			# Solo tiene efecto si el objetivo todavía no actuó en este turno (GDD 10.5).
			objetivo.retrocedio = true
	_aplicar_etapas(usuario, objetivo, mov)


func _curar_con_movimiento(usuario: Luchador, mov: Movimiento) -> void:
	var cantidad: int = int(mov.obtener_efecto(Movimiento.EFECTO_CURAR).get("cantidad", 0))
	if usuario.ps_completos():
		mensaje.emit("¡Los PS de %s ya están al máximo!" % usuario.etiqueta)
		return
	var curado: int = usuario.dino.curar_ps(cantidad)
	ps_cambiado.emit(usuario.lado, usuario.dino.ps_actual, usuario.dino.ps_max())
	mensaje.emit("¡%s recuperó %d PS!" % [usuario.etiqueta, curado])


## Aplica los efectos de etapa de un movimiento (cada uno con su probabilidad).
func _aplicar_etapas(usuario: Luchador, objetivo: Luchador, mov: Movimiento) -> void:
	for efecto: Dictionary in mov.obtener_efectos(Movimiento.EFECTO_ETAPA):
		var destino: Luchador = usuario if efecto["objetivo"] == Movimiento.OBJETIVO_USUARIO else objetivo
		if destino.esta_debilitado():
			continue
		if not _probabilidad(int(efecto.get("prob", 100))):
			continue
		cambiar_etapa(destino, efecto["stat"], int(efecto["cambio"]))


func cambiar_etapa(destino: Luchador, stat: String, cambio: int) -> void:
	var actual: int = destino.etapas[stat]
	var nueva: int = clampi(actual + cambio, Balance.ETAPA_MIN, Balance.ETAPA_MAX)
	var nombre_stat: String = NOMBRES_STATS_LARGOS[stat]
	if nueva == actual:
		mensaje.emit("¡%s de %s no puede %s más!" % [_primera_mayuscula(nombre_stat), destino.etiqueta, "subir" if cambio > 0 else "bajar"])
		return
	destino.etapas[stat] = nueva
	etapa_cambiada.emit(destino.lado, stat, nueva)
	var verbo: String = "subió" if cambio > 0 else "bajó"
	if absi(nueva - actual) >= 2:
		verbo += " mucho"
	mensaje.emit("¡%s de %s %s!" % [_primera_mayuscula(nombre_stat), destino.etiqueta, verbo])


func _intentar_quemar(objetivo: Luchador) -> void:
	# Los de tipo Fuego son inmunes y no hay dos quemaduras a la vez (GDD 10.5).
	if objetivo.tipo() == Movimiento.TIPO_FUEGO or objetivo.esta_quemado():
		return
	objetivo.quemadura_turnos = Balance.QUEMADURA_TURNOS
	estado_cambiado.emit(objetivo.lado, true)
	mensaje.emit("¡%s se quemó!" % objetivo.etiqueta)


## Golpe crítico (diseño, "Ataque crítico"): cada golpe que hace daño tiene un 7.8 %.
## No aplica a curas, quemadura, retroceso ni al golpe contra sí mismo al fallar.
func _es_critico() -> bool:
	return criticos and rng.randf() < Balance.PROB_CRITICO


func _probabilidad(porcentaje: int) -> bool:
	if porcentaje >= 100:
		return true
	return rng.randf() * 100.0 < porcentaje


# --- Daño ---

## Daño de un movimiento (GDD 10.3). `factor_azar` < 0 sortea el azar 0.85–1.00.
func calcular_dano(atacante: Luchador, defensor: Luchador, mov: Movimiento, factor_azar: float = -1.0) -> int:
	return calcular_dano_bruto(mov.potencia, mov.tipo, atacante, defensor, factor_azar)


func calcular_dano_bruto(potencia: int, tipo_mov: String, atacante: Luchador, defensor: Luchador, factor_azar: float) -> int:
	if factor_azar < 0.0:
		factor_azar = rng.randf_range(Balance.AZAR_DANO_MIN, Balance.AZAR_DANO_MAX)
	var a: float = TablaTipos.ataque_efectivo(tipo_mov, atacante)
	var d: float = maxf(1.0, TablaTipos.defensa_efectiva(tipo_mov, defensor))
	var base: float = potencia * (a / d) * Balance.FACTOR_DANO
	var dano: float = base * TablaTipos.efectividad(tipo_mov, defensor.tipo()) * factor_azar
	return maxi(Balance.DANO_MINIMO, roundi(dano))


## Aplica un golpe con la regla "no morir de un golpe". Devuelve el daño real.
func _aplicar_golpe(objetivo: Luchador, dano: int, critico: bool = false) -> int:
	var ps_antes: int = objetivo.dino.ps_actual
	var aguanto: bool = false
	if Balance.PROTECCION_GOLPE_UNICO and ps_antes >= objetivo.dino.ps_max() and dano >= ps_antes:
		dano = ps_antes - 1
		aguanto = true
	dano = mini(dano, ps_antes)
	objetivo.dino.ps_actual = ps_antes - dano
	golpe_recibido.emit(objetivo.lado, dano, ps_antes, objetivo.dino.ps_actual, objetivo.dino.ps_max())
	ps_cambiado.emit(objetivo.lado, objetivo.dino.ps_actual, objetivo.dino.ps_max())
	if critico:
		mensaje.emit("¡Un golpe crítico!")
	if aguanto:
		mensaje.emit("¡%s aguantó el golpe!" % objetivo.etiqueta)
	return dano


## Daño que no es un golpe (quemadura, retroceso de Forcejeo): sin protección.
func _aplicar_dano_directo(objetivo: Luchador, dano: int) -> void:
	objetivo.dino.ps_actual = maxi(0, objetivo.dino.ps_actual - dano)
	ps_cambiado.emit(objetivo.lado, objetivo.dino.ps_actual, objetivo.dino.ps_max())


# --- Fin de turno ---

func _fin_de_turno() -> void:
	estado = Estado.FIN_DE_TURNO
	for luchador: Luchador in [jugador, rival]:
		if luchador.esta_debilitado() or not luchador.esta_quemado():
			continue
		mensaje.emit("¡%s sufre por la quemadura!" % luchador.etiqueta)
		_aplicar_dano_directo(luchador, Balance.QUEMADURA_DANO)
		luchador.quemadura_turnos -= 1
		if luchador.esta_debilitado():
			continue
		if not luchador.esta_quemado():
			estado_cambiado.emit(luchador.lado, false)
			mensaje.emit("¡%s ya no está quemado!" % luchador.etiqueta)
	_anunciar_debilitados()

	for luchador: Luchador in [jugador, rival]:
		luchador.retrocedio = false
		luchador.bloqueado = luchador.no_consecutivo_este_turno
		luchador.no_consecutivo_este_turno = &""

	if jugador.esta_debilitado():
		mensaje.emit("¡Perdiste el combate!")
		_terminar(Resultado.DERROTA)
	elif rival.esta_debilitado():
		if rivales_pendientes.is_empty():
			mensaje.emit("¡Ganaste!")
			_terminar(Resultado.VICTORIA)
		else:
			estado = Estado.CAMBIO_RIVAL
			rival = _siguiente_rival()
			mensaje.emit("¡%s envía a %s!" % [nombre_entrenador, rival.dino.nombre_mayusculas()])
			rival_enviado.emit(rival)
			estado = Estado.ELEGIR_ACCION
	else:
		estado = Estado.ELEGIR_ACCION


func _anunciar_debilitados() -> void:
	for luchador: Luchador in [jugador, rival]:
		if luchador.esta_debilitado() and not luchador.debilitado_anunciado:
			luchador.debilitado_anunciado = true
			dino_debilitado.emit(luchador.lado)
			mensaje.emit("¡%s se debilitó!" % luchador.etiqueta)


func _siguiente_rival() -> Luchador:
	var dino: DinoInstancia = rivales_pendientes.pop_front()
	return Luchador.new(dino, RIVAL, "%s rival" % dino.nombre_mayusculas())


func _terminar(resultado: Resultado) -> void:
	match resultado:
		Resultado.VICTORIA:
			estado = Estado.VICTORIA
		Resultado.DERROTA:
			estado = Estado.DERROTA
		Resultado.HUIDA:
			estado = Estado.HUIDA
	combate_terminado.emit(resultado)


static func _primera_mayuscula(texto: String) -> String:
	return texto.left(1).to_upper() + texto.substr(1)
