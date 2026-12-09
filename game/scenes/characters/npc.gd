## RUN: a person in a 3D scene: a body, one of the character candidates as its look, and simple
## behaviour. Modes: "still" (stands or sits), "patrol" (walks between points), "violent"
## (the movement toy's violent patron: chases you, loses you when it can't see you, holds you up
## when it catches you). Numbers are placeholders.
class_name Npc
extends CharacterBody3D

signal caught_player

var look: CharacterModel
var mode := "still"
var seated := false
var height := 1.75
var chase_speed := 3.2        ## placeholder
var patrol_speed := 0.9
var points: Array = []        ## patrol points (world)
var point_i := 0
var pause := 0.0
var target_yaw := 0.0         ## where it faces when still
var player: Node3D
var home: Transform3D
var _last_seen := Vector3.ZERO
var _lost_t := 0.0


static func make(char_id: String, at: Vector3, yaw: float, p_seated := false, scale_h := 1.0) -> Npc:
	var n := Npc.new()
	n.position = at
	n.rotation.y = yaw
	n.target_yaw = yaw
	n.seated = p_seated
	n.look = CharacterModel.make(char_id)
	n.look.seated = p_seated
	n.look.scale = Vector3.ONE * scale_h
	n.height = (1.15 if p_seated else 1.75) * scale_h
	return n


func _ready() -> void:
	home = global_transform
	collision_layer = 1
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.22
	cap.height = maxf(height, 0.5)
	cs.shape = cap
	cs.position.y = height / 2.0
	add_child(cs)
	if look.get_parent() == null:
		add_child(look)
	look.follow = self


func eye() -> Vector3:
	return global_position + Vector3(0, height - 0.12, 0)


func make_violent(p: Node3D) -> void:
	player = p
	mode = "violent"
	look.stand()
	_last_seen = p.global_position
	_lost_t = 0.0


func calm_down() -> void:
	mode = "still"
	look.release()
	global_transform = home
	velocity = Vector3.ZERO
	if seated:
		look.sit()
	target_yaw = home.basis.get_euler().y


func start_holding() -> void:
	mode = "holding"
	velocity = Vector3.ZERO
	look.grab()


func can_see(p: Node3D, reach := 20.0) -> bool:
	if p == null or p.get("hidden"):
		return false
	var space := get_world_3d().direct_space_state
	var head: Vector3 = p.call("eye_position") if p.has_method("eye_position") else p.global_position + Vector3(0, 1.5, 0)
	if eye().distance_to(head) > reach:
		return false
	for pt in [head, p.global_position + Vector3(0, 0.8, 0)]:
		var q := PhysicsRayQueryParameters3D.create(eye(), pt)
		q.exclude = [get_rid(), (p as CollisionObject3D).get_rid()]
		if space.intersect_ray(q).is_empty():
			return true
	return false


func _physics_process(delta: float) -> void:
	match mode:
		"violent":
			_chase(delta)
		"patrol":
			_patrol(delta)
		"still":
			velocity = Vector3.ZERO
			rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-5.0 * delta))


func _walk_to(to: Vector3, speed: float, delta: float) -> bool:
	var d := to - global_position
	d.y = 0.0
	if d.length() < 0.3:
		velocity.x = 0.0
		velocity.z = 0.0
		return true
	var dir := d.normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-8.0 * delta))
	move_and_slide()
	return false


func _patrol(delta: float) -> void:
	if points.is_empty():
		return
	if pause > 0.0:
		pause -= delta
		velocity = Vector3.ZERO
		return
	if _walk_to(points[point_i], patrol_speed, delta):
		point_i = (point_i + 1) % points.size()
		pause = 1.6


func _chase(delta: float) -> void:
	if can_see(player):
		_last_seen = player.global_position
		_lost_t = 0.0
	else:
		_lost_t += delta
	if _lost_t >= 5.0:
		calm_down()
		return
	_walk_to(_last_seen, chase_speed, delta)
	if _lost_t == 0.0 and global_position.distance_to(player.global_position) < 1.0:
		caught_player.emit()
