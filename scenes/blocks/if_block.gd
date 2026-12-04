extends ProgramBlock
## if / elif… / else. Only one branch runs per cycle, so the block costs as much as its dearest one.

@onready var condition_container: ConditionContainer = $VBoxContainer/ConditionContainer
@onready var then_container: BlockContainer = $VBoxContainer/ThenContainer
@onready var else_container: BlockContainer = $VBoxContainer/ElseContainer
@onready var then_label: Label = $VBoxContainer/Label
@onready var else_label: Label = $VBoxContainer/Label3
@onready var mode: OptionButton = $VBoxContainer/Branch/Mode
@onready var add_elif_button: Button = $VBoxContainer/AddElif

## Every tested branch in order: {mode, conditions, label, then, nodes}. The first is the if.
var branches: Array[Dictionary] = []


func _ready() -> void:
	branches = [{mode = mode, conditions = condition_container, label = then_label, then = then_container}]
	add_elif_button.pressed.connect(add_elif)


func add_elif() -> Dictionary:
	var box := $VBoxContainer
	var head := $VBoxContainer/Branch.duplicate() as HBoxContainer
	(head.get_node("Label2") as Label).text = "elif"
	var remove := Button.new()
	remove.flat = true
	remove.text = "×"
	remove.tooltip_text = "Remove this elif and what it holds"
	remove.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	head.add_child(remove)
	var conditions := ConditionContainer.new()
	conditions.custom_minimum_size = condition_container.custom_minimum_size
	conditions.empty_hint = condition_container.empty_hint
	var label := then_label.duplicate() as Label
	var then := BlockContainer.new()
	then.custom_minimum_size = then_container.custom_minimum_size
	then.empty_hint = then_container.empty_hint
	var branch := {mode = head.get_node("Mode"), conditions = conditions, label = label, then = then,
		nodes = [head, conditions, label, then]}
	for node: Control in branch.nodes:
		box.add_child(node)
		box.move_child(node, add_elif_button.get_index())
	branches.append(branch)
	remove.pressed.connect(func() -> void:
		branches.erase(branch)
		for node: Control in branch.nodes:
			node.queue_free())
	return branch


## Tests one branch; the trace keeps what the last tested branch read.
func _holds(branch: Dictionary, context: ProgramContext, descriptions: PackedStringArray) -> bool:
	var any_match: bool = branch.mode.selected == 1
	var taken := not any_match
	descriptions.clear()
	for condition: ConditionBlock in branch.conditions.get_children():
		if condition.is_queued_for_deletion():
			continue
		var matched := condition.evaluate(context)
		descriptions.append(condition.describe(context))
		condition.flash(TRUE_COLOR if matched else FALSE_COLOR)
		if matched == any_match:
			taken = matched
			break
	if descriptions.is_empty():
		descriptions.append("no condition")
		return false
	return taken


func execute(context: ProgramContext) -> void:
	var descriptions := PackedStringArray()
	for i in branches.size():
		var branch := branches[i]
		if _holds(branch, context, descriptions):
			var operator := " or " if branch.mode.selected == 1 else " and "
			context.trace.append("%s → %s" % [operator.join(descriptions), "then" if i == 0 else "elif %d" % i])
			pulse(branch.label, TRUE_COLOR)
			branch.then.execute(context)
			return
	var last_operator := " or " if branches[-1].mode.selected == 1 else " and "
	context.trace.append("%s → else" % last_operator.join(descriptions))
	pulse(else_label, FALSE_COLOR)
	else_container.execute(context)


func cost() -> int:
	if not is_node_ready():
		return 0
	var dearest := else_container.cost()
	for branch in branches:
		dearest = maxi(dearest, branch.then.cost())
	return dearest


func on_dropped() -> void:
	mode.show()
	var box := $VBoxContainer
	box.visible = true
	for child in box.get_children():
		child.visible = true
