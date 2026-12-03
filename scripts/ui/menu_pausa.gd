class_name MenuPausa
extends CanvasLayer
## Menú de pausa (GDD 12.7): DINOS · MOCHILA · TIPOS · GUARDAR · SALIR (al título).
## Se abre con `menu` y se cierra con `cancelar` o `menu`.
## Uso:  var menu: MenuPausa = ESCENA.instantiate(); add_child(menu); await menu.abrir()

const ESCENA_TITULO: String = "res://scenes/ui/titulo.tscn"

enum Opcion { DINOS, MOCHILA, TIPOS, GUARDAR, SALIR, CERRAR }
const OPCIONES: PackedStringArray = ["DINOS", "MOCHILA", "TIPOS", "GUARDAR", "SALIR", "CERRAR"]
const AYUDAS: PackedStringArray = [
	"Mira a tu equipo y cambia su orden.",
	"Revisa tus objetos y úsalos.",
	"Qué tipo vence a cuál.",
	"Guarda tu avance.",
	"Vuelve a la pantalla de inicio.",
	"Cierra este menú y sigue jugando.",
]
const SI_NO: PackedStringArray = ["SÍ", "NO"]
const OPCIONES_DINO: PackedStringArray = ["DATOS", "MOVER", "VOLVER"]
const TEXTO_EQUIPO: String = "Elige un dino. El primero sale primero al combate."
const TEXTO_MOVER: String = "¿Con qué dino cambias de lugar a %s?"
const TEXTO_TIPOS: String = "Ataca con el tipo que es fuerte contra el de tu rival."
const TEXTO_UN_SOLO_DINO: String = "Solo tienes un dino."
const TEXTO_ELEGIR_OBJETIVO: String = "¿En qué dino usarás %s?"
## Cuadros en que se ignora `menu` tras abrir (la misma pulsación lo abrió).
const CUADROS_DE_GRACIA: int = 1

var _panel: Panel
var _menu: MenuOpciones
var _ayuda: Label
var _caja_ayuda: Panel
var _cuadro_apertura: int = 0
var _menu_activo: MenuOpciones = null
## Para las pruebas: la pantalla del equipo abierta (o null).
var pantalla_equipo: PantallaEquipo = null


func _ready() -> void:
	layer = 15
	_panel = _crear_panel(self, Rect2(157, 4, 78, OPCIONES.size() * 13 + 10))
	_panel.theme_type_variation = &"Marco"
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
			Opcion.TIPOS:
				await _ver_tipos()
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
	pantalla_equipo = PantallaEquipo.new()
	add_child(pantalla_equipo)
	pantalla_equipo.configurar(EstadoJuego.equipo)
	while true:
		var indice: int = await pantalla_equipo.elegir(TEXTO_EQUIPO)
		if indice < 0:
			break
		var opcion: int = await pantalla_equipo.elegir_opcion(OPCIONES_DINO)
		match opcion:
			0:
				await pantalla_equipo.ver_datos(indice)
			1:
				await _mover_dino(indice)
	pantalla_equipo.queue_free()
	pantalla_equipo = null


## MOVER (GDD 6.2): cambia de lugar dos dinos del equipo. El primero sale primero al combate.
func _mover_dino(origen: int) -> void:
	if EstadoJuego.equipo.size() < 2:
		await pantalla_equipo.avisar(TEXTO_UN_SOLO_DINO)
		return
	var destino: int = await pantalla_equipo.elegir(TEXTO_MOVER % EstadoJuego.equipo[origen].nombre_mayusculas())
	if destino < 0 or destino == origen:
		return
	EstadoJuego.intercambiar_dinos(origen, destino)
	pantalla_equipo.configurar(EstadoJuego.equipo)
	pantalla_equipo.lista.indice = destino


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
	if EstadoJuego.equipo.is_empty():
		await Dialogo.decir("Todavía no tienes ningún dino para usarlo.")
		return
	pantalla_equipo = PantallaEquipo.new()
	add_child(pantalla_equipo)
	pantalla_equipo.configurar(EstadoJuego.equipo)
	while true:
		var indice: int = await pantalla_equipo.elegir(TEXTO_ELEGIR_OBJETIVO % Objetos.nombre(id))
		if indice < 0:
			break
		var dino: DinoInstancia = EstadoJuego.equipo[indice]
		if dino.esta_debilitado():
			await pantalla_equipo.avisar("%s está debilitado. Llévalo con una curandera." % dino.nombre_mayusculas())
		elif not Objetos.sirve(id, dino):
			await pantalla_equipo.avisar("No tendría ningún efecto.")
		elif Objetos.restaura_pa(id):
			var ataque: int = await pantalla_equipo.elegir_ataque(indice)
			if ataque >= 0 and EstadoJuego.quitar_objeto(id):
				dino.restaurar_pa(ataque)
				Sonido.efecto(&"curar")
				await pantalla_equipo.avisar("¡%s recuperó los PA de %s!" % [dino.nombre_mayusculas(), dino.movimientos()[ataque].nombre])
				break
		elif EstadoJuego.quitar_objeto(id):
			var curado: int = dino.curar_ps(Objetos.cura(id))
			Sonido.efecto(&"curar")
			pantalla_equipo.configurar(EstadoJuego.equipo)
			pantalla_equipo.lista.indice = indice
			await pantalla_equipo.avisar("¡%s recuperó %d PS!" % [dino.nombre_mayusculas(), curado])
			break
	pantalla_equipo.queue_free()
	pantalla_equipo = null


func _ver_tipos() -> void:
	_panel.visible = false
	var tabla: PanelTipos = PanelTipos.new()
	add_child(tabla)
	await Dialogo.decir(TEXTO_TIPOS)
	tabla.queue_free()
	_panel.visible = true


# ------------------------------------------------------------------ GUARDAR / SALIR

func _guardar() -> void:
	_panel.visible = false
	var respuesta: int = await Dialogo.preguntar("¿Quieres guardar la partida?", SI_NO)
	if respuesta == 0:
		if EstadoJuego.guardar() == OK:
			Sonido.efecto(&"guardar")
			await Dialogo.decir("%s guardó la partida." % EstadoJuego.nombre_visible())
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
