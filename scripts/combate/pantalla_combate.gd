class_name PantallaCombate
extends CanvasLayer
## Interfaz del combate estilo GBA (GDD 6.1). Escucha las señales del MotorCombate, las pone
## en una cola y las muestra EN ORDEN (texto letra por letra, barras animadas, parpadeos).
##
## Uso desde un nivel:
##   var pantalla: PantallaCombate = ESCENA.instantiate()
##   add_child(pantalla)
##   var resultado: int = await pantalla.combatir(EstadoJuego.equipo, rivales, opciones)
##   pantalla.queue_free()
##
## Acciones (GDD 10.1): LUCHAR, DINOS (cambiar de dino, gasta el turno) y MOCHILA (objeto
## sobre cualquier dino del equipo). No hay HUIR. Si el dino del jugador se debilita y le
## quedan otros, la pantalla del equipo se abre sin poder cancelar (cambio obligado).
##
## Opciones además de las del motor (modo_ia, nombre_entrenador, textos_entre_dinos):
##   "mensajes_primer_turno": Array[String]  textos antes de la primera elección (tutorial)
##   "premios_victoria": Array  pasos tras "¡Ganaste!": String (texto), {"monedas": n}, {"objeto": id}
##   "quien": String            nombre que se ve delante de lo que dice el entrenador ("Alfi: …")
##   "textos_derrota": Array    lo que dice el entrenador si el jugador pierde
##   "monedas_derrota": int     monedas que se pierden al perder (GDD 11.3)
##   "escenario": String        fondo del combate (si no es el de la escena actual)
##   "retrato_entrenador": Texture2D  el entrenador aparece con él cuando habla entre dinos
##                                    y al perder (como en Rojo Fuego)

signal combate_finalizado(resultado: int)

const FONDO_COMBATE: Texture2D = preload("res://assets/sprites/ui/combate_fondo.png")
## Fondo propio de cada escenario (por el nombre de su escena); sin él, se usa FONDO_COMBATE.
const RUTA_FONDO_ESCENARIO: String = "res://assets/sprites/ui/combate_%s.png"
## Las plataformas ya van pintadas en el fondo: generar_ui.py lee estas medidas.
const CENTRO_PLATAFORMA_RIVAL: Vector2 = Vector2(186, 72)
const RADIOS_PLATAFORMA_RIVAL: Vector2 = Vector2(46, 10)
const CENTRO_PLATAFORMA_JUGADOR: Vector2 = Vector2(58, 109)
const RADIOS_PLATAFORMA_JUGADOR: Vector2 = Vector2(52, 11)
const ANCHO_TEXTO_CON_MENU: float = 112.0
const PARPADEOS_GOLPE: int = 3
const SEGUNDOS_PARPADEO: float = 0.07
const DISTANCIA_EMBESTIDA: float = 6.0
const SEGUNDOS_EMBESTIDA: float = 0.08
const SEGUNDOS_DEBILITADO: float = 0.35
const SEGUNDOS_FUNDIDO: float = 0.3
const ACCIONES: PackedStringArray = ["LUCHAR", "DINOS", "MOCHILA"]
enum Accion { LUCHAR, DINOS, MOCHILA }
const OPCIONES_DINO_COMBATE: PackedStringArray = ["CAMBIAR", "DATOS", "VOLVER"]
const TEXTO_ELEGIR_DINO: String = "Elige un dino."
const TEXTO_CAMBIO_OBLIGADO: String = "¿Qué dino enviarás a luchar?"
const TEXTO_ELEGIR_OBJETIVO: String = "¿En qué dino usarás %s?"
const TEXTO_YA_LUCHA: String = "¡%s ya está luchando!"
const TEXTO_SIN_FUERZAS: String = "¡%s no tiene fuerzas para luchar!"
const TEXTO_SIN_EFECTO: String = "No tendrá ningún efecto."
const POSICION_PUNTOS_RIVAL: Vector2 = Vector2(12, 41)
const Y_RETRATO: float = 4.0
const POSICION_PUNTOS_JUGADOR: Vector2 = Vector2(158, 101)
const FIN_TEXTO_FALLO: String = "falló!"
const RUTA_GOLPE: String = "res://assets/sprites/ui/golpe_%s.png"
## Cómo saltan las piezas de cada tipo de ataque: [velocidad, gravedad, giro por segundo].
const PIEZAS_GOLPE: Dictionary[String, Array] = {
	"normal": [60.0, Vector2.ZERO, 0.0],
	"fuego": [38.0, Vector2(0, -90), 0.0],
	"agua": [70.0, Vector2(0, 190), 0.0],
	"planta": [62.0, Vector2(0, 40), 400.0],
	"tierra": [80.0, Vector2(0, 230), 250.0],
}
const SEGUNDOS_RETRATO: float = 0.3
## Un golpe que quita esta parte de los PS suena más fuerte.
const PARTE_GOLPE_FUERTE: float = 0.35

