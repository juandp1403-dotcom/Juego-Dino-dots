class_name Curacion
extends CanvasLayer
## Josefina cura al equipo: cada dino salta entre brillos mientras se llena su barra de PS.
## Uso:  var curacion: Curacion = Curacion.new(); add_child(curacion); await curacion.curar()

const RUTA_MINI: String = "res://assets/sprites/dinos/mini/%s.png"
const BRILLO: Texture2D = preload("res://assets/sprites/ui/ataques/brillo.png")
const CUADROS_BRILLO: int = 2
const COLOR_VELO: Color = Color(0.08, 0.05, 0.03, 0.45)
const COLOR_BRILLO: Color = Color("#7CF07C")
const PANTALLA: Vector2 = Vector2(240, 160)
const ANCHO_DINO: float = 40.0
const ALTO_PANEL: float = 50.0
const SUELO: float = 32.0
const TAM_BARRA: Vector2 = Vector2(32, 5)
const SEGUNDOS_FUNDIDO: float = 0.2
const SEGUNDOS_ENTRE_DINOS: float = 0.22
const SEGUNDOS_FINAL: float = 0.7

var _panel: Panel


func curar() -> void:
	layer = 15
	var equipo: Array[DinoInstancia] = EstadoJuego.equipo
	var velo: ColorRect = ColorRect.new()
	velo.color = COLOR_VELO
	velo.size = PANTALLA
	velo.modulate.a = 0.0
	add_child(velo)
	_panel = Panel.new()
	_panel.theme_type_variation = &"Marco"
	_panel.size = Vector2(equipo.size() * ANCHO_DINO + 16.0, ALTO_PANEL)
	_panel.position = ((PANTALLA - _panel.size) / 2.0).round()
	velo.add_child(_panel)
	var dibujos: Array[TextureRect] = []
	var barras: Array[BarraPS] = []
	for i: int in equipo.size():
		var dino: DinoInstancia = equipo[i]
		var centro: float = 8.0 + (i + 0.5) * ANCHO_DINO
		var dibujo: TextureRect = TextureRect.new()
		dibujo.texture = load(RUTA_MINI % dino.especie.id)
		dibujo.position = Vector2(roundf(centro - dibujo.texture.get_width() / 2.0), SUELO - dibujo.texture.get_height())
		dibujo.modulate = PantallaEquipo.COLOR_DEBILITADO if dino.esta_debilitado() else Color.WHITE
		_panel.add_child(dibujo)
		dibujos.append(dibujo)
		var barra: BarraPS = BarraPS.new()
		barra.size = TAM_BARRA
		barra.position = Vector2(centro - TAM_BARRA.x / 2.0, SUELO + 5.0)
		_panel.add_child(barra)
		barra.fijar(dino.ps_actual, dino.ps_max())
		barras.append(barra)
	EstadoJuego.curar_equipo()

	await _fundir(velo, 1.0)
	for i: int in equipo.size():
		_saltar(dibujos[i])
		_brillar(dibujos[i])
		barras[i].animar_a(equipo[i].ps_max(), equipo[i].ps_max())
		await get_tree().create_timer(SEGUNDOS_ENTRE_DINOS).timeout
	Sonido.efecto(&"curar")
	await get_tree().create_timer(SEGUNDOS_FINAL).timeout
	await _fundir(velo, 0.0)


func _fundir(velo: ColorRect, alfa: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(velo, "modulate:a", alfa, SEGUNDOS_FUNDIDO)
	await tween.finished


func _saltar(dibujo: TextureRect) -> void:
	var y: float = dibujo.position.y
	var tween: Tween = dibujo.create_tween()
	tween.tween_property(dibujo, "modulate", Color.WHITE, 0.2)
	for i: int in 2:
		tween.tween_property(dibujo, "position:y", y - 5.0, 0.1)
		tween.tween_property(dibujo, "position:y", y, 0.1)


func _brillar(dibujo: TextureRect) -> void:
	for i: int in 5:
		var brillo: Sprite2D = Sprite2D.new()
		brillo.texture = BRILLO
		brillo.hframes = CUADROS_BRILLO
		brillo.frame = i % CUADROS_BRILLO
		brillo.modulate = Color(COLOR_BRILLO, 0.0)
		var lado: float = dibujo.texture.get_width() * (0.1 + 0.2 * i)
		brillo.position = (dibujo.position + Vector2(lado, dibujo.texture.get_height() * (0.9 - 0.3 * (i % 2)))).round()
		_panel.add_child(brillo)
		var tween: Tween = brillo.create_tween()
		tween.tween_interval(i * 0.07)
		tween.tween_property(brillo, "modulate:a", 1.0, 0.05)
		tween.tween_property(brillo, "position:y", brillo.position.y - 14.0, 0.4)
		tween.tween_property(brillo, "modulate:a", 0.0, 0.15)
