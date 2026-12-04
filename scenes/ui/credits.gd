class_name Credits
extends Control

@onready var back_button: Button = %BackButton

func _ready() -> void:
	back_button.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn"))
	back_button.grab_focus()