@onready var fondo: Control = $Fondo
@onready var sprite_rival: SpriteDino = $SpriteRival
@onready var sprite_jugador: SpriteDino = $SpriteJugador
@onready var nombre_rival: Label = $CajaRival/Nombre
@onready var barra_rival: BarraPS = $CajaRival/Barra
@onready var quemado_rival: Label = $CajaRival/Quemado
@onready var nombre_jugador: Label = $CajaJugador/Nombre
@onready var barra_jugador: BarraPS = $CajaJugador/Barra
@onready var ps_jugador: Label = $CajaJugador/PS
@onready var quemado_jugador: Label = $CajaJugador/Quemado
@onready var caja_texto: CajaTexto = $CajaTexto
@onready var panel_acciones: Panel = $PanelAcciones
@onready var menu_acciones: MenuOpciones = $PanelAcciones/Menu
@onready var panel_movimientos: Panel = $PanelMovimientos
@onready var menu_movimientos: MenuOpciones = $PanelMovimientos/Menu
@onready var panel_info: Panel = $PanelInfoMovimiento
@onready var info_pa: Label = $PanelInfoMovimiento/PA
@onready var info_tipo: Label = $PanelInfoMovimiento/Tipo
@onready var panel_mochila: Panel = $PanelMochila
@onready var menu_mochila: MenuOpciones = $PanelMochila/Menu
@onready var desc_mochila: Label = $PanelMochila/Descripcion
@onready var fundido: ColorRect = $Fundido

var motor: MotorCombate
var resultado: int = -1
## Para las pruebas: la pantalla del equipo abierta (o null).
var pantalla_equipo: PantallaEquipo = null
var puntos_rival: PuntosEquipo
var puntos_jugador: PuntosEquipo
var retrato: TextureRect
var _cola: Array[Dictionary] = []
var _opciones: Dictionary = {}
## Último ataque usado (si acertó) y su tipo, en minúsculas.
var _movimiento: StringName = &""
var _ataque: String = "normal"
var _animacion: AnimacionAtaque
var _ids_mochila: Array[StringName] = []

## El dibujo no conserva la textura: se guarda aquí.
var _textura_fondo: Texture2D


func _ready() -> void:
	fondo.draw.connect(_dibujar_fondo)
	menu_acciones.configurar(ACCIONES, 2)
	menu_movimientos.seleccion_cambiada.connect(_actualizar_info_movimiento)
	menu_mochila.seleccion_cambiada.connect(_actualizar_descripcion_mochila)
	barra_jugador.valor_mostrado.connect(_al_cambiar_ps_jugador)
	puntos_rival = PuntosEquipo.new()
	puntos_rival.position = POSICION_PUNTOS_RIVAL
	add_child(puntos_rival)
	puntos_jugador = PuntosEquipo.new()
	puntos_jugador.position = POSICION_PUNTOS_JUGADOR
	add_child(puntos_jugador)
	retrato = TextureRect.new()
	retrato.visible = false
	add_child(retrato)
	_animacion = AnimacionAtaque.new()
	add_child(_animacion)
	# Detrás de los recuadros: el de PS del jugador tapa las piernas.
	move_child(retrato, sprite_rival.get_index() + 1)
	move_child(_animacion, $CajaRival.get_index())   # delante de los dinos y detrás de los recuadros
	# El texto, los menús y el fundido van por encima de los puntos.
	for nodo: Node in [caja_texto, panel_acciones, panel_movimientos, panel_info, panel_mochila, fundido]:
		move_child(nodo, -1)
	_ocultar_menus()


