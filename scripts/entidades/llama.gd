class_name Llama
extends Sprite2D
## Llama animada del mapa (Nivel 3). Cada una va a su ritmo. `apagar()` la encoge y la borra.

const SEGUNDOS_CUADRO: float = 0.13
const SEGUNDOS_APAGAR: float = 0.9

var _tiempo: float = randf() * SEGUNDOS_CUADRO


func _process(delta: float) -> void:
	_tiempo += delta
	if _tiempo >= SEGUNDOS_CUADRO:
		_tiempo -= SEGUNDOS_CUADRO
		frame = (frame + 1) % hframes


func apagar() -> void:
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, "scale", Vector2(1.0, 0.0), SEGUNDOS_APAGAR).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "modulate:a", 0.3, SEGUNDOS_APAGAR)
	await tween.finished
	queue_free()
