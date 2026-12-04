class_name PanoramaFinal
extends EscenaViva
## Pantalla de un final: el lago del prado con el equipo mirando al sol. Cada dino tiene su propio
## sitio, así que nunca se tapan: dos delante, a los lados, y los demás en la orilla (los de agua, nadando).

## Los dos de delante: centro y base.
const DELANTE: Array[Vector2] = [Vector2(36, 151), Vector2(204, 151)]
const CAJA_DELANTE: Vector2 = Vector2(64, 60)
## Detrás se reparten lo que dejan libre los de delante.
const CAJA_DETRAS: Vector2 = Vector2(46, 36)
const MARGEN: float = 2.0
const Y_ORILLA: float = 119.0
const Y_AGUA: float = 103.0
const HUNDIDO: float = 0.22
const SOL: Vector2 = Vector2(120, 84)
const SEGUNDOS_REFLEJO: float = 0.16

var _nombre: String
var _dinos: Array[DinoInstancia]
var _tinte: Color
var _reflejo: Node2D
var _tiempo: float = 0.0


func _init(nombre: String, dinos: Array[DinoInstancia], tinte: Color) -> void:
	_nombre = nombre
	_dinos = dinos
	_tinte = tinte
	super(["final_" + nombre])


func _enter_tree() -> void:
	DinoFino.con_detalle(get_window(), true)


func _exit_tree() -> void:
	DinoFino.con_detalle(get_window(), false)


func _ready() -> void:
	_reflejo = Node2D.new()
	_reflejo.draw.connect(_dibujar_reflejo)
	capas[0].add_child(_reflejo)
	match _nombre:
		"atardecer":
			_bandada(Color(0.5, 0.34, 0.5))
			_luciernagas()
		"naranja":
			_bandada(Color(0.8, 0.45, 0.4))
			_hojas_al_viento(Color("#FFE08A"))
		"renacer":
			_bandada(Color(0.8, 0.9, 1.1))
			_hojas_al_viento(Color("#FFB0C8"))
		"ruina":
			_crater(capas[0], Vector2(121, 48))
			_erupciones()
			_ceniza()
	_colocar()


func _process(delta: float) -> void:
	_tiempo += delta
	if _tiempo >= SEGUNDOS_REFLEJO:
		_tiempo = 0.0
		_reflejo.queue_redraw()


func _colocar() -> void:
	var delante: Array[DinoInstancia] = []
	var detras: Array[DinoInstancia] = []
	for dino: DinoInstancia in _dinos:
		if delante.size() < DELANTE.size() and dino.tipo() != Movimiento.TIPO_AGUA:
			delante.append(dino)
		else:
			detras.append(dino)
	var desde: float = DELANTE[0].x + CAJA_DELANTE.x / 2.0 if delante.size() > 0 else 0.0
	var hasta: float = DELANTE[1].x - CAJA_DELANTE.x / 2.0 if delante.size() > 1 else VENTANA.x
	var ancho: float = (hasta - desde) / maxi(2, detras.size())   # uno solo no se pone delante del sol
	for i: int in detras.size():
		var nada: bool = detras[i].tipo() == Movimiento.TIPO_AGUA
		var sitio: Vector2 = Vector2(desde + ancho * (i + 0.5), Y_AGUA if nada else Y_ORILLA)
		_poner(detras[i], sitio, Vector2(minf(CAJA_DETRAS.x, ancho - MARGEN * 2.0), CAJA_DETRAS.y), nada)
	for i: int in delante.size():
		_poner(delante[i], DELANTE[i], CAJA_DELANTE, false)


func _poner(dino: DinoInstancia, sitio: Vector2, caja: Vector2, nada: bool) -> void:
	var actor: DinoVivo = DinoVivo.new(dino.especie.sprite_frente, sitio, sitio.x < SOL.x)
	if nada:
		actor.hundido = roundf(actor.texture.get_height() * HUNDIDO)
		capas[0].add_child(actor)
	else:
		_con_sombra(capas[0], actor)
	actor.ajustar(caja)
	actor.modulate = _tinte
	if nada:   # flota, con una onda a su alrededor
		var onda: Polygon2D = _elipse(sitio, Vector2(caja.x * 0.46, 1.5), Color(1, 1, 1, 0.4))
		capas[0].add_child(onda)
		capas[0].move_child(onda, actor.get_index())
		for nodo: Node2D in [actor, onda]:
			var vaiven: Tween = nodo.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			vaiven.tween_property(nodo, "position:y", nodo.position.y + 1.5, 1.1)
			vaiven.tween_property(nodo, "position:y", nodo.position.y, 1.1)


# ------------------------------------------------------------------ ambiente

## El camino de luz sobre el agua, que no deja de moverse.
func _dibujar_reflejo() -> void:
	var color: Color = Color("#FF7A3C") if _nombre == "ruina" else Color("#FFF6D0")
	for fila: int in 12:
		var y: float = SOL.y + fila * 2.0
		for i: int in 2:
			var ancho: float = randf_range(3.0, 12.0)
			var x: float = SOL.x + randf_range(-1.0, 1.0) * (6.0 + fila * 1.6) - ancho / 2.0
			_reflejo.draw_rect(Rect2(roundf(x), y, roundf(ancho), 1), Color(color, randf_range(0.35, 0.85)))
	for i: int in 7:
		_reflejo.draw_rect(Rect2(randi_range(24, 210), randi_range(86, 104), randi_range(3, 7), 1), Color(color, 0.3))


func _bandada(color: Color) -> void:
	for i: int in 5:
		_volador(capas[0], Vector2(-16 - i * 12, 68 + absi(i - 2) * 3), 330.0, 26.0).modulate = color


func _luciernagas() -> void:
	var p: CPUParticles2D = _particulas(self, Vector2(120, 132), 16, 3.6, Vector2(3, 9))
	p.preprocess = p.lifetime
	p.emission_rect_extents = Vector2(112, 18)
	p.spread = 180.0
	var brillo: Gradient = _degradado(Color(1.0, 0.95, 0.5, 0.0), Color(1.0, 0.95, 0.5, 0.0))
	brillo.add_point(0.5, Color("#FFF4A0"))
	p.color_ramp = brillo


## Cada tanto, el volcán estalla entre rayos.
func _erupciones() -> void:
	var ciclo: Tween = create_tween().set_loops()
	ciclo.tween_interval(1.6)
	ciclo.tween_callback(func() -> void: _brasas(capas[0], Vector2(121, 46)))
	ciclo.tween_interval(2.4)
	ciclo.tween_callback(func() -> void: _rayo(capas[0], [40.0, 196.0].pick_random()))
