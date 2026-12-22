extends Control
# Interactive brass orrery dial. Custom-drawn concentric rings, fixed home notches,
# rotating star markers, coupling badges and touch ring selection.

const Palette = preload("res://scripts/palette.gd")
const FONT = preload("res://assets/fonts/Lato-Bold.ttf")

signal ring_tapped(index: int)

var rings := 3
var steps := 12
var links: Array = []
var link_angles: Array = []
var ratchet: Array = []
var home: Array = []
var current_state: Array = []
var shown: Array = []
var selected := 0
var hint_ring := -1
var hint_dir := 0
var chapter := 0
var hc := false
var reduce_motion := false
var solved := false
var instant := false
var _pulse := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = false
	set_process(true)


func setup(puzzle: Dictionary, state_now: Array, chapter_index: int, high_contrast: bool, reduce: bool) -> void:
	rings = int(puzzle.get("rings", 3))
	steps = int(puzzle.get("steps", 12))
	links = puzzle.get("links", [])
	link_angles = puzzle.get("link_angles", [])
	ratchet = puzzle.get("ratchet", [])
	home = puzzle.get("home", [])
	chapter = chapter_index
	hc = high_contrast
	reduce_motion = reduce
	selected = 0
	hint_ring = -1
	hint_dir = 0
	solved = false
	set_state_now(state_now)
	queue_redraw()


func set_state_now(state_now: Array) -> void:
	current_state = []
	for v in state_now:
		current_state.append(int(v))
	shown = []
	for v in current_state:
		shown.append(float(v))
	queue_redraw()


func sync_state(state_now: Array, is_solved: bool) -> void:
	current_state = []
	for v in state_now:
		current_state.append(int(v))
	if shown.size() != current_state.size():
		shown = []
		for v in current_state:
			shown.append(float(v))
	solved = is_solved
	if reduce_motion or instant or solved:
		for i in range(current_state.size()):
			shown[i] = float(current_state[i])
	queue_redraw()


func snap_visual() -> void:
	instant = true
	shown = []
	for v in current_state:
		shown.append(float(v))
	queue_redraw()


func _process(delta: float) -> void:
	_pulse += delta
	if not reduce_motion and not instant and shown.size() == current_state.size():
		var n := float(steps)
		for i in range(shown.size()):
			var target := float(current_state[i])
			var diff := wrapf(target - float(shown[i]), -n * 0.5, n * 0.5)
			if absf(diff) > 0.001:
				shown[i] = float(shown[i]) + diff * minf(1.0, delta * 12.0)
				shown[i] = fposmod(float(shown[i]), n)
			else:
				shown[i] = target
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var pos := Vector2.ZERO
	var pressed := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pos = event.position
		pressed = true
	elif event is InputEventScreenTouch and event.pressed:
		pos = event.position
		pressed = true
	if not pressed:
		return
	var geom := _geometry()
	var center: Vector2 = geom["center"]
	var outer: float = geom["outer"]
	var inner: float = geom["inner"]
	var d := pos.distance_to(center)
	if d > outer + 10.0 or d < inner * 0.7:
		return
	var t := clampf((outer - d) / maxf(outer - inner, 1.0), 0.0, 0.9999)
	var idx := int(t * float(rings))
	idx = clampi(idx, 0, rings - 1)
	selected = idx
	ring_tapped.emit(idx)
	accept_event()


func _geometry() -> Dictionary:
	var side := minf(size.x, size.y)
	var center := Vector2(size.x * 0.5, size.y * 0.5)
	var outer := side * 0.455
	var inner := side * 0.115
	var gap := side * 0.012
	return {"center": center, "outer": outer, "inner": inner, "gap": gap, "width": (outer - inner) / float(maxi(rings, 1))}


func _ring_radius(idx: int, g: Dictionary) -> float:
	var width: float = g["width"]
	return float(g["outer"]) - (float(idx) + 0.5) * width


func _ring_band(idx: int, g: Dictionary) -> Vector2:
	var width: float = g["width"]
	var gap: float = g["gap"]
	var ro: float = float(g["outer"]) - float(idx) * width - gap * 0.5
	var ri: float = ro - width + gap
	return Vector2(ri, ro)


func _process_palette() -> Array:
	return Palette.theme(chapter)