## Juega el combate completo y devuelve el resultado (MotorCombate.Resultado).
## `equipo`: los dinos del jugador en orden (sale el primero que pueda luchar).
func combatir(equipo: Array[DinoInstancia], rivales: Array[DinoInstancia], opciones: Dictionary = {}, rng: RandomNumberGenerator = null) -> int:
	_opciones = opciones
	if not opciones.has("forcejeo"):
		opciones["forcejeo"] = Catalogo.movimiento_forcejeo()
	var musica_anterior: StringName = Sonido.musica_actual
	var ambiente_anterior: StringName = Sonido.ambiente_actual
	Sonido.musica(&"combate")
	Sonido.ambiente(&"")   # sin pájaros ni viento
	motor = MotorCombate.new(equipo, rivales, opciones, rng)
	_conectar_motor()
	_preparar_interfaz()
	await _presentar_rival()

	motor.iniciar()
	# Primero sale el dino del jugador y luego el del rival, cada uno con su texto.
	_cola.insert(1, {"tipo": "enviado", "luchador": motor.jugador, "ps": -1})
	_cola.append({"tipo": "rival", "dino": motor.rival.dino})
	await _procesar_cola()
	for texto: String in opciones.get("mensajes_primer_turno", []):
		await caja_texto.mostrar(texto)

	while not motor.ha_terminado():
		if motor.esperando_cambio_obligado():
			var indice: int = await _elegir_dino(true)
			motor.elegir_cambio_obligado(indice)
			await _procesar_cola()
			continue
		var accion: Dictionary = await _elegir_accion_jugador()
		if accion.is_empty():
			continue
		motor.elegir_accion(accion)
		await _procesar_cola()

	if resultado == MotorCombate.Resultado.VICTORIA:
		EstadoJuego.ultimo_rival = _nombre_rival()
	await _mostrar_final()
	await _fundir(1.0)
	Sonido.callar_gritos()
	Sonido.musica(musica_anterior)
	Sonido.ambiente(ambiente_anterior)
	combate_finalizado.emit(resultado)
	return resultado


func _conectar_motor() -> void:
	motor.mensaje.connect(func(t: String) -> void: _cola.append({"tipo": "mensaje", "texto": t}))
	motor.ps_cambiado.connect(func(l: int, ps: int, maximo: int) -> void: _cola.append({"tipo": "ps", "lado": l, "ps": ps, "max": maximo}))
	motor.golpe_recibido.connect(func(l: int, d: int, _a: int, _b: int, m: int) -> void: _cola.append({"tipo": "golpe", "lado": l, "fuerte": d >= m * PARTE_GOLPE_FUERTE}))
	motor.movimiento_usado.connect(func(l: int, m: Movimiento) -> void: _cola.append({"tipo": "movimiento", "lado": l, "id": m.id, "ataque": m.tipo}))
	motor.estado_cambiado.connect(func(l: int, q: bool) -> void: _cola.append({"tipo": "estado", "lado": l, "quemado": q}))
	motor.dino_debilitado.connect(func(l: int) -> void: _cola.append({"tipo": "debilitado", "lado": l}))
	motor.rival_enviado.connect(func(l: Luchador) -> void: _cola.append({"tipo": "rival", "dino": l.dino}))
	motor.jugador_retirado.connect(func(_l: Luchador) -> void: _cola.append({"tipo": "retirada"}))
	motor.jugador_enviado.connect(func(l: Luchador) -> void: _cola.append({"tipo": "enviado", "luchador": l, "ps": l.dino.ps_actual}))
	motor.entrenador_habla.connect(func(t: Array) -> void: _cola.append({"tipo": "entrenador", "textos": t}))
	motor.objeto_usado.connect(func(id: StringName) -> void:
		EstadoJuego.quitar_objeto(id)
		_cola.append({"tipo": "objeto"}))
	motor.combate_terminado.connect(func(r: int) -> void: resultado = r)


