class_name Llama
extends Sprite2D
## Llama animada del mapa (Nivel 3) y lava (Niveles 4 y 5). Cada una va a su ritmo.
## `apagar()` la encoge y la borra.

const SEGUNDOS_APAGAR: float = 0.9

@export var segundos_cuadro: float = 0.13

var _tiempo: float = randf() * segundos_cuadro


func _process(delta: float) -> void:
	_tiempo += delta
	if _tiempo >= segundos_cuadro:
		_tiempo -= segundos_cuadro
		frame = (frame + 1) % hframes


func apagar() -> void:
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, "scale", Vector2(1.0, 0.0), SEGUNDOS_APAGAR).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "modulate:a", 0.3, SEGUNDOS_APAGAR)
	await tween.finished
	queue_free()
