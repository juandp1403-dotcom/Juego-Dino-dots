class_name PantallaCombate
extends CanvasLayer
## Interfaz del combate estilo GBA (GDD 6.1). Escucha las señales del MotorCombate, las pone
## en una cola y las muestra EN ORDEN (texto letra por letra, barras animadas, parpadeos).
##
## Uso desde un nivel:
##   var pantalla: PantallaCombate = ESCENA.instantiate()
##   add_child(pantalla)
##   var resultado: int = await pantalla.combatir(dino, rivales, opciones)
##   pantalla.queue_free()
##
## Opciones además de las del motor (puede_huir, mensaje_no_huir, modo_ia, nombre_entrenador):
##   "mensajes_primer_turno": Array[String]  textos antes de la primera elección (tutorial)
##   "premios_victoria": Array  pasos tras "¡Ganaste!": String (texto), {"monedas": n}, {"objeto": id}
##   "monedas_derrota": int     monedas que se pierden al perder (GDD 11.3)

signal combate_finalizado(resultado: int)

const COLOR_CIELO: Color = Color("#E6C88A")
const COLOR_SUELO: Color = Color("#D9B26F")
const COLOR_PLATAFORMA: Color = Color("#8C8A3E")
const COLOR_PLATAFORMA_BORDE: Color = Color("#4A5226")
const CENTRO_PLATAFORMA_RIVAL: Vector2 = Vector2(184, 62)
const RADIOS_PLATAFORMA_RIVAL: Vector2 = Vector2(38, 8)
const CENTRO_PLATAFORMA_JUGADOR: Vector2 = Vector2(60, 110)
const RADIOS_PLATAFORMA_JUGADOR: Vector2 = Vector2(46, 9)
const ANCHO_TEXTO_CON_MENU: float = 112.0
const PARPADEOS_GOLPE: int = 3
const SEGUNDOS_PARPADEO: float = 0.07
const DISTANCIA_EMBESTIDA: float = 6.0
const SEGUNDOS_EMBESTIDA: float = 0.08
const SEGUNDOS_DEBILITADO: float = 0.35
const SEGUNDOS_FUNDIDO: float = 0.3
const ACCIONES: PackedStringArray = ["LUCHAR", "MOCHILA", "HUIR"]
enum Accion { LUCHAR, MOCHILA, HUIR }

@onready var fondo: Control = $Fondo
@onready var sprite_rival: SpriteDino = $SpriteRival
@onready var sprite_jugador: SpriteDino = $SpriteJugador
@onready var nombre_rival: Label = $CajaRival/Nombre
@onready var nivel_rival: Label = $CajaRival/Nivel
@onready var barra_rival: BarraPS = $CajaRival/Barra
@onready var quemado_rival: Label = $CajaRival/Quemado
@onready var nombre_jugador: Label = $CajaJugador/Nombre
@onready var nivel_jugador: Label = $CajaJugador/Nivel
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
var _cola: Array[Dictionary] = []
var _opciones: Dictionary = {}
var _ids_mochila: Array[StringName] = []


func _ready() -> void:
	fondo.draw.connect(_dibujar_fondo)
	menu_acciones.configurar(ACCIONES, 2)
	menu_movimientos.seleccion_cambiada.connect(_actualizar_info_movimiento)
	menu_mochila.seleccion_cambiada.connect(_actualizar_descripcion_mochila)
	barra_jugador.valor_mostrado.connect(_al_cambiar_ps_jugador)
	_ocultar_menus()


## Juega el combate completo y devuelve el resultado (MotorCombate.Resultado).
func combatir(dino_jugador: DinoInstancia, rivales: Array[DinoInstancia], opciones: Dictionary = {}, rng: RandomNumberGenerator = null) -> int:
	_opciones = opciones
	if not opciones.has("forcejeo"):
		opciones["forcejeo"] = Catalogo.movimiento_forcejeo()
	motor = MotorCombate.new(dino_jugador, rivales, opciones, rng)
	_conectar_motor()
	_preparar_interfaz()
	await _fundir(0.0)

	motor.iniciar()
	await _procesar_cola()
	for texto: String in opciones.get("mensajes_primer_turno", []):
		await caja_texto.mostrar(texto)

	while not motor.ha_terminado():
		var accion: Dictionary = await _elegir_accion_jugador()
		if accion.is_empty():
			continue
		motor.elegir_accion(accion)
		await _procesar_cola()

	await _mostrar_final()
	await _fundir(1.0)
	combate_finalizado.emit(resultado)
	return resultado


func _conectar_motor() -> void:
	motor.mensaje.connect(func(t: String) -> void: _cola.append({"tipo": "mensaje", "texto": t}))
	motor.ps_cambiado.connect(func(l: int, ps: int, maximo: int) -> void: _cola.append({"tipo": "ps", "lado": l, "ps": ps, "max": maximo}))
	motor.golpe_recibido.connect(func(l: int, _d: int, _a: int, _b: int, _m: int) -> void: _cola.append({"tipo": "golpe", "lado": l}))
	motor.movimiento_usado.connect(func(l: int, _m: Movimiento) -> void: _cola.append({"tipo": "movimiento", "lado": l}))
	motor.estado_cambiado.connect(func(l: int, q: bool) -> void: _cola.append({"tipo": "estado", "lado": l, "quemado": q}))
	motor.dino_debilitado.connect(func(l: int) -> void: _cola.append({"tipo": "debilitado", "lado": l}))
	motor.rival_enviado.connect(func(l: Luchador) -> void: _cola.append({"tipo": "rival", "dino": l.dino}))
	motor.objeto_usado.connect(func(id: StringName) -> void: EstadoJuego.quitar_objeto(id))
	motor.combate_terminado.connect(func(r: int) -> void: resultado = r)


