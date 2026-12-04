class_name Ring
extends Sprite3D
## One ring, three payloads, six actions. Fire burns enemies; mend heals and guard
## shields allies. The action decides where the ring goes and when it bites. Every peer draws it; only the caster's copy (`live`) deals damage.

enum Payload { FIRE, MEND, GUARD }
const RADIUS: PackedFloat32Array = [3.0, 2.2, 1.6, 2.0, 2.4, 5.0]
## Free actions last one program cycle (2 s); chase and carry are paid and last 3 s.
const LIFE: PackedFloat32Array = [0.36, 2.0, 3.0, 3.0, 14.0, 1.1]
# Per action: what each bite does, by payload. Lasting rings bite every TICK, so their totals are
# hold 4 bites, chase and carry 6. The yardstick: a budget point buys about 10 damage on one target
# (a bolt) or 5 on everything in a ring; healing follows the damage scale, a blade hits for 30.
const FIRE_DAMAGE: PackedInt32Array = [15, 4, 4, 4, 20, 15]
const MEND_HEAL: PackedInt32Array = [25, 6, 6, 6, 30, 25]
const GUARD_TIME: PackedFloat32Array = [2.5, 0.7, 0.7, 0.7, 3.5, 2.5]
const TICK := 0.5
const CHASE_SPEED := 4.5
const TRAP_ARM := 0.5
const ALLY_TRAP_ARM := 1.5 # long enough for the caster to step off it
const TRAP_TRIGGER := 1.1

var action: Statics.Action = Statics.Action.BURST
var payload: Payload = Payload.FIRE
var live := false
var caster: Character
var age := 0.0
var beat := 0.0
var struck: Array[Node] = []
static var sheets: Dictionary = {}
# Which source channel feeds red, green and blue: the one fire sheet recoloured per payload.
const CHANNELS := {Payload.MEND: [2, 0, 1], Payload.GUARD: [1, 1, 0]}


## Multiplying the orange sheet by a tint only gave mud, so the channels are reordered instead.
static func _sheet(fire: Texture2D, kind: Payload) -> Texture2D:
	if kind == Payload.FIRE:
		return fire
	var key := [fire, kind]
	if not sheets.has(key):
		var image := fire.get_image()
		image.convert(Image.FORMAT_RGBA8)
		var source := image.get_data()
		var bytes := source.duplicate()
		var order: Array = CHANNELS[kind]
		for i in range(0, bytes.size(), 4):
			for c in 3:
				bytes[i + c] = source[i + order[c]]
		sheets[key] = ImageTexture.create_from_image(
			Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, bytes))
	return sheets[key]


func helps_allies() -> bool:
	return payload in [Payload.MEND, Payload.GUARD]


func _ready() -> void:
	texture = _sheet(preload("res://materials/combat/wave.png"), payload)
	hframes = texture.get_width() / texture.get_height()
	axis = Vector3.AXIS_Y
	pixel_size = RADIUS[action] * 2.0 / texture.get_height()
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cue: AudioStream = preload("res://materials/combat/ignition.wav") if payload == Payload.FIRE else preload("res://materials/combat/ice_cast.wav")
	CombatFeedback.sound(self, cue, -7.5)
	if action == Statics.Action.BURST:
		_bite_within(RADIUS[action])
	_pose()


func _physics_process(delta: float) -> void:
	age += delta
	if age >= LIFE[action] or (action == Statics.Action.CARRY and (not is_instance_valid(caster) or caster.is_dead)):
		queue_free()
		return
	match action:
		Statics.Action.BURST, Statics.Action.CARRY:
			if is_instance_valid(caster):
				global_position = caster.ring_origin()
		Statics.Action.CHASE:
			var prey := _chase_target()
			if prey:
				var target := Vector3(prey.global_position.x, global_position.y, prey.global_position.z)
				global_position = global_position.move_toward(target, CHASE_SPEED * delta)
		Statics.Action.TRAP:
			if live and age >= (ALLY_TRAP_ARM if helps_allies() else TRAP_ARM) and _trap_sprung():
				caster.pop_ring.rpc(name)
				return
		Statics.Action.WIDEN:
			_bite_within(RADIUS[action] * age / LIFE[action], true)
	if action in [Statics.Action.HOLD, Statics.Action.CHASE, Statics.Action.CARRY]:
		beat -= delta
		if beat <= 0.0:
			beat = TICK
			_bite_within(RADIUS[action])
	_pose()


## Which frame of the fire ring shows, and how large: the sheet runs from spark to full ring to embers.
func _pose() -> void:
	var progress := age / LIFE[action]
	match action:
		Statics.Action.BURST, Statics.Action.WIDEN:
			frame = mini(hframes - 1, floori(progress * hframes))
			scale = Vector3.ONE * lerpf(0.22, 1.0, ease(progress, 0.3))
			modulate.a = 1.0 - smoothstep(0.6, 1.0, progress)
		Statics.Action.TRAP:
			# A banked ember until something steps on it.
			frame = 2 + (floori(age * 4.0) % 2)
			scale = Vector3.ONE * 0.45
			modulate.a = clampf(age / TRAP_ARM, 0.3, 0.85)
		_:
			frame = 5 + (floori(age * 12.0) % 5)
			modulate.a = minf(1.0, (LIFE[action] - age) / 0.3)


## Enemies for fire, living allies for mend and guard.
func _targets() -> Array[Node3D]:
	var found: Array[Node3D] = []
	if helps_allies():
		for ally: Character in get_tree().get_nodes_in_group("players"):
			if not ally.is_dead:
				found.append(ally)
	else:
		found.assign(get_tree().get_nodes_in_group("enemies"))
	return found


func _within(radius: float) -> Array[Node3D]:
	return _targets().filter(func(target: Node3D) -> bool:
		var offset := target.global_position - global_position
		offset.y = 0.0
		return offset.length() <= radius)


## Mend goes to whoever is most hurt; everything else goes to whoever is closest.
func _chase_target() -> Node3D:
	var best: Node3D = null
	var best_score := INF
	for target in _targets():
		var score := target.global_position.distance_squared_to(global_position)
		if payload == Payload.MEND:
			score = float(target.currentHealth) / float(target.maxHealth)
		elif payload == Payload.GUARD and target == caster:
			score += 1e6 # the caster only when nobody else is up
		if score < best_score:
			best = target
			best_score = score
	return best


func _trap_sprung() -> bool:
	for target in _within(TRAP_TRIGGER):
		if payload != Payload.MEND or target.currentHealth < target.maxHealth:
			return true
	return false


func _bite_within(radius: float, once := false) -> void:
	if not live:
		return
	for target in _within(radius):
		if once:
			if target in struck:
				continue
			struck.append(target)
		match payload:
			Payload.FIRE:
				target.take_damage(FIRE_DAMAGE[action])
			Payload.MEND:
				target.receive_heal.rpc(MEND_HEAL[action])
			Payload.GUARD:
				target.receive_guard.rpc(GUARD_TIME[action])


## A trap going off: the blast is drawn on every peer, the effect comes from the caster's copy.
func pop() -> void:
	var blast: CombatFeedback.Burst = [CombatFeedback.Burst.EJECT,
		CombatFeedback.Burst.HEAL, CombatFeedback.Burst.ICE_CAST][payload]
	CombatFeedback.burst(caster, blast, global_position + Vector3.UP * 0.5, 3.4, 0.45)
	_bite_within(RADIUS[action])
	queue_free()
