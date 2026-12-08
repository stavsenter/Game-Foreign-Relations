extends Control
## Draws the viewfinder (SLR mask or rangefinder bright lines), the frame counter,
## focus scale, flash and breath readouts, and the optional hip-shot guide dot.

var pcam
var rig
var toy


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if pcam == null:
		return
	var S := size
	var font := get_theme_default_font()
	var t: float = pcam.raise_t

	# hip guide: where a shot from the chest would land (no error)
	if pcam.hip_enabled and pcam.hip_guide > 0.5 and t < 0.1:
		var xf: Transform3D = pcam.hip_transform(false)
		var p: Vector3 = xf.origin + (-xf.basis.z) * 8.0
		if not rig.camera.is_position_behind(p):
			var sp: Vector2 = rig.camera.unproject_position(p) * float(toy.container.stretch_shrink)
			draw_circle(sp, 3.0, Color(1, 1, 1, 0.25))
			draw_arc(sp, 14.0, 0, TAU, 20, Color(1, 1, 1, 0.12), 1.0)

	if t <= 0.01:
		return
	var a := clampf(t, 0.0, 1.0)
	var fh: float = S.y * pcam.frame_fraction
	var fw := fh * 1.5
	var r := Rect2((S - Vector2(fw, fh)) * 0.5, Vector2(fw, fh))

	if pcam.style == "slr":
		var col := Color(0, 0, 0, a)
		draw_rect(Rect2(0, 0, S.x, r.position.y), col)
		draw_rect(Rect2(0, r.end.y, S.x, S.y - r.end.y), col)
		draw_rect(Rect2(0, r.position.y, r.position.x, fh), col)
		draw_rect(Rect2(r.end.x, r.position.y, S.x - r.end.x, fh), col)
		draw_rect(r, Color(1, 1, 1, 0.18 * a), false, 2.0)
		draw_arc(S * 0.5, fh * 0.07, 0, TAU, 32, Color(1, 1, 1, 0.3 * a), 1.5)
	else:
		# rangefinder: you see around the frame; bright lines float in the view
		draw_rect(Rect2(Vector2.ZERO, S), Color(0, 0, 0, 0.25 * a))
		var c := Color(1.0, 0.96, 0.82, 0.85 * a)
		var L := fh * 0.09
		var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for cp in corners:
			var p2: Vector2 = cp
			var sx := 1.0 if p2.x < S.x * 0.5 else -1.0
			var sy := 1.0 if p2.y < S.y * 0.5 else -1.0
			draw_line(p2, p2 + Vector2(L * sx, 0), c, 2.0)
			draw_line(p2, p2 + Vector2(0, L * sy), c, 2.0)
		draw_rect(Rect2(S * 0.5 - Vector2(fh * 0.06, fh * 0.04), Vector2(fh * 0.12, fh * 0.08)), Color(1.0, 0.9, 0.6, 0.35 * a), false, 1.0)

	# info strip under the frame
	var info := Color(0.95, 0.85, 0.55, a)
	var y := r.end.y + 30.0
	var wind_txt := "" if pcam.advance_left <= 0.0 else "  winding..."
	draw_string(font, Vector2(r.position.x, y), "%02d / %02d%s" % [pcam.film_left, pcam.film_total, wind_txt], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, info)
	if pcam.flash_enabled:
		var fl := "FLASH OFF"
		if pcam.flash_on:
			fl = "FLASH READY" if pcam.flash_charge >= 1.0 else "FLASH %d%%" % int(pcam.flash_charge * 100.0)
		draw_string(font, Vector2(r.end.x - 200, y), fl, HORIZONTAL_ALIGNMENT_RIGHT, 200, 20, info)
	if pcam.focus_enabled:
		_draw_focus_scale(font, Rect2(r.position.x + fw * 0.2, r.end.y - 34, fw * 0.6, 24), a)
	if pcam.hand_sway > 0.0:
		var bw := 120.0
		var bp := Vector2(r.end.x - bw, r.position.y - 22)
		draw_rect(Rect2(bp, Vector2(bw, 6)), Color(1, 1, 1, 0.15 * a))
		var bc := Color(0.6, 0.85, 1.0, a) if pcam.holding_breath else Color(1, 1, 1, 0.6 * a)
		draw_rect(Rect2(bp, Vector2(bw * pcam.breath, 6)), bc)
		draw_string(font, bp + Vector2(-90, 8), "BREATH", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.6 * a))


func _draw_focus_scale(font: Font, box: Rect2, a: float) -> void:
	# log scale 0.8 m .. 40 m, with the in-focus band shaded
	var to_x := func(d: float) -> float:
		return box.position.x + box.size.x * clampf(log(d / 0.8) / log(40.0 / 0.8), 0.0, 1.0)
	draw_rect(box, Color(0, 0, 0, 0.45 * a))
	var n: float = to_x.call(pcam.focus_near())
	var f: float = to_x.call(pcam.focus_far())
	draw_rect(Rect2(n, box.position.y, maxf(2.0, f - n), box.size.y), Color(0.95, 0.85, 0.5, 0.25 * a))
	for d in [1.0, 2.0, 3.0, 5.0, 10.0, 20.0]:
		var x: float = to_x.call(d)
		draw_line(Vector2(x, box.position.y), Vector2(x, box.position.y + 6), Color(1, 1, 1, 0.6 * a), 1.0)
		draw_string(font, Vector2(x - 8, box.end.y - 2), str(int(d)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.6 * a))
	var fx: float = to_x.call(pcam.focus_distance)
	draw_line(Vector2(fx, box.position.y - 4), Vector2(fx, box.end.y + 4), Color(1, 0.4, 0.2, a), 2.0)
	draw_string(font, Vector2(box.end.x + 8, box.end.y - 4), "%.1f m" % pcam.focus_distance, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.9, 0.6, a))
