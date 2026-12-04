class_name ActionBlock
extends ProgramBlock
## The .action() half of a cast. It never sits in a program by itself: it is dropped on an attack.

@export var action: Statics.Action = Statics.Action.BURST


func _ready() -> void:
	$Row/Icon.hide()
	$Row/Label.text = ".%s()" % Statics.ACTION_NAMES[action]
	$Row/Cost.text = "+%d" % Statics.ACTION_COST[action]
	$Row/Cost.show()
	tooltip_text = "%s\nDrop it on an attack in your program." % Statics.ACTION_HINTS[action]
