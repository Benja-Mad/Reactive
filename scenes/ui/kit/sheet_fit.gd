extends Control
## Keeps a 1152x648 sheet scaled and centred in its parent: the frame every menu view shares.


func _ready() -> void:
	(get_parent() as Control).resized.connect(_fit)
	_fit()


func _fit() -> void:
	var room: Vector2 = (get_parent() as Control).size
	var factor := minf(room.x / size.x, room.y / size.y)
	scale = Vector2.ONE * factor
	position = (room - size * factor) * 0.5