## El campo empieza vacío: cada recuadro aparece con su dino.
func _preparar_interfaz() -> void:
	for nodo: Control in [sprite_rival, $CajaRival, puntos_rival, sprite_jugador, $CajaJugador, puntos_jugador]:
		nodo.visible = false
	caja_texto.limpiar()


func _presentar_rival() -> void:
	caja_texto.visible = false
	var presentacion: PresentacionRival = PresentacionRival.new()
	add_child(presentacion)
	move_child(fundido, -1)
	await _fundir(0.0)
	await presentacion.mostrar(_nombre_rival(), _opciones.get("retrato_entrenador", motor.rival.dino.especie.sprite_frente))
	presentacion.queue_free()
	caja_texto.visible = true


## El entrenador, o el dino si lucha solo.
func _nombre_rival() -> String:
	return _opciones.get("nombre_entrenador", motor.rival.dino.especie.nombre)


## `ps` es el de cuando el dino salió (el turno ya está resuelto al reproducirse).
func _mostrar_dino_jugador(luchador: Luchador, ps: int = -1) -> void:
	var dino: DinoInstancia = luchador.dino
	sprite_jugador.mostrar_especie(dino.especie)
	$CajaJugador.visible = true
	puntos_jugador.visible = true
	nombre_jugador.text = dino.nombre_mayusculas()
	barra_jugador.fijar(dino.ps_actual if ps < 0 else ps, dino.ps_max())
	quemado_jugador.visible = luchador.esta_quemado()


func _actualizar_puntos() -> void:
	puntos_rival.fijar(motor.estado_equipo_rival())
	puntos_jugador.fijar(motor.estado_equipo_jugador())


func _mostrar_dino_rival(dino: DinoInstancia) -> void:
	sprite_rival.mostrar_especie(dino.especie)
	$CajaRival.visible = true
	puntos_rival.visible = true
	nombre_rival.text = dino.nombre_mayusculas()
	barra_rival.fijar(dino.ps_actual, dino.ps_max())
	quemado_rival.visible = false


# --- Elección del jugador ---

func _elegir_accion_jugador() -> Dictionary:
	if motor.jugador_debe_recargar():
		return {"tipo": MotorCombate.ACCION_RECARGAR}
	while true:
		caja_texto.fijar("¿Qué hará %s?" % motor.jugador.etiqueta, ANCHO_TEXTO_CON_MENU)
		panel_acciones.visible = true
		var eleccion: int = await menu_acciones.elegir()
		panel_acciones.visible = false
		match eleccion:
			Accion.LUCHAR:
				if motor.debe_usar_forcejeo(motor.jugador):
					return {"tipo": MotorCombate.ACCION_FORCEJEO}
				var indice: int = await _elegir_movimiento()
				if indice >= 0:
					return {"tipo": MotorCombate.ACCION_MOVIMIENTO, "indice": indice}
			Accion.DINOS:
				var indice_dino: int = await _elegir_dino(false)
				if indice_dino >= 0:
					return {"tipo": MotorCombate.ACCION_CAMBIO, "indice": indice_dino}
			Accion.MOCHILA:
				var id: StringName = await _elegir_objeto()
				if id != &"":
					var objetivo: Vector2i = await _elegir_objetivo(id)
					if objetivo.x >= 0:
						return {"tipo": MotorCombate.ACCION_OBJETO, "id": id, "objetivo": objetivo.x, "ataque": objetivo.y}
	return {}


