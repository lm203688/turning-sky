extends Control
# Painted constellation plate for recovered star cards.

const Palette = preload("res://scripts/palette.gd")

var card: Dictionary = {}
var unlocked := true
var chapter := 0
var hc := false
var reduce_motion := false
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


func setup(new_card: Dictionary, is_unlocked: bool, chapter_index: int, high_contrast: bool, reduce: bool) -> void:
	card = new_card
	unlocked = is_unlocked
	chapter = chapter_index
	hc = high_contrast
	reduce_motion = reduce
	queue_redraw()


func _process(delta: float) -> void:
	if not reduce_motion and unlocked:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 4.0 or h < 4.0:
		return
	var theme := Palette.theme(chapter)
	var accent: Color = Palette.HC_ACCENT if hc else theme[3]
	var glow: Color = Palette.HC_CYAN if hc else theme[4]
	var bg := Color(0.022, 0.038, 0.070, 0.98) if not hc else Color("#000000")
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(1)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.7)
	draw_style_box(sb, Rect2(0, 0, w, h))

	# faint astrolabe rings
	var center := Vector2(w * 0.5, h * 0.5)
	var base_r := minf(w, h) * 0.38
	for k in range(3):
		draw_arc(center, base_r * (0.45 + float(k) * 0.28), 0.0, TAU, 48, Color(accent.r, accent.g, accent.b, 0.10), 1.0, true)
	draw_line(Vector2(w * 0.06, h * 0.5), Vector2(w * 0.94, h * 0.5), Color(accent.r, accent.g, accent.b, 0.09), 1.0, true)
	draw_line(Vector2(w * 0.5, h * 0.08), Vector2(w * 0.5, h * 0.92), Color(accent.r, accent.g, accent.b, 0.09), 1.0, true)

	var pts: Array = card.get("stars", [])
	var px: Array = []
	for p in pts:
		var v := Vector2.ZERO
		if p is Vector2:
			v = p
		elif p is Array and p.size() >= 2:
			v = Vector2(float(p[0]), float(p[1]))
		px.append(Vector2(w * (0.12 + clampf(v.x, 0.0, 1.0) * 0.76), h * (0.14 + clampf(v.y, 0.0, 1.0) * 0.72)))

	if unlocked:
		for i in range(px.size() - 1):
			draw_line(px[i], px[i + 1], Color(glow.r, glow.g, glow.b, 0.55), 1.6, true)
		for i in range(px.size()):
			var p: Vector2 = px[i]
			var tw := 0.80 + 0.20 * sin(_t * 1.8 + float(i) * 1.7)
			draw_circle(p, 8.0 * tw, Color(glow.r, glow.g, glow.b, 0.14))
			draw_circle(p, 3.4 * tw, Color("#FFF8E4"))
			draw_circle(p, 1.6, Color(accent.r, accent.g, accent.b, 0.95))
	else:
		for p in px:
			draw_circle(p, 2.2, Color(0.5, 0.56, 0.66, 0.35))
		draw_circle(center, minf(w, h) * 0.08, Color(0, 0, 0, 0.45))
