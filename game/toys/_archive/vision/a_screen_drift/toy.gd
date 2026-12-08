## Vision A: the dose as a post-process. The image lies; the photo doesn't.
extends "res://toys/_archive/vision/room.gd"

var overlay: ColorRect
var omat: ShaderMaterial
var shown := 0.0

func _setup_variant() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	overlay = ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	omat = ShaderMaterial.new()
	omat.shader = preload("res://toys/_archive/vision/a_screen_drift/drift.gdshader")
	overlay.material = omat
	layer.add_child(overlay)

func _feedback(delta: float) -> void:
	shown = lerp(shown, float(dose), 0.6 * delta)
	omat.set_shader_parameter("dose", shown)
	cam.fov += sin(t * 0.8) * 1.5 * clamp(shown - 1.0, 0.0, 2.0) * delta * 10.0

func _vision_off(off: bool) -> void:
	overlay.visible = not off
