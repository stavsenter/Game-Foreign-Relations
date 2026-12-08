extends Node3D
## A soldier who walks a beat, stops to look around, and stares when something is wrong.
## Visuals are built by toy_world.gd; this script is only behavior and sight.

var points: Array = []
var speed := 1.0
var pause_time := 3.5
var view_range := 16.0
var view_half_angle := 40.0
var alert := 0.0               # 0..1, shown as ? and !

var body: AnimatableBody3D
var mark: Label3D

var _i := 0
var _pause := 0.0
var _scan := 0.0
var _base_yaw := 0.0
var _focus: Node3D
var _focus_t := 0.0


func eye() -> Vector3:
	return global_position + Vector3(0.0, 1.6, 0.0)


func forward() -> Vector3:
	return -global_transform.basis.z


func look_at_target(n: Node3D, seconds: float) -> void:
	_focus = n
	_focus_t = maxf(_focus_t, seconds)


func is_staring() -> bool:
	return _focus_t > 0.0


## Line of sight with a view cone. exclude: RIDs the ray should ignore (the player).
func can_see(point: Vector3, space: PhysicsDirectSpaceState3D, exclude: Array) -> bool:
	var to := point - eye()
	if to.length() > view_range:
		return false
	if rad_to_deg(forward().angle_to(to)) > view_half_angle:
		return false
	return has_los(point, space, exclude)


## Line of sight in any direction (a flash is seen from the corner of the eye).
func has_los(point: Vector3, space: PhysicsDirectSpaceState3D, exclude: Array) -> bool:
	var q := PhysicsRayQueryParameters3D.create(eye(), point)
	var ex: Array[RID] = [body.get_rid()]
	for r in exclude:
		ex.append(r)
	q.exclude = ex
	return space.intersect_ray(q).is_empty()


func _turn_toward(p: Vector3, dt: float, rate: float) -> void:
	var d := p - global_position
	d.y = 0.0
	if d.length() < 0.01:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-dt * rate))


func _physics_process(dt: float) -> void:
	if _focus_t > 0.0 and is_instance_valid(_focus):
		_focus_t -= dt
		_turn_toward(_focus.global_position, dt, 6.0)
	elif _pause > 0.0:
		_pause -= dt
		_scan += dt
		rotation.y = lerp_angle(rotation.y, _base_yaw + sin(_scan * 0.9) * 0.9, 1.0 - exp(-dt * 2.0))
		if _pause <= 0.0 and points.size() > 0:
			_i = (_i + 1) % points.size()
	elif points.size() > 0:
		var target: Vector3 = points[_i]
		var to := target - global_position
		to.y = 0.0
		if to.length() < 0.1:
			_pause = pause_time
			_scan = 0.0
			_base_yaw = rotation.y
		else:
			global_position += to.normalized() * minf(speed * dt, to.length())
			_turn_toward(target, dt, 5.0)
	alert = move_toward(alert, 0.0, dt * 0.15)
	if mark:
		mark.text = "!" if alert > 0.75 else ("?" if alert > 0.3 else "")