func _preparar_interfaz() -> void:
	_mostrar_dino_rival(motor.rival.dino)
	var dino: DinoInstancia = motor.jugador.dino
	sprite_jugador.mostrar_especie(dino.especie)
	nombre_jugador.text = dino.nombre_mayusculas()
	nivel_jugador.text = "Nv%d" % dino.nivel
	barra_jugador.fijar(dino.ps_actual, dino.ps_max())
	quemado_jugador.visible = false
	caja_texto.limpiar()


func _mostrar_dino_rival(dino: DinoInstancia) -> void:
	sprite_rival.mostrar_especie(dino.especie)
	nombre_rival.text = dino.nombre_mayusculas()
	nivel_rival.text = "Nv%d" % dino.nivel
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
			Accion.MOCHILA:
				var id: StringName = await _elegir_objeto()
				if id != &"":
					return {"tipo": MotorCombate.ACCION_OBJETO, "id": id}
			Accion.HUIR:
				return {"tipo": MotorCombate.ACCION_HUIR}
	return {}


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
		elif not motor.puede_usar_objeto(id):
			await caja_texto.mostrar("No tendrá ningún efecto.")
		else:
			return id
	return &""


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
				var auto: bool = not _cola.is_empty() and _cola[0]["tipo"] in ["movimiento", "golpe", "ps"]
				await caja_texto.mostrar(evento["texto"], 0.0, auto)
			"movimiento":
				await _embestir(evento["lado"])
			"golpe":
				await _parpadear(evento["lado"])
			"ps":
				var barra: BarraPS = barra_jugador if evento["lado"] == MotorCombate.JUGADOR else barra_rival
				await barra.animar_a(evento["ps"], evento["max"])
			"estado":
				var etiqueta: Label = quemado_jugador if evento["lado"] == MotorCombate.JUGADOR else quemado_rival
				etiqueta.visible = evento["quemado"]
			"debilitado":
				await _caer(evento["lado"])
			"rival":
				_mostrar_dino_rival(evento["dino"])
				await _aparecer(sprite_rival)


func _sprite(lado: int) -> SpriteDino:
	return sprite_jugador if lado == MotorCombate.JUGADOR else sprite_rival


func _embestir(lado: int) -> void:
	var sprite: SpriteDino = _sprite(lado)
	var origen: Vector2 = sprite.position
	var direccion: float = 1.0 if lado == MotorCombate.JUGADOR else -1.0
	var tween: Tween = create_tween()
	tween.tween_property(sprite, "position:x", origen.x + DISTANCIA_EMBESTIDA * direccion, SEGUNDOS_EMBESTIDA)
	tween.tween_property(sprite, "position:x", origen.x, SEGUNDOS_EMBESTIDA)
	await tween.finished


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


func _aparecer(sprite: SpriteDino) -> void:
	sprite.modulate.a = 0.0
	sprite.visible = true
	var tween: Tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 1.0, SEGUNDOS_DEBILITADO)
	await tween.finished


func _al_cambiar_ps_jugador(ps: int) -> void:
	ps_jugador.text = "%d/%d" % [ps, barra_jugador.maximo]


# --- Final ---

func _mostrar_final() -> void:
	match resultado:
		MotorCombate.Resultado.VICTORIA:
			for paso: Variant in _opciones.get("premios_victoria", [{"monedas": Balance.MONEDAS_VICTORIA}]):
				if paso is String:
					await caja_texto.mostrar(paso)
				elif paso is Dictionary and paso.has("monedas"):
					EstadoJuego.sumar_monedas(int(paso["monedas"]))
					await caja_texto.mostrar("¡Recibiste %d monedas!" % int(paso["monedas"]))
				elif paso is Dictionary and paso.has("objeto"):
					var id: StringName = StringName(paso["objeto"])
					EstadoJuego.agregar_objeto(id)
					await caja_texto.mostrar("¡Recibiste una %s!" % Objetos.nombre(id).to_upper())
		MotorCombate.Resultado.DERROTA:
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
	fondo.draw_rect(Rect2(0, 0, 240, 80), COLOR_CIELO)
	fondo.draw_rect(Rect2(0, 80, 240, 80), COLOR_SUELO)
	_elipse(CENTRO_PLATAFORMA_RIVAL, RADIOS_PLATAFORMA_RIVAL)
	_elipse(CENTRO_PLATAFORMA_JUGADOR, RADIOS_PLATAFORMA_JUGADOR)


func _elipse(centro: Vector2, radios: Vector2) -> void:
	var borde: PackedVector2Array = []
	var interior: PackedVector2Array = []
	for i: int in 32:
		var angulo: float = TAU * i / 32.0
		borde.append(centro + Vector2(cos(angulo) * radios.x, sin(angulo) * radios.y))
		interior.append(centro + Vector2(cos(angulo) * (radios.x - 2.0), sin(angulo) * (radios.y - 2.0)))
	fondo.draw_colored_polygon(borde, COLOR_PLATAFORMA_BORDE)
	fondo.draw_colored_polygon(interior, COLOR_PLATAFORMA)
