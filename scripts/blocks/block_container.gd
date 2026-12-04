class_name BlockContainer
extends VBoxContainer

## A template being tried on this container, and a block being moved, while a drop is checked.
var trial_cost := 0
static var lifted: ProgramBlock

## Texto que se ve mientras el contenedor no tiene bloques, para saber qué va ahí.
@export var empty_hint: String = ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		queue_redraw()


func _draw() -> void:
	if empty_hint.is_empty():
		return
	for child in get_children():
		if child is ProgramBlock and not child.is_queued_for_deletion():
			return
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.06))
	var font_size := 12
	draw_string(get_theme_default_font(), Vector2(6, size.y * 0.5 + font_size * 0.35), empty_hint,
		HORIZONTAL_ALIGNMENT_LEFT, size.x - 12, font_size, Color(1, 1, 1, 0.5))


func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	if not data is ProgramBlock or data.is_queued_for_deletion() or data.is_ancestor_of(self):
		return false
	if not _accepts_block(data as ProgramBlock):
		return false
	var editor := _find_editor()
	if editor != null:
		# Price the program as it would be after the drop.
		trial_cost = data.cost()
		lifted = null if data.is_template else data
		var fits: bool = editor.budget_left() >= 0
		trial_cost = 0
		lifted = null
		if not fits:
			return false
	return _is_attack_allowed(data as AttackBlock)


func _accepts_block(block: ProgramBlock) -> bool:
	# Conditions go in an if, actions go on an attack.
	if block is ConditionBlock or block is ActionBlock:
		return false
	return true


func execute(context: ProgramContext) -> void:
	for child in get_children():
		if context.stopped:
			break
		if child is ProgramBlock and not child.is_queued_for_deletion():
			(child as ProgramBlock).execute(context)


func _is_attack_allowed(block: AttackBlock) -> bool:
	if block == null:
		return true
	var character := _find_character()
	if character == null:
		return true
	var player: Statics.PlayerData = Game.instance.get_player(character.get_multiplayer_authority())
	return player == null or Statics.attack_allowed(block.attack, player.role)


## Budget points this container holds: its blocks run one after another, so they add up.
func cost() -> int:
	var total := trial_cost
	for child in get_children():
		if child is ProgramBlock and child != lifted and not child.is_queued_for_deletion():
			total += (child as ProgramBlock).cost()
	return total


func _find_editor() -> Node:
	var node: Node = get_parent()
	while node != null and not node.has_method("budget_left"):
		node = node.get_parent()
	return node


func _find_character() -> Character:
	var node: Node = get_parent()
	while node != null:
		if node is Character:
			return node as Character
		node = node.get_parent()
	return null


func _drop_data(at_position: Vector2, data: Variant) -> void:
	var block := data as ProgramBlock
	if not _can_drop_data(at_position, data):
		return

	var target := _index_at(at_position)
	var old_parent := block.get_parent()

	# Plantilla de la paleta -> se copia; bloque del programa -> se mueve.
	if block.is_template:
		block = block.duplicate() as ProgramBlock
		block.is_template = false
		add_child(block)
		move_child(block, target)
		block.on_dropped()
		return

	if old_parent == self and target > block.get_index():
		target -= 1

	if old_parent != null:
		old_parent.remove_child(block)

	add_child(block)
	move_child(block, target)
	block.on_dropped()


func _index_at(at_position: Vector2) -> int:
	var count := get_child_count()
	for i in count:
		var child := get_child(i) as Control
		if child == null:
			continue
		if at_position.y < child.position.y + child.size.y * 0.5:
			return i
	return count
