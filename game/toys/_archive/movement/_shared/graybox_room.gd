@tool
## Gray-box test room shared by every movement toy. Built in code so there's one place to change it.
##
## Layout (top view, north is -Z, player spawns at the south facing north):
##   SOUTH ROOM  spawn, table to hide under, knee-high wall, ramp + platform, crates, locker on the west wall
##   PARTITION   at z = -4 with a doorway (x -2..-0.8) and a knee-high crawl vent (x -10..-9)
##   NORTH ROOM  the Watcher (sweeps a sight cone toward the doorway), pillars, a dark north-west corner
##   CORRIDOR    20 m straight lane down the east side, open at both ends, flickering light (sprint lane)
extends Node3D

const C := preload("res://toys/_archive/movement/_shared/mv_common.gd")
const WatcherScript := preload("res://toys/_archive/movement/_shared/watcher.gd")

var mat_floor: Material
var mat_wall: Material
var mat_prop: Material
var mat_dark: Material
var flicker_lights: Array[OmniLight3D] = []
var _t := 0.0

func _ready() -> void:
	if get_child_count() > 0:
		return
	mat_floor = C.checker(Color(0.32, 0.31, 0.29), Color(0.26, 0.25, 0.23))
	mat_wall = C.checker(Color(0.42, 0.41, 0.38), Color(0.37, 0.36, 0.33), 2.0)
	mat_prop = C.checker(Color(0.45, 0.33, 0.22), Color(0.38, 0.27, 0.18), 8.0)
	mat_dark = C.flat(Color(0.18, 0.18, 0.2))
	_environment()
	_shell()
	_partition()
	_south_room()
	_north_room()
	_lights()

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	for l in flicker_lights:
		var n := sin(_t * 23.0) * sin(_t * 7.3 + 1.0)
		l.light_energy = 0.9 if n > -0.85 else 0.05

# --- building helpers -------------------------------------------------------

func box(size: Vector3, center: Vector3, mat: Material, collide := true, rot_deg := Vector3.ZERO) -> CSGBox3D:
	var b := CSGBox3D.new()
	b.size = size
	b.position = center
	b.rotation_degrees = rot_deg
	b.material = mat
	b.use_collision = collide
	add_child(b)
	return b

func zone(name_: String, size: Vector3, center: Vector3, visibility: float, needs_crouch: bool) -> Area3D:
	var a := Area3D.new()
	a.name = name_
	a.position = center
	a.monitorable = false
	a.add_to_group("mv_hide_zone")
	a.set_meta("visibility", visibility)
	a.set_meta("needs_crouch", needs_crouch)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	a.add_child(cs)
	add_child(a)
	return a

func omni(pos: Vector3, color: Color, energy: float, range_: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_
	l.omni_attenuation = 1.4
	l.shadow_enabled = true
	add_child(l)
	box(Vector3(0.25, 0.08, 0.25), pos + Vector3(0, 0.25, 0), C.flat(color, 3.0), false)
	return l

# --- the room ---------------------------------------------------------------

func _environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.022)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.3, 0.33)
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.05, 0.055)
	env.fog_density = 0.03
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)

func _shell() -> void:
	box(Vector3(24.8, 0.2, 24.8), Vector3(0, -0.1, 0), mat_floor)
	box(Vector3(24.8, 0.2, 24.8), Vector3(0, 3.7, 0), mat_wall)
	box(Vector3(24.8, 3.6, 0.4), Vector3(0, 1.8, -12.2), mat_wall)
	box(Vector3(24.8, 3.6, 0.4), Vector3(0, 1.8, 12.2), mat_wall)
	box(Vector3(0.4, 3.6, 24), Vector3(-12.2, 1.8, 0), mat_wall)
	box(Vector3(0.4, 3.6, 24), Vector3(12.2, 1.8, 0), mat_wall)
	# corridor wall: lane x 9.65..12, open at both ends
	box(Vector3(0.3, 3.6, 20), Vector3(9.5, 1.8, 0), mat_wall)

func _partition() -> void:
	box(Vector3(2, 3.6, 0.3), Vector3(-11, 1.8, -4), mat_wall)
	# crawl vent x -10..-9, 1.1 m high, 1.6 m deep
	box(Vector3(1, 2.5, 0.3), Vector3(-9.5, 2.35, -4), mat_wall)
	box(Vector3(1.3, 0.2, 1.6), Vector3(-9.5, 1.2, -4), mat_dark)
	box(Vector3(0.15, 1.1, 1.6), Vector3(-10.07, 0.55, -4), mat_dark)
	box(Vector3(0.15, 1.1, 1.6), Vector3(-8.93, 0.55, -4), mat_dark)
	box(Vector3(7, 3.6, 0.3), Vector3(-5.5, 1.8, -4), mat_wall)
	# doorway x -2..-0.8, 2.2 m high
	box(Vector3(1.2, 1.4, 0.3), Vector3(-1.4, 2.9, -4), mat_wall)
	box(Vector3(10.15, 3.6, 0.3), Vector3(4.275, 1.8, -4), mat_wall)

