@tool
extends Node3D
## KitBash3D Neo City pieces laid along one street. The playable strip runs x ±36, z -11..12.

const MD_A := preload("res://scenes/environment/neo_city/md_a.gltf")
const MD_B := preload("res://scenes/environment/neo_city/md_b.gltf")
const MD_C := preload("res://scenes/environment/neo_city/md_c.gltf")
const LG_A := preload("res://scenes/environment/neo_city/lg_a.gltf")
const LG_B := preload("res://scenes/environment/neo_city/lg_b.gltf")
const LG_C := preload("res://scenes/environment/neo_city/lg_c.gltf")
const LAMP := preload("res://scenes/environment/neo_city/sm_lamp.gltf")
const CART := preload("res://scenes/environment/neo_city/sm_cart.gltf")
const KIOSK := preload("res://scenes/environment/neo_city/sm_kiosk.gltf")
const TREE_A := preload("res://scenes/environment/neo_city/sm_tree_a.gltf")
const TREE_B := preload("res://scenes/environment/neo_city/sm_tree_b.gltf")


const BACK_FRONT := -11.0 # property line of the far side of the street
const FRONT_EDGE := 12.0
const SIDE := 36.0


func _ready() -> void:
	for child in get_children():
		child.queue_free()
	# Far side of the street. The gap at x ≈ 6.5 is the alley enemies walk out of.
	_place(MD_A, Vector3(-11.0, 0, BACK_FRONT), 0.0, true)
	_place(MD_B, Vector3(21.5, 0, BACK_FRONT), 0.0, true)
	_place(MD_C, Vector3(-61.5, 0, BACK_FRONT), 0.0, true)
	# Skyline behind the block.
	_place(LG_B, Vector3(-28, 0, -48), 0.0, false)
	_place(LG_C, Vector3(14, 0, -44), 0.0, false)
	_place(LG_A, Vector3(58, 0, -40), 0.0, false)
	# Street furniture.
	for x: float in [-30.0, -14.0, 2.0, 18.0, 34.0]:
		_place(LAMP, Vector3(x, 0, -6.6), 0.0, false)
	# Street trees between the lamps; the canopies lean over the far kerb and soften the facades.
	for i in 4:
		_place(TREE_A if i % 2 == 0 else TREE_B, Vector3([-22.0, -4.0, 14.0, 27.0][i], 0, -2.5), i * 1.7, false)
	_place(KIOSK, Vector3(-27.5, 0, -6.4), 0.0, true)
	_place(CART, Vector3(15.0, 0, 9.0), PI, true)
	# The same barriers that close the street ends cordon the near side. They stand 2 m past the
	# kerb so they never cover the feet of someone fighting at the edge.
	for i in 36:
		_prop("sm_a_concretebarrier", Vector3(-SIDE + 1.0 + i * 2.05, 0, FRONT_EDGE + 2.6), PI / 2, false)
	_wiring()
	# Alley mouth: a street repair stall built from the food cart's and kiosk's loose parts.
	_prop("sm_c_neonsignc", Vector3(4.3, 0, -11.0), 0.0, true)
	_prop("sm_b_computers", Vector3(2.0, 0, -10.6), 0.0, true)
	_prop("sm_b_fridgeb", Vector3(9.6, 0, -10.8), 0.0, true)
	_prop("sm_c_cratesa", Vector3(12.4, 0, -10.4), 0.0, true)
	_prop("sm_c_pipes", Vector3(20.5, 0, -11.4), 0.0, false)
	# MD_B's ground floor sits at z ≈ -12.5.
	_prop("sm_c_neonsignb", Vector3(24.0, 3.2, -12.2), 0.0, false)
	_prop("sm_c_ac", Vector3(16.0, 3.6, -11.6), 0.0, false)
	# Services on MD_A's facade.
	_prop("sm_c_ac", Vector3(-6.0, 3.8, -11.3), 0.0, false)
	_prop("sm_c_pipes", Vector3(-24.5, 0, -11.2), 0.0, false)
	# Near sidewalk: the cart becomes a proper stall, and a second low pile sits at the west end.
	# Everything here is under 1.7 m so it never hides a whole fighter standing behind it.
	_prop("sm_b_bbq", Vector3(18.6, 0, 9.6), PI, true)
	_prop("sm_b_fridgea", Vector3(11.2, 0, 9.8), PI, true)
	_prop("sm_c_cratesa", Vector3(20.8, 0, 10.6), PI * 0.9, true)
	_prop("sm_c_cratesa", Vector3(-21.0, 0, 10.4), 0.4, true)
	_prop("sm_b_fridgeb", Vector3(-18.2, 0, 10.8), PI, true)
	_prop("sm_b_computers", Vector3(-24.0, 0, 10.9), PI, true)
	# Jersey barriers closing both ends of the street: why nobody walks past x = ±36.
	for side: float in [-SIDE - 0.3, SIDE + 0.3]:
		for i in 11:
			_prop("sm_a_concretebarrier", Vector3(side, 0, -9.5 + i * 2.05), 0.0, false)
	# Invisible bounds: the side streets and the near kerb.
	_wall(Vector3(-SIDE, 2, 0), Vector3(0.3, 4, 26))
	_wall(Vector3(SIDE, 2, 0), Vector3(0.3, 4, 26))
	_wall(Vector3(0, 2, FRONT_EDGE), Vector3(SIDE * 2, 4, 0.3))