func _dinos_del_equipo() -> Array[DinoInstancia]:
	var lista: Array[DinoInstancia] = []
	for luchador: Luchador in motor.equipo:
		lista.append(luchador.dino)
	return lista


func _abrir_pantalla_equipo() -> PantallaEquipo:
	pantalla_equipo = PantallaEquipo.new()
	add_child(pantalla_equipo)
	move_child(fundido, -1)
	pantalla_equipo.configurar(_dinos_del_equipo(), motor.indice_activo)
	return pantalla_equipo


func _cerrar_pantalla_equipo() -> void:
	pantalla_equipo.queue_free()
	pantalla_equipo = null


## DINOS (GDD 6.2 y 10.1.1): devuelve el índice del dino que entra o -1 si se cancela.
## En el cambio obligado no se puede cancelar.
func _elegir_dino(obligado: bool) -> int:
	var pantalla: PantallaEquipo = _abrir_pantalla_equipo()
	var elegido: int = -1
	while elegido < 0:
		var indice: int = await pantalla.elegir(TEXTO_CAMBIO_OBLIGADO if obligado else TEXTO_ELEGIR_DINO, not obligado)
		if indice < 0:
			break
		var opcion: int = await pantalla.elegir_opcion(OPCIONES_DINO_COMBATE)
		match opcion:
			0:
				var dino: DinoInstancia = motor.equipo[indice].dino
				if indice == motor.indice_activo:
					await pantalla.avisar(TEXTO_YA_LUCHA % dino.nombre_mayusculas())
				elif dino.esta_debilitado():
					await pantalla.avisar(TEXTO_SIN_FUERZAS % dino.nombre_mayusculas())
				else:
					elegido = indice
			1:
				await pantalla.ver_datos(indice)
	_cerrar_pantalla_equipo()
	return elegido


## Tras elegir un objeto: en qué dino del equipo (x; -1 si se cancela) y, si restaura PA, en
## cuál de sus ataques (y).
func _elegir_objetivo(id: StringName) -> Vector2i:
	var pantalla: PantallaEquipo = _abrir_pantalla_equipo()
	var elegido: Vector2i = Vector2i(-1, 0)
	while elegido.x < 0:
		var indice: int = await pantalla.elegir(TEXTO_ELEGIR_OBJETIVO % Objetos.nombre(id))
		if indice < 0:
			break
		if motor.puede_usar_objeto(id, indice):
			var ataque: int = await pantalla.elegir_ataque(indice) if Objetos.restaura_pa(id) else 0
			if ataque >= 0:
				elegido = Vector2i(indice, ataque)
		else:
			await pantalla.avisar(TEXTO_SIN_EFECTO)
	_cerrar_pantalla_equipo()
	return elegido


func _elegir_movimiento() -> int:
	var movs: Array[Movimiento] = motor.jugador.dino.movimientos()
	var nombres: PackedStringArray = []
	var habilitados: Array[bool] = []
	for i: int in movs.size():
		nombres.append(movs[i].nombre)
		habilitados.append(motor.movimiento_seleccionable(motor.jugador, i))
	menu_movimientos.configurar(nombres, 1, habilitados)
	while true:
		caja_texto.limpiar()
		panel_movimientos.visible = true
		panel_info.visible = true
		var indice: int = await menu_movimientos.elegir()
		panel_movimientos.visible = false
		panel_info.visible = false
		if indice < 0:
			return -1
		if motor.movimiento_seleccionable(motor.jugador, indice):
			return indice
		if movs[indice].id == motor.jugador.bloqueado:
			await caja_texto.mostrar("¡No puedes usar %s dos turnos seguidos!" % movs[indice].nombre.to_upper())
		else:
			await caja_texto.mostrar("¡No quedan PA para este movimiento!")
	return -1


func _actualizar_info_movimiento(indice: int) -> void:
	var dino: DinoInstancia = motor.jugador.dino
	var mov: Movimiento = dino.movimientos()[indice]
	info_pa.text = "PA %d/%d" % [dino.pa_actuales[indice], mov.pa_max]
	info_tipo.text = "Tipo/%s" % mov.tipo


