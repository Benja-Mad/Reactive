class_name CompareBlock
extends ConditionBlock
## One configurable condition: <attribute> <operator> <value>.
## The palette entry is just the attribute; operator and value appear once it is dropped in a program.

enum Attribute { HP, ENEMY_DISTANCE, CHILLED_DISTANCE, FALLEN_ALLY_DISTANCE, ALLY_HP }
const NAMES: PackedStringArray = ["hp", "enemy_distance", "chilled_distance", "fallen_ally_distance", "ally_hp"]

@export var attribute := Attribute.HP
@export var greater := false
@export var value := 50.0

@onready var operator: Button = $Row/Operator
@onready var amount: LineEdit = $Row/Amount
@onready var unit: Label = $Row/Unit


func _ready() -> void:
	var percent := attribute in [Attribute.HP, Attribute.ALLY_HP]
	var top := 100.0 if percent else 30.0
	unit.text = "%" if percent else "m"
	amount.text = String.num(value, 1 if not percent else 0)
	# Anything that is not a number keeps the last valid value.
	amount.text_changed.connect(func(typed: String) -> void:
		if typed.is_valid_float():
			value = clampf(typed.to_float(), 0.0, top))
	operator.pressed.connect(func() -> void:
		greater = not greater
		operator.text = ">" if greater else "<")
	operator.text = ">" if greater else "<"
	$Row/Label.text = NAMES[attribute]


func on_dropped() -> void:
	operator.show()
	amount.show()
	unit.show()


func evaluate(context: ProgramContext) -> bool:
	var reading := read(context)
	return reading > value if greater else reading < value


func describe(context: ProgramContext) -> String:
	var reading := read(context)
	var decimals := 0 if attribute in [Attribute.HP, Attribute.ALLY_HP] else 1
	var shown := "none" if reading == INF else String.num(reading, decimals) + unit.text
	return "%s %s %s %s%s" % [NAMES[attribute], shown, ">" if greater else "<", String.num(value, decimals), unit.text]


## Current value of the attribute. Distances are INF when there is nothing to measure to,
## so "< x" is false and "> x" is true.
func read(context: ProgramContext) -> float:
	var actor := context.character
	if actor == null:
		return INF
	if attribute == Attribute.HP:
		return health_percent(context)
	var nearest := INF
	if attribute == Attribute.ALLY_HP:
		# The most hurt ally still standing; none when you fight alone.
		for ally: Character in actor.get_tree().get_nodes_in_group("players"):
			if ally != actor and not ally.is_dead:
				nearest = minf(nearest, 100.0 * ally.currentHealth / ally.maxHealth)
		return nearest
	if attribute == Attribute.FALLEN_ALLY_DISTANCE:
		for ally: Character in actor.get_tree().get_nodes_in_group("players"):
			if ally != actor and ally.is_dead:
				nearest = minf(nearest, actor.global_position.distance_to(ally.global_position))
		return nearest
	for enemy: Enemy in actor.get_tree().get_nodes_in_group("enemies"):
		if enemy.dying or (attribute == Attribute.CHILLED_DISTANCE and enemy.slow_time <= 0.0):
			continue
		nearest = minf(nearest, actor.global_position.distance_to(enemy.global_position))
	return nearest
