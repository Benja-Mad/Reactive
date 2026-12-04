class_name Credits
extends Control

@onready var back_button: Button = %BackButton

func _ready() -> void:
	back_button.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn"))
	back_button.grab_focus()
	resized.connect(_fit)
	_fit()


# Same 1152x648 sheet as the main menu, scaled to the window.
func _fit() -> void:
	var sheet: Control = $Sheet
	var factor := minf(size.x / sheet.size.x, size.y / sheet.size.y)
	sheet.scale = Vector2.ONE * factor
	sheet.position = (size - sheet.size * factor) * 0.5
