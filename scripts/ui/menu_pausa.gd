class_name MenuPausa
extends CanvasLayer
## Menú de pausa (GDD 12.7): DINOS · MOCHILA · GUARDAR · SALIR (al título).
## Se abre con `menu` y se cierra con `cancelar` o `menu`.
## Uso:  var menu: MenuPausa = ESCENA.instantiate(); add_child(menu); await menu.abrir()

## Hasta el Hito 9 la pantalla de título es la pantalla de arranque.
const ESCENA_TITULO: String = "res://scenes/arranque.tscn"

enum Opcion { DINOS, MOCHILA, GUARDAR, SALIR, CERRAR }
const OPCIONES: PackedStringArray = ["DINOS", "MOCHILA", "GUARDAR", "SALIR", "CERRAR"]
const AYUDAS: PackedStringArray = [
	"Mira los datos y los ataques de tu dino.",
	"Revisa tus objetos y úsalos.",
	"Guarda tu avance.",
	"Vuelve a la pantalla de inicio.",
	"Cierra este menú y sigue jugando.",
]
const SI_NO: PackedStringArray = ["SÍ", "NO"]
## Cuadros en que se ignora `menu` tras abrir (la misma pulsación lo abrió).
const CUADROS_DE_GRACIA: int = 1

var _panel: Panel
var _menu: MenuOpciones
var _ayuda: Label
var _caja_ayuda: Panel
var _cuadro_apertura: int = 0
var _menu_activo: MenuOpciones = null


func _ready() -> void:
	layer = 15
	_panel = _crear_panel(self, Rect2(160, 2, 78, OPCIONES.size() * 13 + 10))
	_menu = MenuOpciones.new()
	_menu.position = Vector2(6, 5)
	_menu.ancho_columna = 66.0
	_panel.add_child(_menu)
	_menu.configurar(OPCIONES, 1)
	_menu.seleccion_cambiada.connect(func(i: int) -> void: _ayuda.text = AYUDAS[i])
	_caja_ayuda = _crear_panel(self, Rect2(0, 124, 240, 36))
	_ayuda = _crear_etiqueta(_caja_ayuda, "", Vector2(8, 6))
	_ayuda.size = Vector2(224, 26)
	_ayuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## Muestra el menú hasta que el jugador lo cierra.
func abrir() -> void:
	_cuadro_apertura = Engine.get_process_frames()
	while true:
		_menu_activo = _menu
		var eleccion: int = await _menu.elegir()
		_menu_activo = null
		match eleccion:
			Opcion.DINOS:
				await _ver_dinos()
			Opcion.MOCHILA:
				await _ver_mochila()
			Opcion.GUARDAR:
				await _guardar()
			Opcion.SALIR:
				if await _salir_al_titulo():
					return
			_:
				return


func _process(_delta: float) -> void:
	# `menu` cierra el menú principal igual que `cancelar`.
	if _menu_activo == _menu and Input.is_action_just_pressed(&"menu") \
			and Engine.get_process_frames() > _cuadro_apertura + CUADROS_DE_GRACIA:
		_menu.cancelar()


# ------------------------------------------------------------------ DINOS

func _ver_dinos() -> void:
	if EstadoJuego.equipo.is_empty():
		await Dialogo.decir("Todavía no tienes ningún dino.")
		return
	var dino: DinoInstancia = EstadoJuego.dino_principal()
	var hoja: Panel = _crear_panel(self, Rect2(0, 0, 240, 160))
	var sprite: SpriteDino = SpriteDino.new()
	sprite.position = Vector2(170, 8)
	sprite.size = Vector2(62, 56)
	hoja.add_child(sprite)
	sprite.mostrar_especie(dino.especie)
	_crear_etiqueta(hoja, "%s  Nv%d" % [dino.nombre_mayusculas(), dino.nivel], Vector2(8, 5))
	_crear_etiqueta(hoja, "Tipo: %s" % dino.tipo(), Vector2(8, 18))
	_crear_etiqueta(hoja, "PS %d/%d" % [dino.ps_actual, dino.ps_max()], Vector2(8, 31))
	var barra: BarraPS = BarraPS.new()
	barra.position = Vector2(70, 35)
	barra.size = Vector2(90, 5)
	hoja.add_child(barra)
	barra.fijar(dino.ps_actual, dino.ps_max())
	var columnas: Array[String] = ["atq", "def", "atqe", "defe", "vel"]
	for i: int in columnas.size():
		var stat: String = columnas[i]
		var texto: String = "%s %d" % [DinoEspecie.NOMBRES_STATS[stat], dino.stats.get(stat, 0)]
		_crear_etiqueta(hoja, texto, Vector2(8 + (i % 3) * 54, 46 + (i / 3) * 12))
	_crear_etiqueta(hoja, "Ataques", Vector2(8, 72))
	var movimientos: Array[Movimiento] = dino.movimientos()
	for i: int in movimientos.size():
		var mov: Movimiento = movimientos[i]
		var y: float = 85 + i * 12
		_crear_etiqueta(hoja, "· " + mov.nombre, Vector2(8, y))
		_crear_etiqueta(hoja, mov.tipo, Vector2(126, y))
		var pa: String = "PA --" if mov.pa_max <= 0 else "PA %d/%d" % [dino.pa_actuales[i], mov.pa_max]
		_crear_etiqueta(hoja, pa, Vector2(176, y))
	_crear_etiqueta(hoja, "Z o X: volver", Vector2(8, 141))
	while true:
		await get_tree().process_frame
		if Input.is_action_just_pressed(&"aceptar") or Input.is_action_just_pressed(&"cancelar"):
			break
	hoja.queue_free()


