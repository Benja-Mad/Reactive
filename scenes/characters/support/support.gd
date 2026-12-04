class_name Support
extends Character

@export var ice_shard_scene: PackedScene
@onready var marker_3d: Marker3D = $Marker3D
@onready var ice_shard_spawner: MultiplayerSpawner = $IceShardSpawner

var facing_dir: Vector3 = Vector3.RIGHT


func _ready() -> void:
	super._ready()
	ice_shard_spawner.spawn_function = _spawn_ice_shard


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var input_dir: Vector2 = input_synchronizer.move_input
	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction.length() > 0:
		facing_dir = direction


func cast_bolt(action: Statics.Action, _pierce := false) -> void:
	cast_animation(&"Ice", 0.18)
	for direction in bolt_directions(facing_dir, action):
		ice_shard_spawner.spawn({
			"pos": global_position + direction * marker_3d.position.x + Vector3.UP * marker_3d.position.y,
			"facing_dir": direction,
			"action": action,
		})


func _spawn_ice_shard(data: Dictionary) -> Node:
	var scene := ice_shard_scene
	if scene == null:
		scene = load("res://scenes/abilities/ice_shard.tscn")
	if scene == null:
		return null
	var shard_inst: Node3D = scene.instantiate()
	shard_inst.direction = data.facing_dir
	shard_inst.action = data.get("action", Statics.Action.BURST)
	shard_inst.position = data.pos
	shard_inst.set_multiplayer_authority(get_multiplayer_authority())
	return shard_inst
