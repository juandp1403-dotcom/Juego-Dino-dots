class_name PantallaEquipo
extends Panel
## Pantalla del equipo (GDD 6.2), como la de los RPG de GBA: una fila por dino (hasta 5) con
## dibujo, nombre, tipo, barra y PS. El que lucha va marcado y los debilitados, en gris.
## Se usa en combate (CAMBIAR / DATOS), al usar un objeto y en el menú de pausa (DATOS / MOVER).
## Uso:  var pantalla: PantallaEquipo = PantallaEquipo.new(); padre.add_child(pantalla)
##       pantalla.configurar(EstadoJuego.equipo, indice_activo)
##       var i: int = await pantalla.elegir("Elige un dino.")       # -1 si se cancela
##       var op: int = await pantalla.elegir_opcion(["DATOS", "VOLVER"])
##       pantalla.queue_free()

signal aviso_cerrado

const RUTA_MINI: String = "res://assets/sprites/dinos/mini/%s.png"
const ANCHO_MINI: float = 36.0
const ALTO_FILA: float = 24.0
const MARGEN_SUPERIOR: float = 4.0
const RECT_AYUDA: Rect2 = Rect2(0, 128, 240, 32)
const COLOR_ACTIVO: Color = Color(1.0, 0.86, 0.62)
const COLOR_DEBILITADO: Color = Color(1, 1, 1, 0.5)
const TEXTO_LUCHANDO: String = "LUCHANDO"
const TEXTO_ELEGIR_ATAQUE: String = "¿Qué ataque recuperará sus PA?"
const TEXTO_PA_LLENOS: String = "Ese ataque ya tiene todos sus PA."
const TEXTO_DEBILITADO: String = "DEBILITADO"

## Para las pruebas: la lista de dinos y el submenú abierto (o null).
var lista: MenuOpciones
var submenu: MenuOpciones = null
var dinos: Array[DinoInstancia] = []
var indice_activo: int = -1

var _filas: Array[Panel] = []
var _ayuda: Label
var _esperando_aviso: bool = false
var _cuadro_aviso: int = 0


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(240, 160)
	var panel_ayuda: Panel = Panel.new()
	panel_ayuda.position = RECT_AYUDA.position
	panel_ayuda.size = RECT_AYUDA.size
	add_child(panel_ayuda)
	_ayuda = Label.new()
	_ayuda.position = Vector2(8, 4)
	_ayuda.size = Vector2(224, 26)
	_ayuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel_ayuda.add_child(_ayuda)
	lista = MenuOpciones.new()
	lista.position = Vector2(4.0 + ANCHO_MINI, MARGEN_SUPERIOR + 2.0)
	lista.alto_fila = ALTO_FILA
	lista.ancho_columna = 80.0
	add_child(lista)


## `activo` = índice del dino que está luchando (-1 fuera del combate).
func configurar(p_dinos: Array[DinoInstancia], activo: int = -1) -> void:
	dinos = p_dinos
	indice_activo = activo
	for fila: Panel in _filas:
		fila.queue_free()
	_filas.clear()
	var nombres: PackedStringArray = []
	var habilitados: Array[bool] = []
	for i: int in dinos.size():
		var dino: DinoInstancia = dinos[i]
		nombres.append(dino.nombre_mayusculas())
		habilitados.append(not dino.esta_debilitado())
		_filas.append(_crear_fila(dino, i))
	# La lista va encima de las filas.
	move_child(lista, -1)
	lista.configurar(nombres, 1, habilitados)


## Espera a que el jugador elija un dino. Devuelve su índice o -1 si cancela.
func elegir(texto_ayuda: String, permite_cancelar: bool = true) -> int:
	_ayuda.text = texto_ayuda
	lista.permite_cancelar = permite_cancelar
	return await lista.elegir()


## Submenú sobre la lista (CAMBIAR / DATOS / VOLVER…). Devuelve la opción o -1 si cancela.
func elegir_opcion(opciones: PackedStringArray, texto_ayuda: String = "", ancho: float = 88.0) -> int:
	if not texto_ayuda.is_empty():
		_ayuda.text = texto_ayuda
	var alto: float = opciones.size() * 13.0 + 10.0
	var panel: Panel = Panel.new()
	panel.position = Vector2(238 - ancho, RECT_AYUDA.position.y - alto - 2.0)
	panel.size = Vector2(ancho, alto)
	add_child(panel)
	submenu = MenuOpciones.new()
	submenu.position = Vector2(6, 5)
	submenu.ancho_columna = ancho - 12.0
	panel.add_child(submenu)
	submenu.configurar(opciones, 1)
	var eleccion: int = await submenu.elegir()
	submenu = null
	panel.queue_free()
	return eleccion


