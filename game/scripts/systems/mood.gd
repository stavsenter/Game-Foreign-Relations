## RUN SKELETON: full-screen grade that follows RunState. Calm vs manhunt.
## Add with Mood.attach(self) in any skeleton scene.
class_name Mood
extends CanvasLayer

var _mat: ShaderMaterial
var _v := 0.0


static func attach(parent: Node) -> Mood:
	var m := Mood.new()
	m.layer = 90
	parent.add_child(m)
	return m


func _ready() -> void:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/mood.gdshader")
	r.material = _mat
	add_child(r)
	_v = 1.0 if RunState.manhunt() else 0.0
	_mat.set_shader_parameter("manhunt", _v)


func _process(dt: float) -> void:
	var target := 1.0 if RunState.manhunt() else 0.0
	_v = move_toward(_v, target, dt * 0.5)   # shifts over ~2 s
	_mat.set_shader_parameter("manhunt", _v)