func _elegir_objeto() -> StringName:
	_ids_mochila.clear()
	var nombres: PackedStringArray = []
	for id: StringName in Objetos.ORDEN:
		_ids_mochila.append(id)
		nombres.append("%s ×%d" % [Objetos.nombre(id), EstadoJuego.cantidad_objeto(id)])
	nombres.append("Volver")
	menu_mochila.configurar(nombres, 1)
	while true:
		caja_texto.limpiar()
		panel_mochila.visible = true
		var indice: int = await menu_mochila.elegir()
		panel_mochila.visible = false
		if indice < 0 or indice >= _ids_mochila.size():
			return &""
		var id: StringName = _ids_mochila[indice]
		if EstadoJuego.cantidad_objeto(id) <= 0:
			await caja_texto.mostrar("No te queda ninguna %s." % Objetos.nombre(id))
		elif not _alguien_puede_usar(id):
			await caja_texto.mostrar(TEXTO_SIN_EFECTO)
		else:
			return id
	return &""


func _alguien_puede_usar(id: StringName) -> bool:
	for i: int in motor.equipo.size():
		if motor.puede_usar_objeto(id, i):
			return true
	return false


func _actualizar_descripcion_mochila(indice: int) -> void:
	desc_mochila.text = Objetos.descripcion(_ids_mochila[indice]) if indice < _ids_mochila.size() else "Volver al combate."


func _ocultar_menus() -> void:
	panel_acciones.visible = false
	panel_movimientos.visible = false
	panel_info.visible = false
	panel_mochila.visible = false


# --- Reproducción de eventos ---

func _procesar_cola() -> void:
	while not _cola.is_empty():
		var evento: Dictionary = _cola.pop_front()
		match evento["tipo"]:
			"mensaje":
				var auto: bool = not _cola.is_empty() and _cola[0]["tipo"] in ["movimiento", "golpe", "ps", "retirada", "enviado"]
				if not _cola.is_empty() and _cola[0]["tipo"] in ["enviado", "rival"]:
					# "¡Adelante, X!": el dino y su recuadro aparecen junto con el texto.
					var aparicion: Tween = _sacar_dino(_cola.pop_front())
					await caja_texto.mostrar(evento["texto"], 0.0, auto)
					if aparicion.is_running():
						await aparicion.finished
				else:
					await caja_texto.mostrar(evento["texto"], 0.0, auto)
			"objeto":
				Sonido.efecto(&"curar")
			"movimiento":
				_ataque = String(evento["ataque"]).to_lower()
				_movimiento = evento["id"]
				if not _cola.is_empty() and String(_cola[0].get("texto", "")).ends_with(FIN_TEXTO_FALLO):
					_movimiento = &""
					Sonido.efecto(&"ataque_fallo")
					await _embestir(evento["lado"])
				elif _movimiento not in AnimacionAtaque.POR_GOLPE:
					await _animar_ataque(evento["lado"])
			"golpe":
				if _movimiento in AnimacionAtaque.POR_GOLPE:
					await _animar_ataque(_otro(evento["lado"]))
				Sonido.efecto(&"golpe_fuerte" if evento["fuerte"] else &"golpe")
				_salpicar(_sprite(evento["lado"]), 14 if evento["fuerte"] else 8)
				await _parpadear(evento["lado"])
			"ps":
				var barra: BarraPS = barra_jugador if evento["lado"] == MotorCombate.JUGADOR else barra_rival
				await barra.animar_a(evento["ps"], evento["max"])
			"estado":
				var etiqueta: Label = quemado_jugador if evento["lado"] == MotorCombate.JUGADOR else quemado_rival
				etiqueta.visible = evento["quemado"]
				if evento["quemado"]:
					Sonido.efecto(&"quemado")
			"debilitado":
				_gritar(_sprite(evento["lado"]), true)
				await _caer(evento["lado"])
				_actualizar_puntos()
			"retirada":
				await _retirar(sprite_jugador)
			"enviado", "rival":
				await _sacar_dino(evento).finished
			"entrenador":
				await _hablar_entrenador(evento["textos"])


