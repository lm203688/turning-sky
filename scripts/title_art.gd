extends Control
# Decorative orrery emblem for the title screen.

const Palette = preload("res://scripts/palette.gd")
const FONT = preload("res://assets/fonts/Lato-Bold.ttf")

var chapter := 5
var hc := false
var reduce_motion := false
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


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
	var c := Vector2(size.x * 0.5, size.y * 0.52)
	var outer := minf(size.x, size.y) * 0.455
	var theme := Palette.theme(chapter)
	var accent: Color = Palette.HC_ACCENT if hc else theme[3]
	var brass: Color = Palette.HC_ACCENT if hc else theme[2]
	var glow: Color = Palette.HC_CYAN if hc else theme[4]
	if hc:
		draw_rect(Rect2(0, 0, size.x, size.y), Color("#000000"))

	# Halo
	if not hc:
		for k in range(4):
			draw_circle(c, outer * (1.05 + k * 0.055), Color(glow.r, glow.g, glow.b, 0.022))

	# Six decorative rings, with slight independent rotation
	for i in range(6):
		var radius := outer * (1.0 - float(i) * 0.132)
		var width := maxf(2.2, outer * 0.045)
		var col := Color(brass.r, brass.g, brass.b, 0.82) if i % 2 == 0 else Color(brass.r, brass.g, brass.b, 0.52)
		var rot := 0.0 if reduce_motion else _t * (0.035 if i % 2 == 0 else -0.028) * float(1 + i)
		if not hc:
			draw_arc(c, radius + 1.6, 0.0, TAU, 96, Color(0, 0, 0, 0.3), width + 2.4, true)
		draw_arc(c, radius, 0.0, TAU, 96, col, width, true)
		draw_arc(c, radius + width * 0.25, 0.0, TAU, 96, Color(1, 1, 1, 0.22), 1.0, true)
		# gap arcs around the ring for a crafted look
		var gap_ang := rot + float(i) * 0.8
		draw_arc(c, radius, gap_ang, gap_ang + 0.38, 18, Color(0.025, 0.045, 0.08, 0.92), width + 2.0, true)
		# a star pin on each ring
		var home := [250.0, 320.0, 205.0, 335.0, 270.0, 350.0]
		var ang := deg_to_rad(float(home[i]) + float(i) * 36.0 - 90.0 + rad_to_deg(rot) * 2.0)
		var p := c + Vector2(cos(ang), sin(ang)) * radius
		draw_circle(p, width * 1.6, Color(glow.r, glow.g, glow.b, 0.18))
		_draw_star(p, width * 1.13, Color("#FFF7DF") if not hc else Color("#FFFFFF"), ang)

	# Connecting constellation rays
	var ray_pts := [outer * 0.83, outer * 0.57, outer * 0.31, outer * 0.12]
	var ray_angs := [-2.35, -0.72, -1.6, -2.9]
	for i in range(ray_pts.size()):
		var p1 := c + Vector2(cos(ray_angs[i]), sin(ray_angs[i])) * float(ray_pts[i])
		var j := (i + 1) % ray_pts.size()
		var p2 := c + Vector2(cos(ray_angs[j]), sin(ray_angs[j])) * float(ray_pts[j])
		draw_line(p1, p2, Color(accent.r, accent.g, accent.b, 0.22), 1.0, true)

	# Hub star
	draw_circle(c, outer * 0.145, Color(0.03, 0.055, 0.09, 0.95))
	draw_arc(c, outer * 0.145, 0.0, TAU, 48, Color(accent.r, accent.g, accent.b, 0.95), 2.2, true)
	_draw_star(c, outer * 0.105, Color("#FFF7DF") if not hc else Color("#FFE14D"), 0.0)
	draw_circle(c, outer * 0.022, accent)

	# Little coupling badges
	var badges := [[0.77, -2.0, "+"], [0.53, -0.35, "−"], [0.32, -2.5, "+"]]
	for b in badges:
		var bp := c + Vector2(cos(float(b[1])), sin(float(b[1]))) * outer * float(b[0])
		draw_circle(bp, 8.0, Color(0.03, 0.05, 0.08, 0.95))
		draw_arc(bp, 8.0, 0.0, TAU, 24, Color(accent.r, accent.g, accent.b, 0.95), 1.6, true)
		draw_string(FONT, bp + Vector2(-8, 4), str(b[2]), HORIZONTAL_ALIGNMENT_CENTER, 16, 11, accent)


func _draw_star(center: Vector2, radius: float, color: Color, rotation: float) -> void:
	var pts := PackedVector2Array()
	for i in range(8):
		var ang := rotation + float(i) * PI / 4.0
		var rr := radius if i % 2 == 0 else radius * 0.36
		pts.append(center + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(pts, color)
