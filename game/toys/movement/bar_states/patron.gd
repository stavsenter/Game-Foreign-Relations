## A gray-box patron. Sits (or stands) still and can be talked to.
## The one in group "bar_violent" can be made hostile (placeholder trigger: P in the toy):
## it stands up and chases the player, loses them when it can't see them, and returns to its seat.
## When it catches the player it holds them up in front of it (arms out) while the toy asks
## what the player does (Stav: he's deciding whether to let you go, choke you out or turn you in).
extends CharacterBody3D

signal caught_player

var seated := true
var hostile := false
var holding := false
var chase_speed := 3.2   ## placeholder
var player: CharacterBody3D
var _home := Vector3.ZERO
var _home_yaw := 0.0
var _last_seen := Vector3.ZERO
var _lost_t := 0.0
var _h := 1.75
var _cap: CapsuleShape3D
var _cs: CollisionShape3D
var _body: MeshInstance3D
var _head: MeshInstance3D
var _nose: MeshInstance3D
var _arms: Node3D
var _head_mat: StandardMaterial3D
var _was_seated := true

func _ready() -> void:
	_home = global_position
	_home_yaw = rotation.y
	_was_seated = seated
	var cloth := _mat(Color(0.2, 0.19, 0.18))
	_head_mat = _mat(Color(0.45, 0.4, 0.36))
	_cs = CollisionShape3D.new()
	_cap = CapsuleShape3D.new()
	_cap.radius = 0.28
	_cs.shape = _cap
	add_child(_cs)
	_body = MeshInstance3D.new()
	var bm := CapsuleMesh.new()
	bm.radius = 0.26
	bm.radial_segments = 6
	bm.rings = 2
	_body.mesh = bm
	_body.material_override = cloth
	add_child(_body)
	_head = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.14
	sm.height = 0.3
	sm.radial_segments = 6
	sm.rings = 3
	_head.mesh = sm
	_head.material_override = _head_mat
	add_child(_head)
	_nose = MeshInstance3D.new()
	var nb := BoxMesh.new()
	nb.size = Vector3(0.05, 0.05, 0.08)
	_nose.mesh = nb
	_nose.material_override = _head_mat
	add_child(_nose)
	_arms = Node3D.new()
	for side in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		var am := BoxMesh.new()
		am.size = Vector3(0.1, 0.1, 0.6)
		arm.mesh = am
		arm.material_override = cloth
		arm.position = Vector3(side * 0.2, 0, -0.3)
		_arms.add_child(arm)
	_arms.visible = false
	add_child(_arms)
	_set_height(1.15 if seated else 1.75)

func _set_height(h: float) -> void:
	_h = h
	_cap.height = h
	_cs.position.y = h / 2.0
	(_body.mesh as CapsuleMesh).height = h - 0.25
	_body.position.y = (h - 0.25) / 2.0
	_head.position.y = h - 0.05
	_nose.position = Vector3(0, h - 0.05, -0.15)
	_arms.position.y = h - 0.4

func eye() -> Vector3:
	return global_position + Vector3(0, _h - 0.05, 0)

func make_hostile(p: CharacterBody3D) -> void:
	player = p
	hostile = true
	holding = false
	seated = false
	_set_height(1.75)
	_last_seen = p.global_position
	_lost_t = 0.0
	_head_mat.albedo_color = Color(0.6, 0.2, 0.15)

func start_holding() -> void:
	hostile = false
	holding = true
	velocity = Vector3.ZERO
	_arms.visible = true

func calm_down() -> void:
	hostile = false
	holding = false
	seated = _was_seated
	_arms.visible = false
	velocity = Vector3.ZERO
	global_position = _home
	rotation.y = _home_yaw
	_set_height(1.15 if seated else 1.75)
	_head_mat.albedo_color = Color(0.45, 0.4, 0.36)

func can_see_player() -> bool:
	if player == null or player.get("hidden"):
		return false
	var space := get_world_3d().direct_space_state
	for pt in [player.get_node("Head/Camera").global_position, player.global_position + Vector3(0, 0.8, 0)]:
		var q := PhysicsRayQueryParameters3D.create(eye(), pt)
		q.exclude = [get_rid(), player.get_rid()]
		if space.intersect_ray(q).is_empty():
			return true
	return false

func _physics_process(delta: float) -> void:
	if not hostile:
		return
	if can_see_player():
		_last_seen = player.global_position
		_lost_t = 0.0
	else:
		_lost_t += delta
	var target := _last_seen if _lost_t < 5.0 else _home
	var to := target - global_position
	to.y = 0.0
	if to.length() > 0.3:
		var dir := to.normalized()
		velocity.x = dir.x * chase_speed
		velocity.z = dir.z * chase_speed
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-8.0 * delta))
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		if _lost_t >= 5.0:
			calm_down()
			return
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta
	move_and_slide()
	if player and _lost_t == 0.0 and global_position.distance_to(player.global_position) < 1.0:
		caught_player.emit()

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m
