extends Control
# Procedural night-sky backdrop: chapter gradient, twinkling stars, layered hills
# and the Halden Reach observatory silhouette.

const Palette = preload("res://scripts/palette.gd")

var chapter := 0
var hc := false
var reduce_motion := false
var _t := 0.0
var _stars: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 872341
	for i in range(110):
		_stars.append({
			"x": rng.randf(),
			"y": rng.randf_range(0.0, 0.78),
			"r": rng.randf_range(0.5, 1.7),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.25, 1.0),
			"warm": rng.randf() < 0.28,
		})


func set_scene(chapter_index: int, high_contrast: bool, reduce: bool) -> void:
	chapter = chapter_index
	hc = high_contrast
	reduce_motion = reduce
	queue_redraw()


func _process(delta: float) -> void:
	if not reduce_motion:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if hc:
		draw_rect(Rect2(0, 0, w, h), Color("#000000"))
		for s in _stars:
			draw_circle(Vector2(float(s["x"]) * w, float(s["y"]) * h), 0.8, Color(1, 1, 1, 0.55))
		_draw_horizon(w, h, true)
		return
	var top := Palette.chapter_top(chapter, hc)
	var bottom := Palette.chapter_bottom(chapter, hc)
	var theme := Palette.theme(chapter)
	var bands := 26
	for i in range(bands):
		var t := float(i) / float(bands - 1)
		var col := top.lerp(bottom, smoothstep(0.0, 1.0, t))
		draw_rect(Rect2(0.0, h * float(i) / float(bands), w, h / float(bands) + 1.5), col)

	# Soft nebula glow and a pale moon
	var glow: Color = theme[4]
	var cn := Vector2(w * 0.78, h * 0.17)
	for k in range(5):
		draw_circle(cn, minf(w, h) * (0.34 - float(k) * 0.052), Color(glow.r, glow.g, glow.b, 0.026))
	draw_circle(Vector2(w * 0.82, h * 0.13), minf(w, h) * 0.046, Color(0.96, 0.92, 0.82, 0.72))
	draw_circle(Vector2(w * 0.835, h * 0.12), minf(w, h) * 0.040, Color(0.035, 0.07, 0.13, 0.90))

	# Stars
	for s in _stars:
		var pos := Vector2(float(s["x"]) * w, float(s["y"]) * h)
		var tw := 0.62 + 0.38 * sin(_t * float(s["speed"]) + float(s["phase"]))
		var col := Color(1.0, 0.93, 0.77, 0.66 * tw) if bool(s["warm"]) else Color(0.82, 0.92, 1.0, 0.60 * tw)
		var r := float(s["r"]) * (0.85 + 0.15 * tw)
		draw_circle(pos, r, col)
		if float(s["r"]) > 1.45:
			draw_line(pos - Vector2(4, 0), pos + Vector2(4, 0), Color(col.r, col.g, col.b, 0.4 * tw), 0.8, true)
			draw_line(pos - Vector2(0, 4), pos + Vector2(0, 4), Color(col.r, col.g, col.b, 0.4 * tw), 0.8, true)

	# A faint constellation arc across the upper sky
	var arc_col: Color = theme[3]
	var pts := PackedVector2Array()
	for i in range(18):
		var u := float(i) / 17.0
		var px := w * (0.08 + 0.72 * u)
		var py := h * (0.27 - 0.12 * sin(u * PI) + 0.025 * sin(u * 9.0))
		pts.append(Vector2(px, py))
	for i in range(pts.size() - 1):
		draw_line(pts[i], pts[i + 1], Color(arc_col.r, arc_col.g, arc_col.b, 0.12), 0.9, true)
	for i in [0, 4, 8, 12, 17]:
		var p: Vector2 = pts[i]
		draw_circle(p, 2.0, Color(0.98, 0.93, 0.82, 0.65))
		draw_circle(p, 4.6, Color(arc_col.r, arc_col.g, arc_col.b, 0.12))

	_draw_horizon(w, h, false)


func _draw_horizon(w: float, h: float, minimal: bool) -> void:
	var theme := Palette.theme(chapter)
	var accent: Color = theme[3]
	var layers := [
		[0.78, 0.048, Color(0.028, 0.052, 0.092, 0.82)],
		[0.84, 0.036, Color(0.020, 0.038, 0.066, 0.95)],
		[0.90, 0.026, Color(0.012, 0.022, 0.040, 1.0)],
	]
	for li in range(layers.size()):
		var amp := float(layers[li][1])
		var col: Color = layers[li][2]
		if minimal:
			col = Color(0, 0, 0, 1)
		var poly := PackedVector2Array([Vector2(0, h)])
		var step := maxf(12.0, w / 46.0)
		var x := 0.0
		while x <= w + step:
			var u := x / maxf(w, 1.0)
			var y := h * (float(layers[li][0]) + 0.025 * sin(u * 8.0 + float(li) * 2.2) + 0.012 * sin(u * 21.0 + float(li) * 1.3))
			poly.append(Vector2(x, y))
			x += step
		poly.append(Vector2(w, h))
		draw_colored_polygon(poly, col)

	# Observatory silhouette on the right-hand ridge
	var ox := w * 0.76
	var oy := h * 0.845
	var ow := w * 0.105
	var oh := h * 0.082
	draw_rect(Rect2(ox - ow * 0.72, oy - oh, ow * 1.44, oh * 1.05), Color(0.012, 0.022, 0.040, 1.0))
	draw_circle(Vector2(ox, oy - oh), ow * 0.72, Color(0.012, 0.022, 0.040, 1.0))
	draw_rect(Rect2(ox - ow * 0.72, oy - oh * 1.06, ow * 1.44, 3.0), Color(accent.r, accent.g, accent.b, 0.45 if not minimal else 0.9))
	if not minimal:
		draw_rect(Rect2(ox + ow * 0.48, oy - oh * 1.74, ow * 0.22, oh * 0.98), Color(0.012, 0.022, 0.040, 1.0))
		draw_circle(Vector2(ox + ow * 0.59, oy - oh * 1.78), 4.2, Color(accent.r, accent.g, accent.b, 0.75))
		# Dome slit and warm window
		draw_rect(Rect2(ox - ow * 0.17, oy - oh * 1.73, ow * 0.34, oh * 0.82), Color(0.03, 0.055, 0.09, 1.0))
		draw_circle(Vector2(ox + ow * 0.52, oy - oh * 0.38), ow * 0.17, Color(accent.r, accent.g, accent.b, 0.85))
		# A soft beam of starlight from the dome slit
		var beam := PackedVector2Array([
			Vector2(ox - ow * 0.12, oy - oh * 1.72),
			Vector2(ox + ow * 0.14, oy - oh * 1.72),
			Vector2(ox - ow * 1.6, h * 0.03),
			Vector2(ox - ow * 2.9, h * 0.03),
		])
		draw_colored_polygon(beam, Color(accent.r, accent.g, accent.b, 0.045))
