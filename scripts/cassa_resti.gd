extends Node2D
## Resti di una cassa aperta: il baule che si spacca e la boa vuota che sale e svanisce.

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t > 1.2:
		queue_free()


func _draw() -> void:
	if _t < 0.35:
		Scenario.disegna(self, "cassa", 3, Vector2(0, 12))
	else:
		var k := (_t - 0.35) / 0.85
		Scenario.disegna(self, "cassa", 4, Vector2(0, 12 - k * 40.0), Color(1, 1, 1, 1.0 - k))
