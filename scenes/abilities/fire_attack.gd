extends Area3D
## The bolt: a fire shot for Damage, an ice shard for Support. Its action decides how it travels.

const LIFE: PackedFloat32Array = [3.0, 6.0, 4.0, 3.0, 14.0, 3.0]
const TRAP_SIGHT := 3.5
const ORBIT_RADIUS := 1.7
const ORBIT_SPEED := 4.2
const TURN_RATE := 5.0

@export var speed : float = 10.0
## One budget point: a third of a blade's health.
@export var damage: int = 10
## Segundos que frena al enemigo al impactar (0 = no frena).
@export var slow_duration: float = 0.0

var direction : Vector3
var action: Statics.Action = Statics.Action.BURST
var spent := false
## A lance: goes through enemies, hitting each one once, instead of ending on the first.
var pierce := false
var struck: Array[Node3D] = []
var released := false # a trap bolt that has picked its target
var orbit := 0.0

func _ready() -> void:
	if pierce:
		scale = Vector3.ONE * 1.6
	orbit = atan2(direction.z, direction.x)
	_face()
	var muzzle := CombatFeedback.Burst.ICE_CAST if slow_duration > 0 else CombatFeedback.Burst.MUZZLE
	CombatFeedback.burst(self, muzzle, global_position + direction * 0.25, 1.20, 0.13)
	body_entered.connect(_on_body_entered)
	await get_tree().create_timer(LIFE[action]).timeout
	queue_free()

func _face() -> void:
	var flare := get_node_or_null("Flare") as Sprite3D
	if flare:
		flare.frame = SpriteHeading.from_motion(direction.x, direction.z, get_viewport().get_camera_3d())

func _nearest_enemy(reach: float) -> Node3D:
	var best: Node3D = null
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var gap := enemy.global_position.distance_to(global_position)
		if gap <= reach and (best == null or gap < best.global_position.distance_to(global_position)):
			best = enemy
	return best

func _aim_at(target: Node3D, weight: float) -> void:
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	if to_target.length() > 0.05:
		direction = direction.slerp(to_target.normalized(), weight).normalized()
		_face()

func _physics_process(delta: float) -> void:
	# The position is replicated: only the owner's copy steers.
	if not is_multiplayer_authority():
		return
	match action:
		Statics.Action.HOLD:
			return
		Statics.Action.TRAP:
			if not released:
				var prey := _nearest_enemy(TRAP_SIGHT)
				if prey == null:
					return
				_aim_at(prey, 1.0)
				released = true
		Statics.Action.CHASE:
			var prey := _nearest_enemy(INF)
			if prey:
				_aim_at(prey, minf(1.0, TURN_RATE * delta))
		Statics.Action.CARRY:
			var caster := get_tree().current_scene.get_node_or_null("Players/%d" % get_multiplayer_authority()) as Node3D
			if caster:
				orbit += ORBIT_SPEED * delta
				global_position = caster.global_position + Vector3(cos(orbit), 0.0, sin(orbit)) * ORBIT_RADIUS
			return
	global_position = global_position + speed * direction * delta

func _on_body_entered(body: Node3D) -> void:
	if spent or not is_multiplayer_authority():
		return
	if not body.is_in_group("enemies"):
		return
	if pierce:
		if not body in struck:
			struck.append(body)
			body.take_damage(damage, slow_duration)
		return
	spent = true
	body.take_damage(damage, slow_duration)
	queue_free()
