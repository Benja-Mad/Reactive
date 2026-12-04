class_name AttackBlock
extends ProgramBlock
## attack.action(): the attack is the block, the action is dropped on it and can be swapped.

@export var attack: Statics.Attack = Statics.Attack.BOLT
@export var action: Statics.Action = Statics.Action.BURST

const ICONS: Array[Texture2D] = [
	preload("res://scenes/ui/kit/wenrexa/fire.png"),
	preload("res://scenes/ui/kit/wenrexa/flame_wave.png"),
	preload("res://scenes/ui/kit/wenrexa/heal.png"),
	preload("res://scenes/ui/kit/wenrexa/barrier.png"),
	preload("res://scenes/ui/kit/wenrexa/fire.png"),
]


func _ready() -> void:
	if $Row/Icon.texture == null:
		$Row/Icon.texture = ICONS[attack]
	if attack == Statics.Attack.LANCE:
		# shortcut: the bolt icon mirrored and reddened, until the lance has art of its own
		$Row/Icon.flip_h = true
		$Row/Icon.modulate = Color(1.5, 0.75, 0.9)
	_show()


## Support's bolt is ice.
func wear(role: Statics.Role) -> void:
	if role == Statics.Role.SUPPORT and attack == Statics.Attack.BOLT:
		$Row/Icon.texture = preload("res://scenes/ui/kit/wenrexa/ice_shard.png")


func call_text() -> String:
	return "%s.%s()" % [Statics.ATTACK_NAMES[attack], Statics.ACTION_NAMES[action]]


func _show() -> void:
	$Row/Label.text = call_text()
	$Row/Cost.text = str(cost())
	$Row/Cost.show()
	tooltip_text = "%s\n.%s(): %s\nDrop another action on it to change it." % [
		Statics.ATTACK_HINTS[attack], Statics.ACTION_NAMES[action], Statics.ACTION_HINTS[action]]


func cost() -> int:
	return Statics.cast_cost(attack, action)


func execute(context: ProgramContext) -> void:
	context.character.cast(attack, action)
	context.trace.append(call_text())
	flash()


## An action lands only if the program still fits the budget with it.
func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if is_template or not data is ActionBlock:
		return false
	var editor: Node = (get_parent() as BlockContainer)._find_editor() if get_parent() is BlockContainer else null
	if editor == null:
		return true
	var before := action
	action = (data as ActionBlock).action
	var fits: bool = editor.budget_left() >= 0
	action = before
	return fits


func _drop_data(at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(at_position, data):
		return
	action = (data as ActionBlock).action
	_show()
	flash()