## Qué ataque del dino recupera sus PA. Devuelve su índice o -1 si cancela.
func elegir_ataque(indice: int) -> int:
	var dino: DinoInstancia = dinos[indice]
	var opciones: PackedStringArray = []
	for i: int in dino.movimientos().size():
		opciones.append("%s %d/%d" % [dino.movimientos()[i].nombre, dino.pa_actuales[i], dino.movimientos()[i].pa_max])
	while true:
		var ataque: int = await elegir_opcion(opciones, TEXTO_ELEGIR_ATAQUE, 160.0)
		if ataque < 0 or dino.faltan_pa(ataque):
			return ataque
		await avisar(TEXTO_PA_LLENOS)
	return -1


## Muestra un aviso en la caja de ayuda y espera `aceptar` o `cancelar`.
func avisar(texto: String) -> void:
	_ayuda.text = texto
	_cuadro_aviso = Engine.get_process_frames()
	_esperando_aviso = true
	await aviso_cerrado


func esperando_aviso() -> bool:
	return _esperando_aviso


## Abre la hoja de datos del dino `indice` y espera a que se cierre.
func ver_datos(indice: int) -> void:
	var hoja: HojaDino = HojaDino.new()
	add_child(hoja)
	hoja.mostrar(dinos[indice])
	await hoja.cerrada
	hoja.queue_free()


func _process(_delta: float) -> void:
	if not _esperando_aviso or Engine.get_process_frames() == _cuadro_aviso:
		return
	if Input.is_action_just_pressed(&"aceptar") or Input.is_action_just_pressed(&"cancelar"):
		_esperando_aviso = false
		aviso_cerrado.emit()


func _crear_fila(dino: DinoInstancia, i: int) -> Panel:
	var fila: Panel = Panel.new()
	fila.theme_type_variation = &"Fila"
	fila.position = Vector2(4, MARGEN_SUPERIOR + i * ALTO_FILA)
	fila.size = Vector2(232, ALTO_FILA - 1.0)
	add_child(fila)
	if i == indice_activo:
		fila.self_modulate = COLOR_ACTIVO
	var mini: TextureRect = TextureRect.new()
	mini.texture = load(RUTA_MINI % dino.especie.id)
	mini.position = Vector2(4.0 + floorf((30.0 - mini.texture.get_width()) / 2.0), ALTO_FILA - 2.0 - mini.texture.get_height())
	fila.add_child(mini)
	_etiqueta(fila, dino.tipo(), Vector2(122, 2)).add_theme_color_override(&"font_color", CartaDino.color_de_tipo(dino.tipo()).darkened(0.2))
	var estado: String = TEXTO_DEBILITADO if dino.esta_debilitado() else (TEXTO_LUCHANDO if i == indice_activo else "")
	var etiqueta_estado: Label = _etiqueta(fila, estado, Vector2(160, 2))
	etiqueta_estado.size = Vector2(66, 13)
	etiqueta_estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_etiqueta(fila, "PS", Vector2(ANCHO_MINI + 7.0, 11))
	var barra: BarraPS = BarraPS.new()
	barra.position = Vector2(ANCHO_MINI + 22.0, 15)
	barra.size = Vector2(78, 5)
	fila.add_child(barra)
	barra.fijar(dino.ps_actual, dino.ps_max())
	_etiqueta(fila, "%d/%d" % [dino.ps_actual, dino.ps_max()], Vector2(ANCHO_MINI + 106.0, 11))
	if dino.esta_debilitado():
		fila.modulate = COLOR_DEBILITADO
	return fila


func _etiqueta(padre: Node, texto: String, posicion: Vector2) -> Label:
	var etiqueta: Label = Label.new()
	etiqueta.text = texto
	etiqueta.position = posicion
	padre.add_child(etiqueta)
	return etiqueta
