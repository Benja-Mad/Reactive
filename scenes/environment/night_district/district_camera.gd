extends Camera3D
## Translation-only follow. The player's existing authority still chooses the active camera.
## A shallow oblique view reveals the depth of the market stalls.
@export_range(12.0, 30.0, 0.5) var view_height: float = 17.5
@export_range(20.0, 65.0, 1.0) var pitch_degrees: float = 24.0
@export var follow_speed: float = 7.0
@export var dead_zone: Vector2 = Vector2(0.7, 0.5)
## Where the view centre may go (x, z): keeps the frame on the block instead of the empty cross streets.
@export var limit := Rect2(-22.0, -30.0, 44.0, 32.0)

var _target: Node3D
var _center: Vector3
var _offset: Vector3

func _ready() -> void:
	_target = get_parent() as Node3D
	if _target == null:
		return
	set_as_top_level(true)
	projection = Camera3D.PROJECTION_ORTHOGONAL
	size = view_height
	near = 0.1
	far = 150.0
	rotation_degrees = Vector3(-pitch_degrees, -6.0, 0.0)
	_offset = global_basis.z * 32.0
	_center = Vector3(_target.global_position.x, 3.5, _target.global_position.z)
	# Move in whole scenery-pixel cells (see scenery_pixels.gdshader), or the street shimmers as it scrolls.
	var view_height_px := float(get_viewport().get(&"size").y) # Window or SubViewport pixels, not canvas units
	var cell := maxf(1.0, roundf(view_height_px / 540.0)) * size / view_height_px
	var along := global_basis.inverse() * (_center + _offset)
	along.x = snappedf(along.x, cell)
	along.y = snappedf(along.y, cell)
	global_position = global_basis * along

func _process(delta: float) -> void:
	if not current or not is_instance_valid(_target):
		return
	var desired := Vector3(_target.global_position.x, 3.5, _target.global_position.z)
	var distance := desired - _center
	var correction := Vector3(
		signf(distance.x) * maxf(absf(distance.x) - dead_zone.x, 0.0),
		0.0,
		signf(distance.z) * maxf(absf(distance.z) - dead_zone.y, 0.0))
	_center += correction * (1.0 - exp(-follow_speed * delta))
	_center.x = clampf(_center.x, limit.position.x, limit.end.x)
	_center.z = clampf(_center.z, limit.position.y, limit.end.y)
	# Move in whole scenery-pixel cells (see scenery_pixels.gdshader), or the street shimmers as it scrolls.
	var view_height_px := float(get_viewport().get(&"size").y) # Window or SubViewport pixels, not canvas units
	var cell := maxf(1.0, roundf(view_height_px / 540.0)) * size / view_height_px
	var along := global_basis.inverse() * (_center + _offset)
	along.x = snappedf(along.x, cell)
	along.y = snappedf(along.y, cell)
	global_position = global_basis * along
