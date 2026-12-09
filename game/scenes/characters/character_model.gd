## RUN: one of the character candidates from the "Design potential NPCs and enemies" thread
## (8 characters, each with its own "wrong" twin; walk / run / grab animations).
## Exported from art/blender/characters/character_candidates_rigged.blend by export_characters_glb.py.
## None of them are canon yet: which candidate plays which role in the run is a placeholder cast.
## Faces -Z like every other Godot node. Animates itself from a body's velocity if `follow` is set.
class_name CharacterModel
extends Node3D

const DIR := "res://assets/models/characters/"
const IDS := ["npc_1_worker", "npc_2_gray_citizen", "soldier_1_rifle", "soldier_2_guard",
	"cultist_1_smiling", "cultist_2_poster_mask", "slasher_1_host", "slasher_2_sack"]

var id := ""
var wrong := false
var follow: CharacterBody3D       ## optional: pick walk / run / still from this body's speed
var run_above := 2.8               ## m/s
var walk_above := 0.15
var seated := false
var model: Node3D
var anim: AnimationPlayer
var skel: Skeleton3D
var _current := ""
var _grabbing := false


static func make(p_id: String, p_wrong := false) -> CharacterModel:
	var c := CharacterModel.new()
	c.id = p_id
	c.wrong = p_wrong
	return c


func _ready() -> void:
	_load()


func _load() -> void:
	if model:
		model.queue_free()
	var path := DIR + id + ("_wrong" if wrong else "") + ".glb"
	model = (load(path) as PackedScene).instantiate()
	model.rotation.y = PI   # Blender front (-Y) comes in facing +Z
	add_child(model)
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	anim = aps[0] if aps.size() else null
	var sks := model.find_children("*", "Skeleton3D", true, false)
	skel = sks[0] if sks.size() else null
	if anim:
		for a in ["walk", "run"]:
			if anim.has_animation(a):
				anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_current = ""
	if seated:
		sit()


## Swap between the normal and the wrong twin (keeps the current animation).
func set_wrong(on: bool) -> void:
	if on == wrong:
		return
	wrong = on
	var was := _current
	_load()
	if was != "":
		play(was)


func meshes() -> Array:
	return model.find_children("*", "MeshInstance3D", true, false)


func play(a: String, speed := 1.0) -> void:
	if anim == null or not anim.has_animation(a):
		return
	if _current != a:
		_current = a
		anim.play(a, 0.15)
	anim.speed_scale = speed


## Stand still in the rest pose (no idle animation exists yet).
func still() -> void:
	if _current == "":
		return
	_current = ""
	if anim:
		anim.stop()
	if skel:
		skel.reset_bone_poses()
	if seated:
		sit()


## A rough seated pose for patrons on chairs (no sitting animation exists yet: placeholder).
func sit() -> void:
	seated = true
	if model:
		model.position.y = -0.42   # hips down onto the seat
	if skel == null:
		return
	for side in ["L", "R"]:
		var th := skel.find_bone("thigh." + side)
		var sh := skel.find_bone("shin." + side)
		if th >= 0:
			skel.set_bone_pose_rotation(th, skel.get_bone_rest(th).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, deg_to_rad(80.0)))
		if sh >= 0:
			skel.set_bone_pose_rotation(sh, skel.get_bone_rest(sh).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, deg_to_rad(-80.0)))


func stand() -> void:
	seated = false
	if model:
		model.position.y = 0.0
	if skel:
		skel.reset_bone_poses()


func grab() -> void:
	_grabbing = true
	play("grab")


func release() -> void:
	_grabbing = false
	still()


func _process(_dt: float) -> void:
	if follow == null or _grabbing:
		return
	var v := follow.velocity
	var s := Vector2(v.x, v.z).length()
	if s > run_above:
		play("run", clampf(s / 4.0, 0.7, 1.4))
	elif s > walk_above:
		play("walk", clampf(s / 1.6, 0.6, 1.5))
	else:
		still()
