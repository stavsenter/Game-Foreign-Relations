## A faceless figure in the north room that sweeps a sight cone. Toys ask it "can you see this point?".
## It never moves or attacks: it only gives peeking and hiding something to be afraid of.
extends Node3D

@export var sweep_deg := 55.0
@export var sweep_period := 7.0
@export var cone_deg := 38.0
@export var sight_range := 16.0

## 0..1, set by the toy. Drives the face glow and, above 0.6, makes it turn toward `focus`.
var alert := 0.0
var focus := Vector3.ZERO
var _base_yaw := 0.0
var _t := 0.0
var _face_mat: StandardMaterial3D

func _ready() -> void:
	_base_yaw = rotation.y
	var body := CSGCylinder3D.new()
	body.radius = 0.22
	body.height = 1.7
	body.sides = 6
	body.position.y = 0.85
	body.material = _mat(Color(0.08, 0.08, 0.09))
	add_child(body)
	var head := CSGSphere3D.new()
	head.radius = 0.17
	head.radial_segments = 6
	head.rings = 4
	head.position.y = 1.85
	head.scale = Vector3(1, 1.3, 1)
	head.material = body.material
	add_child(head)
	var face := CSGBox3D.new()
	face.size = Vector3(0.16, 0.1, 0.02)
	face.position = Vector3(0, 1.88, -0.17)
	_face_mat = _mat(Color(0.7, 0.68, 0.6))
	_face_mat.emission_enabled = true
	_face_mat.emission = Color(0.7, 0.68, 0.6)
	_face_mat.emission_energy_multiplier = 0.3
	face.material = _face_mat
	add_child(face)

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if alert > 0.6:
		var to := focus - global_position
		var target := atan2(-to.x, -to.z)
		rotation.y = lerp_angle(rotation.y, target, 1.0 - exp(-3.0 * delta))
	else:
		_t += delta
		var target := _base_yaw + deg_to_rad(sweep_deg) * sin(TAU * _t / sweep_period)
		rotation.y = lerp_angle(rotation.y, target, 1.0 - exp(-4.0 * delta))
	_face_mat.emission = Color(0.7, 0.68, 0.6).lerp(Color(1.0, 0.15, 0.1), alert)
	_face_mat.emission_energy_multiplier = 0.3 + alert * 3.0

func eye() -> Vector3:
	return global_position + Vector3(0, 1.85, 0)

## True if `point` is inside the cone, in range, and nothing solid is in the way.
func sees(point: Vector3, exclude: Array[RID]) -> bool:
	var from := eye()
	var to := point - from
	if to.length() > sight_range:
		return false
	var fwd := -global_transform.basis.z
	var flat_to := Vector3(to.x, 0, to.z)
	if flat_to.length() < 0.01 or fwd.angle_to(flat_to) > deg_to_rad(cone_deg):
		return false
	var q := PhysicsRayQueryParameters3D.create(from, point)
	q.exclude = exclude
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m
