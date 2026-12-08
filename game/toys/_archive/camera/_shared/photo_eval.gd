extends RefCounted
## Judges a photo the way the journal would: what is in frame, how much of it,
## is it hidden, lit, sharp, steady. Returns one result per subject that made it onto film.

const REASONS := {
	"frame": "cut off by the frame",
	"visible": "hidden behind something",
	"size": "too small, too far",
	"light": "too dark",
	"focus": "out of focus",
	"steady": "blurred, shaky hands",
}


static func evaluate(cam: Camera3D, size: Vector2, space: PhysicsDirectSpaceState3D, subjects: Array, opts: Dictionary) -> Array:
	var out: Array = []
	var frame := Rect2(Vector2.ZERO, size)
	var cam_pos := cam.global_position
	var exclude: Array[RID] = []
	for r in opts.get("exclude", []):
		exclude.append(r)
	var vision_on_film: bool = opts.get("vision_on_film", false)
	for s in subjects:
		if not is_instance_valid(s) or not s.is_inside_tree():
			continue
		var kind: String = s.get_meta("kind", "proof")
		var film_only: bool = s.get_meta("film_only", false)
		if film_only and not vision_on_film:
			continue
		if not film_only and not s.is_visible_in_tree():
			continue
		var aabb: AABB = s.get_meta("aabb")
		var xf: Transform3D = s.global_transform

		# --- projected footprint ---
		var minp := Vector2(INF, INF)
		var maxp := Vector2(-INF, -INF)
		var any_front := false
		for i in 8:
			var corner := xf * aabb.get_endpoint(i)
			if cam.is_position_behind(corner):
				continue
			any_front = true
			var p := cam.unproject_position(corner)
			minp = minp.min(p)
			maxp = maxp.max(p)
		if not any_front:
			continue
		var rect := Rect2(minp, maxp - minp)
		var rect_area := rect.get_area()
		if rect_area <= 0.0001:
			continue
		var inter := rect.intersection(frame)
		var in_frame := inter.get_area() / rect_area
		var size_ratio := inter.get_area() / frame.get_area()
		if in_frame < 0.08 or size_ratio < 0.0008:
			continue

		# --- occlusion: rays to sample points inside the subject ---
		var bodies: Array = s.get_meta("bodies", [])
		var samples := [Vector3(0.5, 0.5, 0.5)]
		for fx in [0.25, 0.75]:
			for fy in [0.2, 0.8]:
				for fz in [0.3, 0.7]:
					samples.append(Vector3(fx, fy, fz))
		var tested := 0
		var seen := 0
		for f in samples:
			var lp: Vector3 = aabb.position + aabb.size * (f as Vector3)
			var wp := xf * lp
			if cam.is_position_behind(wp) or not frame.has_point(cam.unproject_position(wp)):
				continue
			tested += 1
			var q := PhysicsRayQueryParameters3D.create(cam_pos, wp)
			q.exclude = exclude
			var hit := space.intersect_ray(q)
			if hit.is_empty() or bodies.has(hit["collider"]) or cam_pos.distance_to(hit["position"]) >= cam_pos.distance_to(wp) - 0.08:
				seen += 1
		var visible := float(seen) / float(tested) if tested > 0 else 0.0
		if visible <= 0.0:
			continue

		var center_w := xf * aabb.get_center()
		var dist := cam_pos.distance_to(center_w)
		var readable := clampf(size_ratio / float(s.get_meta("min_size", 0.03)), 0.0, 1.0)

		# --- light ---
		var light := 1.0
		if kind != "vision":
			var lit: float = float(s.get_meta("lit", 0.5)) * float(opts.get("light_mult", 1.0))
			if opts.get("flash", false):
				lit += clampf(1.0 - dist / float(opts.get("flash_range", 12.0)), 0.0, 1.0) * 1.3
			light = clampf(lit / 0.35, 0.0, 1.0)

		# --- focus ---
		var sharp := 1.0
		if opts.get("focus", false):
			var near: float = opts["focus_near"]
			var far: float = opts["focus_far"]
			if dist < near:
				sharp = clampf(1.0 - (near - dist) / maxf(near, 0.1) * 3.0, 0.0, 1.0)
			elif dist > far:
				sharp = clampf(1.0 - (dist - far) / maxf(far, 0.1) * 2.0, 0.0, 1.0)

		# --- steadiness (degrees per second the camera was moving) ---
		var shake: float = opts.get("shake", 0.0)
		var steady := clampf(1.0 - maxf(0.0, shake - 6.0) / 70.0, 0.0, 1.0)

		var factors := {"frame": in_frame, "visible": visible, "size": readable, "light": light, "focus": sharp, "steady": steady}
		var score := sqrt(in_frame) * visible * readable * light * sharp * steady
		var worst := "frame"
		for k in factors:
			if float(factors[k]) < float(factors[worst]):
				worst = k
		var reason := ""
		if float(factors[worst]) < 0.8:
			reason = REASONS[worst]
		var grade := "WEAK"
		if score >= 0.6:
			grade = "PROOF"
		elif score >= 0.3:
			grade = "USABLE"
		if kind == "vision":
			grade = "???"
		var center := 1.0 - clampf((inter.get_center() - frame.get_center()).length() / (size.length() * 0.5), 0.0, 1.0)
		out.append({
			"label": s.get_meta("label", "something"),
			"kind": kind,
			"score": score,
			"grade": grade,
			"reason": reason,
			"center": center,
			"size": size_ratio,
			"distance": dist,
			"factors": factors,
		})
	out.sort_custom(func(a, b): return float(a["score"]) > float(b["score"]))
	return out


## One journal-style line per result.
static func describe(results: Array) -> String:
	if results.is_empty():
		return "Nothing of note. A wall, probably."
	var lines: PackedStringArray = []
	for r in results:
		if r["kind"] == "vision":
			lines.append("???  something tall, where nothing was")
			continue
		var line := "%s  %s" % [r["grade"], r["label"]]
		if r["reason"] != "":
			line += "  (%s)" % r["reason"]
		lines.append(line)
	return "\n".join(lines)


## The best result's journal tag, the way GDD 06 names evidence levels.
static func journal_tag(results: Array) -> String:
	for r in results:
		if r["kind"] != "vision" and r["grade"] == "PROOF":
			return "Photographed (proof): %s" % r["label"]
	for r in results:
		if r["kind"] == "vision":
			return "Visions: something on the film I did not see"
	if results.is_empty():
		return "A wasted frame."
	return "Photographed, unclear: %s" % results[0]["label"]