# ------------------------------------------------------------------ MOCHILA

func _ver_mochila() -> void:
	var hoja: Panel = _crear_panel(self, Rect2(0, 0, 240, 112))
	_crear_etiqueta(hoja, "MOCHILA", Vector2(8, 5))
	var monedas: Label = _crear_etiqueta(hoja, "", Vector2(120, 5))
	var lista: MenuOpciones = MenuOpciones.new()
	lista.position = Vector2(8, 22)
	lista.ancho_columna = 200.0
	hoja.add_child(lista)
	var descripcion: Panel = _crear_panel(self, Rect2(0, 112, 240, 48))
	var texto_desc: Label = _crear_etiqueta(descripcion, "", Vector2(8, 9))
	var ids: Array[StringName] = []
	lista.seleccion_cambiada.connect(func(i: int) -> void:
		texto_desc.text = Objetos.descripcion(ids[i]) if i < ids.size() else "Cierra la mochila.")
	while true:
		monedas.text = "Monedas: %d" % EstadoJuego.monedas
		ids.clear()
		var opciones: PackedStringArray = []
		for id: StringName in Objetos.ORDEN:
			if EstadoJuego.cantidad_objeto(id) > 0:
				ids.append(id)
				opciones.append("%s ×%d" % [Objetos.nombre(id), EstadoJuego.cantidad_objeto(id)])
		opciones.append("CERRAR")
		lista.configurar(opciones, 1)
		var eleccion: int = await lista.elegir()
		if eleccion < 0 or eleccion >= ids.size():
			break
		descripcion.visible = false
		await _usar_objeto(ids[eleccion])
		descripcion.visible = true
	hoja.queue_free()
	descripcion.queue_free()


func _usar_objeto(id: StringName) -> void:
	var dino: DinoInstancia = EstadoJuego.dino_principal()
	if dino == null:
		await Dialogo.decir("Todavía no tienes ningún dino para usarlo.")
		return
	if dino.esta_debilitado():
		await Dialogo.decir("%s está debilitado. Llévalo con una curandera." % dino.nombre_mayusculas())
		return
	if dino.ps_actual >= dino.ps_max():
		await Dialogo.decir("No tendría ningún efecto.")
		return
	var respuesta: int = await Dialogo.preguntar("¿Usar %s en %s?" % [Objetos.nombre(id), dino.nombre_mayusculas()], SI_NO)
	if respuesta != 0:
		return
	if EstadoJuego.quitar_objeto(id):
		var curado: int = dino.curar_ps(Objetos.cura(id))
		await Dialogo.decir("¡%s recuperó %d PS!" % [dino.nombre_mayusculas(), curado])


# ------------------------------------------------------------------ GUARDAR / SALIR

func _guardar() -> void:
	_panel.visible = false
	var respuesta: int = await Dialogo.preguntar("¿Quieres guardar la partida?", SI_NO)
	if respuesta == 0:
		if EstadoJuego.guardar() == OK:
			await Dialogo.decir("%s guardó la partida." % EstadoJuego.nombre_jugador)
		else:
			await Dialogo.decir("No se pudo guardar la partida.")
	_panel.visible = true


func _salir_al_titulo() -> bool:
	_panel.visible = false
	var respuesta: int = await Dialogo.preguntar("¿Volver al inicio? Lo que no hayas guardado se perderá.", SI_NO)
	if respuesta == 0:
		Transicion.cambiar_escena(ESCENA_TITULO)
		return true
	_panel.visible = true
	return false


# ------------------------------------------------------------------ utilidades

func _crear_panel(padre: Node, rect: Rect2) -> Panel:
	var panel: Panel = Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	padre.add_child(panel)
	return panel


func _crear_etiqueta(padre: Node, texto: String, posicion: Vector2) -> Label:
	var etiqueta: Label = Label.new()
	etiqueta.text = texto
	etiqueta.position = posicion
	padre.add_child(etiqueta)
	return etiqueta