func _sprite(lado: int) -> SpriteDino:
	return sprite_jugador if lado == MotorCombate.JUGADOR else sprite_rival


func _gritar(sprite: SpriteDino, herido: bool = false) -> void:
	Sonido.grito(sprite.especie.id, herido)


func _otro(lado: int) -> int:
	return MotorCombate.RIVAL if lado == MotorCombate.JUGADOR else MotorCombate.JUGADOR


func _animar_ataque(lado: int) -> void:
	await _animacion.animar(_movimiento, _sprite(lado), _sprite(_otro(lado)))


func _embestir(lado: int) -> void:
	var sprite: SpriteDino = _sprite(lado)
	var origen: Vector2 = sprite.position
	var direccion: float = 1.0 if lado == MotorCombate.JUGADOR else -1.0
	var tween: Tween = create_tween()
	tween.tween_property(sprite, "position:x", origen.x + DISTANCIA_EMBESTIDA * direccion, SEGUNDOS_EMBESTIDA)
	tween.tween_property(sprite, "position:x", origen.x, SEGUNDOS_EMBESTIDA)
	await tween.finished


## Llamas, gotas, hojas, rocas o chispas que saltan del dino golpeado.
func _salpicar(sprite: SpriteDino, cuantas: int) -> void:
	var piezas: CPUParticles2D = CPUParticles2D.new()
	piezas.texture = load(RUTA_GOLPE % _ataque)
	piezas.one_shot = true
	piezas.explosiveness = 0.85
	piezas.amount = cuantas
	piezas.lifetime = 0.6
	piezas.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	piezas.emission_sphere_radius = 14.0
	piezas.direction = Vector2.UP
	piezas.spread = 180.0
	piezas.initial_velocity_min = PIEZAS_GOLPE[_ataque][0] * 0.5
	piezas.initial_velocity_max = PIEZAS_GOLPE[_ataque][0]
	piezas.gravity = PIEZAS_GOLPE[_ataque][1]
	piezas.angular_velocity_max = PIEZAS_GOLPE[_ataque][2]
	piezas.position = sprite.position + Vector2(sprite.size.x / 2.0, sprite.size.y - 30.0)
	add_child(piezas)
	move_child(piezas, $CajaRival.get_index())   # delante de los dinos y detrás de los recuadros
	piezas.finished.connect(piezas.queue_free)


func _parpadear(lado: int) -> void:
	var sprite: SpriteDino = _sprite(lado)
	for i: int in PARPADEOS_GOLPE:
		sprite.visible = false
		await get_tree().create_timer(SEGUNDOS_PARPADEO).timeout
		sprite.visible = true
		await get_tree().create_timer(SEGUNDOS_PARPADEO).timeout


func _caer(lado: int) -> void:
	var sprite: SpriteDino = _sprite(lado)
	var origen: Vector2 = sprite.position
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(sprite, "position:y", origen.y + sprite.size.y * 0.5, SEGUNDOS_DEBILITADO)
	tween.tween_property(sprite, "modulate:a", 0.0, SEGUNDOS_DEBILITADO)
	await tween.finished
	sprite.visible = false
	sprite.position = origen


func _retirar(sprite: SpriteDino) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, SEGUNDOS_DEBILITADO)
	await tween.finished
	sprite.visible = false
	sprite.modulate.a = 1.0


## El entrenador rival aparece (con su retrato, si lo hay) y dice sus textos.
func _hablar_entrenador(textos: Array) -> void:
	await _mostrar_retrato(true)
	for texto: Variant in textos:
		await _decir_entrenador(String(texto))
	await _mostrar_retrato(false)