## Overhead lines on the far side only (anything strung over the road would cross the fight):
## lamp to lamp, lamps up to the facades, and a dense web over the alley the enemies use.
## Fixed seed, so every peer sees the same tangle.
func _wiring() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lamps: Array[Vector3] = []
	for x: float in [-30.0, -14.0, 2.0, 18.0, 34.0]:
		lamps.append(Vector3(x, 5.6, -7.6))
	for i in lamps.size() - 1:
		for k in rng.randi_range(2, 4):
			var drop := Vector3(0, -rng.randf_range(0.0, 0.6), 0)
			_cable(tool, lamps[i] + drop, lamps[i + 1] + drop, rng.randf_range(0.4, 1.2), rng.randf_range(0.018, 0.035))
	for lamp in lamps:
		for k in rng.randi_range(1, 3):
			var wall := Vector3(lamp.x + rng.randf_range(-7.0, 7.0), rng.randf_range(6.5, 10.5), BACK_FRONT - 0.2)
			_cable(tool, lamp + Vector3(0, rng.randf_range(-0.5, 0.2), 0), wall, rng.randf_range(0.5, 1.4), rng.randf_range(0.02, 0.035))
	# The alley between MD_A (ends x ≈ 4.9) and MD_B (starts x ≈ 8.1).
	for k in 9:
		var y := rng.randf_range(6.0, 13.0)
		var z := BACK_FRONT - rng.randf_range(0.5, 6.0)
		_cable(tool, Vector3(4.6, y, z), Vector3(8.4, y + rng.randf_range(-1.5, 1.5), z + rng.randf_range(-2.0, 2.0)), rng.randf_range(0.3, 1.1), rng.randf_range(0.02, 0.05))
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.07, 0.07, 0.08)
	rubber.roughness = 0.85
	tool.set_material(rubber)
	var lines := MeshInstance3D.new()
	lines.mesh = tool.commit()
	add_child(lines)


## One sagging cable from a to b as a thin four-sided tube; `sag` is the drop at mid-span.
func _cable(tool: SurfaceTool, a: Vector3, b: Vector3, sag: float, radius: float) -> void:
	const STEPS := 18
	var ring: Array[PackedVector3Array] = []
	var side := (b - a).cross(Vector3.UP).normalized()
	for i in STEPS + 1:
		var t := float(i) / STEPS
		var at := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		var up := Vector3.UP
		ring.append(PackedVector3Array([at + side * radius, at + up * radius, at - side * radius, at - up * radius]))
	for i in STEPS:
		for j in 4:
			var j2 := (j + 1) % 4
			tool.add_vertex(ring[i][j]); tool.add_vertex(ring[i + 1][j]); tool.add_vertex(ring[i + 1][j2])
			tool.add_vertex(ring[i][j]); tool.add_vertex(ring[i + 1][j2]); tool.add_vertex(ring[i][j2])


func _prop(file: String, at: Vector3, yaw: float, solid: bool) -> void:
	_place(load("res://scenes/environment/neo_city/props/p_%s.gltf" % file), at, yaw, solid)


## Places `scene` so its footprint is centred on x, its front face sits on z and its base on y.
func _place(scene: PackedScene, at: Vector3, yaw: float, solid: bool) -> Node3D:
	var piece := scene.instantiate() as Node3D
	add_child(piece)
	piece.rotation.y = yaw
	_cover_logos(piece)
	var box := _bounds(piece)
	piece.position = Vector3(at.x - box.get_center().x, at.y - box.position.y, at.z - box.end.z)
	if solid:
		var foot := AABB(box.position + piece.position, box.size)
		_wall(Vector3(foot.get_center().x, 2.0, foot.get_center().z), Vector3(foot.size.x, 4.0, foot.size.z))
	return piece


## The pack's banner texture carries the KitBash3D logo; the banners stay, as plain cloth.
## Emissive parts get pushed so they still read as lit in daylight.
func _cover_logos(piece: Node3D) -> void:
	for mesh: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.mesh.surface_get_material(i)
			if mat and mat.resource_name.contains("BannerA"):
				mesh.set_surface_override_material(i, _cloth())
			elif mat is StandardMaterial3D and (mat as StandardMaterial3D).emission_enabled:
				# The pack's light boxes and tubes are tuned for night renders; in daylight they read as paint.
				var lit := mat.duplicate() as StandardMaterial3D
				lit.emission_energy_multiplier *= 4.0
				mesh.set_surface_override_material(i, lit)


var _cloth_mat: StandardMaterial3D

func _cloth() -> StandardMaterial3D:
	if _cloth_mat == null:
		_cloth_mat = StandardMaterial3D.new()
		_cloth_mat.albedo_color = Color(0.42, 0.1, 0.08)
		_cloth_mat.roughness = 0.95
	return _cloth_mat


func _bounds(piece: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mesh: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
		var local := piece.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		box = local if first else box.merge(local)
		first = false
	# Rotation about Y is applied after measuring, so express the box in the parent frame.
	return Transform3D(Basis(Vector3.UP, piece.rotation.y), Vector3.ZERO) * box


func _wall(centre: Vector3, extent: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = extent
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	body.position = centre