func _draw() -> void:
	var g := _geometry()
	var center: Vector2 = g["center"]
	var outer: float = g["outer"]
	var inner: float = g["inner"]
	var theme := _process_palette()
	var accent: Color = Palette.HC_ACCENT if hc else theme[3]
	var ring_base: Color = Palette.HC_ACCENT if hc else theme[2]
	var glow_col: Color = Palette.HC_CYAN if hc else theme[4]

	# Soft halo behind the dial
	if not hc:
		for k in range(4):
			var rr := outer * (1.04 + float(k) * 0.05)
			draw_circle(center, rr, Color(glow_col.r, glow_col.g, glow_col.b, 0.018))

	# Fixed astrolabe frame ticks outside the rings
	for t in range(36):
		var ang := TAU * float(t) / 36.0 - PI * 0.5
		var r1 := outer + 4.0
		var r2 := outer + (11.0 if t % 3 == 0 else 7.0)
		draw_line(center + Vector2(cos(ang), sin(ang)) * r1, center + Vector2(cos(ang), sin(ang)) * r2, Color(accent.r, accent.g, accent.b, 0.42 if not hc else 0.85), 1.2, true)

	# Draw outer-to-inner rings
	for i in range(rings):
		var band := _ring_band(i, g)
		var ri := band.x
		var ro := band.y
		var mid := (ri + ro) * 0.5
		var width := ro - ri
		var base_col := ring_base.lerp(Color("#FFFFFF"), 0.16 * float(i % 2))
		if hc:
			base_col = Color("#FFE14D") if i != selected else Color("#FFFFFF")
		var body := Color(base_col.r, base_col.g, base_col.b, 0.86 if not hc else 0.90)
		# Drop shadow under ring
		if not hc:
			draw_arc(center, mid - 1.5, 0.0, TAU, 96, Color(0, 0, 0, 0.35), width * 0.92, true)
		# Main ring band
		draw_arc(center, mid, 0.0, TAU, 96, body, width * 0.82, true)
		# Inner highlight and outer bevel
		draw_arc(center, ro - width * 0.13, 0.0, TAU, 96, Color(1, 1, 1, 0.22 if not hc else 0.9), maxf(1.0, width * 0.06), true)
		draw_arc(center, ri + width * 0.13, 0.0, TAU, 96, Color(0, 0, 0, 0.30), maxf(1.0, width * 0.08), true)
		if i == selected:
			var pulse := 0.75 + 0.25 * sin(_pulse * 3.2) if not reduce_motion else 1.0
			draw_arc(center, ro - 1.0, 0.0, TAU, 96, Color(accent.r, accent.g, accent.b, 0.95 * pulse), 3.2, true)
			draw_arc(center, ri + 1.0, 0.0, TAU, 96, Color(accent.r, accent.g, accent.b, 0.72 * pulse), 2.2, true)
		if hint_ring == i:
			var pulse2 := 0.55 + 0.45 * sin(_pulse * 5.0)
			draw_arc(center, ro + 2.0, 0.0, TAU, 96, Color(glow_col.r, glow_col.g, glow_col.b, 0.35 + 0.5 * pulse2), 4.0, true)

		# Detent ticks around the ring
		var tick_col := Color(0.10, 0.08, 0.05, 0.34 if not hc else 0.55)
		for t in range(steps):
			var ang := TAU * float(t) / float(steps) - PI * 0.5
			var p1 := center + Vector2(cos(ang), sin(ang)) * (ro - width * 0.24)
			var p2 := center + Vector2(cos(ang), sin(ang)) * (ro - width * 0.38)
			draw_line(p1, p2, tick_col, 1.4 if t % int(steps / 4) == 0 else 1.0, true)

	# Coupling badges between linked rings
	for li in range(links.size()):
		var edge: Array = links[li]
		var a := int(edge[0])
		var b := int(edge[1])
		var w := int(edge[2])
		var ang_deg := float(link_angles[li]) if li < link_angles.size() else 0.0
		var ang := deg_to_rad(ang_deg - 90.0)
		var ra := _ring_radius(a, g)
		var rb := _ring_radius(b, g)
		var rm := (ra + rb) * 0.5
		var p := center + Vector2(cos(ang), sin(ang)) * rm
		var r := 8.0 if rings <= 4 else 7.0
		draw_circle(p, r + 2.0, Color(0.04, 0.05, 0.07, 0.95))
		draw_circle(p, r, Color(accent.r, accent.g, accent.b, 0.95))
		draw_arc(p, r, 0.0, TAU, 24, Color(0.05, 0.06, 0.08, 0.9), 1.5, true)
		var sign_text := "+" if w > 0 else "−"
		var fs := 11
		draw_string(FONT, p + Vector2(-r, fs * 0.36), sign_text, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Color("#11151E"))

	# Fixed home notch on each ring + rotating star marker
	for i in range(rings):
		var band := _ring_band(i, g)
		var ri := band.x
		var ro := band.y
		var mid := (ri + ro) * 0.5
		var width := ro - ri
		var home_deg := float(home[i]) if i < home.size() else 270.0
		var notch_ang := deg_to_rad(home_deg - 90.0)
		var notch_pos := center + Vector2(cos(notch_ang), sin(notch_ang)) * ro
		# Fixed gold notch triangle
		var tangent := Vector2(-sin(notch_ang), cos(notch_ang))
		var radial := Vector2(cos(notch_ang), sin(notch_ang))
		var tri := PackedVector2Array([
			notch_pos - radial * 1.0,
			notch_pos - radial * (ro - ri) * 0.55 - tangent * 4.8,
			notch_pos - radial * (ro - ri) * 0.55 + tangent * 4.8,
		])
		draw_colored_polygon(tri, Color(accent.r, accent.g, accent.b, 1.0 if hc else 0.95))

		var offset := float(shown[i]) if i < shown.size() else 0.0
		var marker_ang := deg_to_rad(home_deg + offset * 360.0 / float(steps) - 90.0)
		var marker_pos := center + Vector2(cos(marker_ang), sin(marker_ang)) * mid
		var marker_col := Color("#FFF7DF") if not hc else Color("#FFFFFF")
		var halo_col := Color(glow_col.r, glow_col.g, glow_col.b, 0.35)
		if hint_ring == i:
			marker_col = Color("#FFFFFF")
			halo_col = Color(accent.r, accent.g, accent.b, 0.55)
		draw_circle(marker_pos, width * 0.42, halo_col)
		_draw_star(marker_pos, width * 0.25, marker_col, marker_ang + PI * 0.5)
		draw_circle(marker_pos, width * 0.10, Color(accent.r, accent.g, accent.b, 0.95))

		# tiny ring numeral on the fixed outer-left side
		var num_ang := deg_to_rad(-162.0)
		var num_pos := center + Vector2(cos(num_ang), sin(num_ang)) * (mid + 1.0)
		draw_string(FONT, num_pos + Vector2(-10, 4), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 20, 10, Color(0.06, 0.07, 0.09, 0.85 if not hc else 1.0))

	# Hub
	draw_circle(center, inner * 0.96, Color(0.04, 0.06, 0.10, 0.98) if not hc else Color("#000000"))
	draw_arc(center, inner * 0.96, 0.0, TAU, 48, Color(accent.r, accent.g, accent.b, 0.95), 2.4, true)
	draw_arc(center, inner * 0.66, 0.0, TAU, 48, Color(accent.r, accent.g, accent.b, 0.45), 1.1, true)
	_draw_star(center, inner * 0.52, Color("#FFF7DF") if not hc else Color("#FFE14D"), 0.0)
	draw_circle(center, inner * 0.16, accent)

	# Solved constellation rays from hub to each marker
	if solved:
		for i in range(rings):
			var band := _ring_band(i, g)
			var mid := (band.x + band.y) * 0.5
			var home_deg := float(home[i]) if i < home.size() else 270.0
			var ang := deg_to_rad(home_deg - 90.0)
			var dest := center + Vector2(cos(ang), sin(ang)) * mid
			draw_line(center, dest, Color(glow_col.r, glow_col.g, glow_col.b, 0.55), 1.8, true)
			draw_circle(dest, 3.2, Color("#FFFFFF"))

	# Hint arrow near the hinted ring
	if hint_ring >= 0 and hint_ring < rings:
		var band := _ring_band(hint_ring, g)
		var r_hint := band.y + 15.0
		var aa := -PI * 0.5
		var span := 0.55
		var p_mid := center + Vector2(cos(aa), sin(aa)) * r_hint
		draw_arc(center, r_hint, aa - span * 0.5, aa + span * 0.5, 12, Color(glow_col.r, glow_col.g, glow_col.b, 0.95), 3.2, true)
		var dir_sign := 1.0 if hint_dir >= 0 else -1.0
		var tip_ang := aa + span * 0.5 * dir_sign
		var tip := center + Vector2(cos(tip_ang), sin(tip_ang)) * r_hint
		var tangent := Vector2(-sin(tip_ang), cos(tip_ang)) * dir_sign
		var normal := Vector2(cos(tip_ang), sin(tip_ang))
		var arrow := PackedVector2Array([tip + tangent * 6.0, tip - normal * 4.0 - tangent * 1.0, tip + normal * 4.0 - tangent * 1.0])
		draw_colored_polygon(arrow, Color("#FFFFFF"))


func _draw_star(center: Vector2, radius: float, color: Color, rotation: float) -> void:
	var pts := PackedVector2Array()
	for i in range(8):
		var ang := rotation + float(i) * PI / 4.0
		var rr := radius if i % 2 == 0 else radius * 0.36
		pts.append(center + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(pts, color)
