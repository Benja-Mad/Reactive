extends CanvasLayer

@onready var code_list_btn: Button = $CodeListBtn
@onready var cast_timer: Timer = $CastTimer
@onready var code_list: Control = $CodeList
@onready var program_container: ProgramContainer = $PanelContainer/ScrollContainer/ProgramContainer
@onready var status_label: Label = $Status

## Points one cycle may spend. Statics holds the prices; an if costs its dearest branch.
const BUDGET := 6

var last_trace: String = "not run yet"
var last_step := last_trace
## Lámparas a los pies que se encienden hasta que corre el programa; solo las ve quien programa.
var cycle_ring: MeshInstance3D
var ring_paint: ShaderMaterial
var ring_flash: Tween



func _ready() -> void:
	var player: Node = get_parent()

	if not player.is_multiplayer_authority():
		visible = false
		set_process(false)
		return

	cast_timer.timeout.connect(_execute_program)
	code_list_btn.pressed.connect(_expand_code_list)
	_apply_role_filter()
	_show_status()
	_build_cycle_ring(player as Node3D)


func _build_cycle_ring(player: Node3D) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.1, 2.1)
	ring_paint = ShaderMaterial.new()
	ring_paint.shader = preload("res://scenes/characters/cycle_ring.gdshader")
	plane.material = ring_paint
	cycle_ring = MeshInstance3D.new()
	cycle_ring.mesh = plane
	cycle_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.add_child.call_deferred(cycle_ring)
	cycle_ring.position = Vector3.DOWN * 0.99 # just above the street for either character


func _apply_role_filter() -> void:
	var player: Statics.PlayerData = Game.instance.get_player(get_parent().get_multiplayer_authority())
	if player == null or player.role == Statics.Role.NONE:
		return
	_filter_node(code_list, player.role)


func _filter_node(node: Node, role: Statics.Role) -> void:
	for child in node.get_children():
		if child is AttackBlock:
			var block := child as AttackBlock
			block.visible = Statics.attack_allowed(block.attack, role)
			block.wear(role)
		else:
			_filter_node(child, role)


func _process(_delta: float) -> void:
	var character := get_parent() as Character
	cycle_ring.visible = character != null and not character.is_dead
	ring_paint.set_shader_parameter("progress", 1.0 - cast_timer.time_left / cast_timer.wait_time)
	if $Label.visible:
		$Label.text = "Budget %d / %d  ·  an if costs its dearest branch" % [BUDGET - budget_left(), BUDGET]


func budget_left() -> int:
	return BUDGET - program_container.cost()


func _show_status() -> void:
	status_label.text = "Last: %s" % last_step


func _execute_program() -> void:
	var character := get_parent() as Character
	if character == null or character.is_dead:
		return

	var context := ProgramContext.new(character)
	program_container.execute(context)
	last_trace = " · ".join(context.trace) if not context.trace.is_empty() else "empty program"
	last_step = context.trace[-1] if not context.trace.is_empty() else last_trace
	status_label.tooltip_text = last_trace
	_show_status()
	if not context.trace.is_empty():
		_flash_ring()


func _flash_ring() -> void:
	if ring_flash:
		ring_flash.kill()
	ring_flash = cycle_ring.create_tween()
	ring_flash.tween_method(func(v: float) -> void: ring_paint.set_shader_parameter("flash", v), 1.0, 0.0, 0.35)


func _expand_code_list() -> void:
	$SwitchSound.play()
	code_list.visible = not code_list.visible
	$PanelContainer.visible = code_list.visible
	$Label.visible = code_list.visible
	code_list_btn.text = "Close program   ×" if code_list.visible else "Program   +"