func _south_room() -> void:
	# table you can crouch under (1.0 m clearance)
	box(Vector3(2.2, 0.08, 1.2), Vector3(-5, 1.06, 8), mat_prop)
	for p in [Vector2(-6.0, 7.5), Vector2(-4.0, 7.5), Vector2(-6.0, 8.5), Vector2(-4.0, 8.5)]:
		box(Vector3(0.08, 1.02, 0.08), Vector3(p.x, 0.51, p.y), mat_prop)
	zone("UnderTable", Vector3(2.0, 1.0, 1.0), Vector3(-5, 0.5, 8), 0.15, true)
	# knee-high wall to crouch behind
	box(Vector3(4, 1.0, 0.3), Vector3(-6, 0.5, 3), mat_wall)
	# platform + 18 degree ramp
	box(Vector3(3, 1.2, 3), Vector3(7.5, 0.6, 9.5), mat_wall)
	box(Vector3(3, 0.2, 3.9), Vector3(7.5, 0.5, 6.15), mat_floor, true, Vector3(-18, 0, 0))
	# crates
	box(Vector3(0.6, 0.6, 0.6), Vector3(2, 0.3, 4), mat_prop)
	box(Vector3(0.6, 0.6, 0.6), Vector3(2.7, 0.3, 4.4), mat_prop, true, Vector3(0, 20, 0))
	box(Vector3(0.6, 0.6, 0.6), Vector3(-9, 0.3, 10), mat_prop)
	box(Vector3(0.6, 0.6, 0.6), Vector3(-9, 0.9, 10), mat_prop, true, Vector3(0, 35, 0))
	_locker()

func _locker() -> void:
	# hollow locker on the west wall, door facing east, with slits at standing eye height
	var x0 := -11.6
	box(Vector3(0.05, 2.1, 0.9), Vector3(-11.93, 1.05, 0), mat_dark)
	box(Vector3(0.7, 2.1, 0.05), Vector3(x0, 1.05, 0.425), mat_dark)
	box(Vector3(0.7, 2.1, 0.05), Vector3(x0, 1.05, -0.425), mat_dark)
	box(Vector3(0.7, 0.05, 0.9), Vector3(x0, 2.08, 0), mat_dark)
	var door_x := -11.27
	box(Vector3(0.04, 1.40, 0.8), Vector3(door_x, 0.70, 0), mat_dark)
	for y in [1.48, 1.60, 1.72]:
		box(Vector3(0.04, 0.08, 0.8), Vector3(door_x, y, 0), mat_dark)
	box(Vector3(0.04, 0.30, 0.8), Vector3(door_x, 1.95, 0), mat_dark)
	var marker := Node3D.new()
	marker.name = "Locker"
	marker.position = Vector3(x0, 0, 0)
	marker.add_to_group("mv_locker")
	marker.set_meta("inside", Vector3(x0, 0, 0))
	marker.set_meta("front", Vector3(-10.6, 0, 0))
	marker.set_meta("yaw", -PI / 2.0)
	add_child(marker)

func _north_room() -> void:
	for p in [Vector2(-3, -8), Vector2(2, -6), Vector2(-7, -9)]:
		box(Vector3(0.6, 3.6, 0.6), Vector3(p.x, 1.8, p.y), mat_wall)
	box(Vector3(2, 0.9, 0.6), Vector3(0, 0.45, -10.5), mat_prop)
	zone("DarkCorner", Vector3(5, 3, 5), Vector3(-9.5, 1.5, -9.5), 0.35, false)
	var w := Node3D.new()
	w.name = "Watcher"
	w.set_script(WatcherScript)
	w.position = Vector3(4, 0, -9)
	# face the doorway
	var to_door := Vector3(-1.4, 0, -4) - w.position
	w.rotation.y = atan2(-to_door.x, -to_door.z)
	w.add_to_group("mv_watcher")
	add_child(w)

func _lights() -> void:
	omni(Vector3(-1, 3.2, 6), Color(1.0, 0.85, 0.65), 1.0, 11.0)
	omni(Vector3(6, 3.2, 9), Color(1.0, 0.85, 0.65), 0.6, 6.0)
	omni(Vector3(4, 3.2, -8.5), Color(0.75, 0.8, 0.9), 1.3, 7.0)
	flicker_lights.append(omni(Vector3(10.8, 3.2, 0), Color(0.8, 0.9, 0.75), 0.9, 7.0))
	omni(Vector3(10.8, 3.2, -9), Color(0.8, 0.9, 0.75), 0.5, 5.0)
	omni(Vector3(-1.4, 3.2, -2.5), Color(1.0, 0.85, 0.65), 0.6, 5.0)