func _decir_entrenador(texto: String) -> void:
	await caja_texto.mostrar(texto, 0.0, false, true, _opciones.get("quien", ""))


func _mostrar_retrato(visible_: bool) -> void:
	var textura: Texture2D = _opciones.get("retrato_entrenador", null)
	if textura == null:
		return
	retrato.texture = textura
	retrato.size = textura.get_size()
	retrato.position.y = Y_RETRATO
	var x_fuera: float = 240.0
	var x_dentro: float = roundf(sprite_rival.position.x + (sprite_rival.size.x - retrato.size.x) / 2.0)
	retrato.position.x = x_fuera if visible_ else x_dentro
	retrato.visible = true
	var tween: Tween = create_tween()
	tween.tween_property(retrato, "position:x", x_dentro if visible_ else x_fuera, SEGUNDOS_RETRATO)
	await tween.finished
	retrato.visible = visible_


## Un dino entra al campo (evento "enviado" o "rival"). Devuelve su aparición, para esperarla.
func _sacar_dino(evento: Dictionary) -> Tween:
	var sprite: SpriteDino = sprite_rival if evento["tipo"] == "rival" else sprite_jugador
	if sprite == sprite_rival:
		_mostrar_dino_rival(evento["dino"])
	else:
		_mostrar_dino_jugador(evento["luchador"], evento["ps"])
	_actualizar_puntos()
	_gritar(sprite)
	sprite.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 1.0, SEGUNDOS_DEBILITADO)
	return tween


func _al_cambiar_ps_jugador(ps: int) -> void:
	ps_jugador.text = "%d/%d" % [ps, barra_jugador.maximo]


# --- Final ---

func _mostrar_final() -> void:
	match resultado:
		MotorCombate.Resultado.VICTORIA:
			Sonido.musica(&"victoria")
			# Como en Rojo Fuego, el entrenador vencido aparece para hablar.
			if not sprite_rival.visible:
				await _mostrar_retrato(true)
			for paso: Variant in _opciones.get("premios_victoria", [{"monedas": Balance.MONEDAS_VICTORIA}]):
				if paso is String:
					await _decir_entrenador(paso)
				elif paso is Dictionary and paso.has("monedas"):
					EstadoJuego.sumar_monedas(int(paso["monedas"]))
					Sonido.efecto(&"monedas")
					await caja_texto.mostrar("¡Recibiste %d monedas!" % int(paso["monedas"]))
				elif paso is Dictionary and paso.has("objeto"):
					var id: StringName = StringName(paso["objeto"])
					EstadoJuego.agregar_objeto(id)
					Sonido.efecto(&"objeto")
					await caja_texto.mostrar("¡Recibiste una %s!" % Objetos.nombre(id).to_upper())
		MotorCombate.Resultado.DERROTA:
			Sonido.musica(&"")
			Sonido.efecto(&"derrota")
			var textos: Array = _opciones.get("textos_derrota", [])
			if not textos.is_empty():
				if sprite_rival.visible:
					await _retirar(sprite_rival)
				await _hablar_entrenador(textos)
			var perdidas: int = mini(int(_opciones.get("monedas_derrota", Balance.MONEDAS_DERROTA)), EstadoJuego.monedas)
			if perdidas > 0:
				EstadoJuego.restar_monedas(perdidas)
				await caja_texto.mostrar("Perdiste %d monedas…" % perdidas)


func _fundir(opacidad: float) -> void:
	if opacidad <= 0.0:
		fundido.color.a = 1.0
	var tween: Tween = create_tween()
	tween.tween_property(fundido, "color:a", opacidad, SEGUNDOS_FUNDIDO)
	await tween.finished


func _dibujar_fondo() -> void:
	var ruta: String = RUTA_FONDO_ESCENARIO % _opciones.get("escenario", EstadoJuego.escena_actual.get_file().get_basename())
	_textura_fondo = load(ruta) if ResourceLoader.exists(ruta) else FONDO_COMBATE
	fondo.draw_texture(_textura_fondo, Vector2.ZERO)
