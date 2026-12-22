extends Control
# The Turning Sky: A Clockwork Ring Puzzle — UI controller.
# Screens: title, journey, chapter, game HUD, celestial atlas, sky ledger,
# how-to-play, settings, story/card/result modals.

const Palette = preload("res://scripts/palette.gd")
const Data = preload("res://scripts/data.gd")
const GameState = preload("res://scripts/game_state.gd")
const OrreryBoard = preload("res://scripts/orrery_board.gd")
const Backdrop = preload("res://scripts/backdrop.gd")
const TitleArt = preload("res://scripts/title_art.gd")
const ConstellationView = preload("res://scripts/constellation_view.gd")
const StarRow = preload("res://scripts/star_row.gd")
const SynthAudio = preload("res://scripts/synth_audio.gd")

const FONT_REGULAR = preload("res://assets/fonts/Lato-Regular.ttf")
const FONT_BOLD = preload("res://assets/fonts/Lato-Bold.ttf")
const FONT_SEMIBOLD = preload("res://assets/fonts/Lato-Semibold.ttf")
const FONT_ITALIC = preload("res://assets/fonts/Lato-Italic.ttf")
const DEFAULT_HINT := "Tap a ring to select it. Turn it with the brass keys below."

var state: GameState
var sfx: SynthAudio
var forced_date := ""
var save_path_override := ""

var _backdrop: Backdrop
var _screen_root: Control
var _modal_root: Control
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_left := 0.0

var _screen := "title"
var _chapter_idx := 0
var _howto_return := "title"
var _reset_board_armed := false
var _reset_all_armed := false
var _hint_message := ""

var _board: OrreryBoard
var _hud_kicker: Label
var _hud_title: Label
var _moves_label: Label
var _selected_label: Label
var _coupling_label: Label
var _hint_label: Label
var _turn_left_button: Button
var _turn_right_button: Button
var _hint_button: Button
var _undo_button: Button
var _reset_button: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	state = GameState.new()
	if not save_path_override.is_empty():
		state.save_path = save_path_override
	if not forced_date.is_empty():
		state.forced_date = forced_date
	if FileAccess.file_exists(state.save_path):
		state.load_game()

	_backdrop = Backdrop.new()
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)

	_screen_root = Control.new()
	_screen_root.name = "ScreenRoot"
	_screen_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen_root)

	_modal_root = Control.new()
	_modal_root.name = "ModalRoot"
	_modal_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_root)

	_toast_panel = PanelContainer.new()
	_toast_panel.name = "Toast"
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", _sb(Color(0.045, 0.075, 0.12, 0.97), Palette.BRASS, 10, 1, 14, 7))
	_toast_panel.visible = false
	add_child(_toast_panel)
	_toast_label = _make_label("", 11.5, "semibold", Color("#FFF4DC"))
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_panel.add_child(_toast_label)

	sfx = SynthAudio.new()
	sfx.name = "TurningSkyAudio"
	add_child(sfx)
	sfx.set_enabled(state.sound_on)

	_show_title()


func _process(delta: float) -> void:
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_toast_panel.visible = false


func _view_size() -> Vector2:
	if size.x > 8.0 and size.y > 8.0:
		return size
	return Vector2(360.0, 640.0)


func _today() -> String:
	if not forced_date.is_empty():
		return forced_date
	return Time.get_date_string_from_system()


func set_forced_date(date_s: String) -> void:
	forced_date = date_s
	if state != null:
		state.forced_date = date_s


func _fs(px: float) -> int:
	return int(round(px * (1.15 if state.larger_text else 1.0)))


func _gap(v: float) -> int:
	return int(round(v * (1.18 if state.larger_text else 1.0)))


func _hc() -> bool:
	return state.high_contrast


func _light_text() -> Color:
	return Color("#FFFFFF") if _hc() else Color("#F8EBCB")


func _light_muted() -> Color:
	return Color("#E4E4E4") if _hc() else Color("#B7C7D8")


func _play(sid: String) -> void:
	if sfx != null:
		match sid:
			"select": sfx.play_select()
			"tick": sfx.play_tick()
			"chime": sfx.play_chime()
			"locked": sfx.play_locked()
			"hint": sfx.play_hint()
			"solve": sfx.play_solve()
			"card": sfx.play_card()
			_: sfx.play_page()


# ── Styling helpers ────────────────────────────────────────────────────────

func _sb(bg: Color, border: Color = Color.TRANSPARENT, radius: int = 12, bw: int = 0, pad_h: float = 12.0, pad_v: float = 8.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(bw)
	sb.border_color = border
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _make_label(text: String, base_size: float, style: String = "bold", color: Color = Color.TRANSPARENT, align: int = HORIZONTAL_ALIGNMENT_CENTER, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	var font: Font = FONT_BOLD
	match style:
		"regular": font = FONT_REGULAR
		"italic": font = FONT_ITALIC
		"semibold": font = FONT_SEMIBOLD
		"bold": font = FONT_BOLD
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", _fs(base_size))
	l.add_theme_color_override("font_color", _light_text() if color == Color.TRANSPARENT else color)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _make_panel(bg: Color, border: Color, radius: int = 12, bw: int = 1, pad_h: float = 10.0, pad_v: float = 8.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sb(bg, border, radius, bw, pad_h, pad_v))
	return p


func _make_button(text: String, kind: String, node_name: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", FONT_BOLD)
	var base_fs := 12.5
	var height := 36.0
	var bg: Color = Palette.panel(_hc())
	var hover_bg: Color = Palette.panel_alt(_hc())
	var pressed_bg: Color = Palette.panel_alt(_hc())
	var border: Color = Palette.line(_hc())
	var bw := 1
	var fg: Color = Palette.text(_hc())
	var radius := 10
	match kind:
		"primary":
			base_fs = 14.5; height = 44.0; radius = 12
			bg = Palette.accent(_hc()); hover_bg = bg.lightened(0.08); pressed_bg = bg.darkened(0.10)
			border = Color.TRANSPARENT; bw = 0
			fg = Color("#15120A") if not _hc() else Color("#000000")
		"turn":
			base_fs = 14.0; height = 46.0; radius = 12
			bg = Palette.accent(_hc()); hover_bg = bg.lightened(0.08); pressed_bg = bg.darkened(0.10)
			border = Color("#F6D88C") if not _hc() else Color.TRANSPARENT; bw = 1 if not _hc() else 0
			fg = Color("#15120A") if not _hc() else Color("#000000")
		"secondary":
			base_fs = 12.5; height = 36.0
			hover_bg = bg.lightened(0.05) if not _hc() else Color("#242424")
			pressed_bg = bg.darkened(0.07) if not _hc() else Color("#050505")
		"small":
			base_fs = 11.0; height = 33.0
			bg = Palette.panel_alt(_hc())
			hover_bg = bg.lightened(0.05) if not _hc() else Color("#242424")
			pressed_bg = bg.darkened(0.07) if not _hc() else Color("#050505")
		"dark":
			base_fs = 12.0; height = 36.0
			bg = Color(0.05, 0.08, 0.13, 0.92) if not _hc() else Color("#0B0B0B")
			hover_bg = Color(0.08, 0.13, 0.20, 0.96) if not _hc() else Color("#1C1C1C")
			pressed_bg = Color(0.035, 0.06, 0.10, 0.96)
			border = Palette.accent(_hc()) if not _hc() else Palette.HC_ACCENT
			bw = 1
			fg = Palette.HC_ACCENT if _hc() else Palette.STAR
		"ghost":
			base_fs = 11.5; height = 28.0
			bg = Color(0, 0, 0, 0); hover_bg = Color(1, 1, 1, 0.06); pressed_bg = Color(1, 1, 1, 0.03)
			border = Color.TRANSPARENT; bw = 0
			fg = Palette.accent(_hc()) if not _hc() else Palette.HC_ACCENT
		"danger":
			base_fs = 12.0; height = 38.0
			bg = Color("#4A1D1A") if not _hc() else Color("#1A0000")
			hover_bg = Color("#642621") if not _hc() else Color("#330000")
			pressed_bg = Color("#33120F")
			border = Palette.EMBER; bw = 1
			fg = Color("#FFE4D8") if not _hc() else Color("#FF8A70")
	b.add_theme_font_size_override("font_size", _fs(base_fs))
	b.custom_minimum_size = Vector2(0, ceil(height * (1.14 if state.larger_text else 1.0)))
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_focus_color", fg)
	var dis_bg := bg
	var dis_fg := fg
	if kind == "primary" or kind == "turn":
		dis_bg = Color(0.22, 0.24, 0.28, 0.92) if not _hc() else Color("#232323")
		dis_fg = Color(0.62, 0.66, 0.72) if not _hc() else Color("#7A7A7A")
	elif kind == "dark" or kind == "ghost":
		dis_bg = Color(0.04, 0.05, 0.07, 0.72) if not _hc() else Color("#080808")
		dis_fg = Color(0.46, 0.50, 0.55) if not _hc() else Color("#6A6A6A")
	else:
		dis_bg = Color(0.80, 0.77, 0.70, 0.97) if not _hc() else Color("#121212")
		dis_fg = Color(0.37, 0.36, 0.32) if not _hc() else Color("#7A7A7A")
	b.add_theme_color_override("font_disabled_color", dis_fg)
	b.add_theme_stylebox_override("normal", _sb(bg, border, radius, bw, 10, 5))
	b.add_theme_stylebox_override("hover", _sb(hover_bg, border, radius, bw, 10, 5))
	b.add_theme_stylebox_override("pressed", _sb(pressed_bg, border, radius, bw, 10, 5))
	b.add_theme_stylebox_override("focus", _sb(bg, border, radius, bw, 10, 5))
	b.add_theme_stylebox_override("disabled", _sb(dis_bg, Color(border.r, border.g, border.b, 0.55), radius, bw, 10, 5))
	return b


func _add_button(parent: Node, text: String, kind: String, node_name: String, callback: Callable, expand_h: bool = true) -> Button:
	var b := _make_button(text, kind, node_name)
	if expand_h:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if callback.is_valid():
		b.pressed.connect(callback)
	parent.add_child(b)
	return b


func _make_screen_vbox(margin_h: float = 16.0, margin_v: float = 10.0) -> VBoxContainer:
	_clear_screen()
	_close_modal()
	var vp: Vector2 = _view_size()
	var side_margin: float = maxf(margin_h, (vp.x - 440.0) * 0.5)
	var margin := MarginContainer.new()
	margin.name = "ScreenMargin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", int(side_margin))
	margin.add_theme_constant_override("margin_right", int(side_margin))
	margin.add_theme_constant_override("margin_top", int(margin_v))
	margin.add_theme_constant_override("margin_bottom", int(margin_v))
	_screen_root.add_child(margin)
	var vb := VBoxContainer.new()
	vb.name = "ScreenBox"
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", _gap(6))
	margin.add_child(vb)
	return vb


func _make_title_bar(title_text: String, back_cb: Callable, back_name: String, accent: Color = Color.TRANSPARENT) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "TitleBar"
	row.add_theme_constant_override("separation", _gap(8))
	var back := _make_button("‹", "dark", back_name)
	back.custom_minimum_size = Vector2(36, 36)
	back.add_theme_font_size_override("font_size", _fs(22.0))
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if back_cb.is_valid():
		back.pressed.connect(back_cb)
	row.add_child(back)
	var title := _make_label(title_text, 17.0, "bold", Palette.accent(_hc()) if accent == Color.TRANSPARENT else accent, HORIZONTAL_ALIGNMENT_LEFT, true)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	return row


func _chapter_accent(ch: int) -> Color:
	return Palette.chapter_accent(ch, _hc())


func _chapter_title_color(ch: int) -> Color:
	if _hc():
		return Palette.HC_ACCENT
	return Palette.theme(ch)[3]


# ── Toast / screen plumbing ────────────────────────────────────────────────

func _toast(text: String) -> void:
	if _toast_panel == null:
		return
	_toast_label.text = text
	_toast_label.add_theme_font_size_override("font_size", _fs(11.5))
	_toast_panel.visible = true
	_toast_panel.reset_size()
	var vp: Vector2 = _view_size()
	var sz: Vector2 = _toast_panel.get_combined_minimum_size()
	_toast_panel.position = Vector2((vp.x - sz.x) * 0.5, vp.y - 74.0)
	_toast_left = 2.4


func _clear_screen() -> void:
	if _screen_root == null:
		return
	for c in _screen_root.get_children():
		_screen_root.remove_child(c)
		c.queue_free()
	_board = null
	_hud_kicker = null
	_hud_title = null
	_moves_label = null
	_selected_label = null
	_coupling_label = null
	_hint_label = null
	_turn_left_button = null
	_turn_right_button = null
	_hint_button = null
	_undo_button = null
	_reset_button = null


func _close_modal() -> void:
	if _modal_root == null:
		return
	for c in _modal_root.get_children():
		_modal_root.remove_child(c)
		c.queue_free()
	_modal_root.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _apply_backdrop(chapter: int) -> void:
	_backdrop.set_scene(chapter, _hc(), state.reduce_motion)


func _refresh_current_screen() -> void:
	_apply_backdrop(_screen_chapter())
	match _screen:
		"journey": _show_journey()
		"chapter": _show_chapter(_chapter_idx)
		"game": _build_game_hud()
		"atlas": _show_atlas()
		"ledger": _show_ledger()
		"settings": _show_settings()
		"howto": _show_how_to(_howto_return)
		_: _show_title()


func _screen_chapter() -> int:
	match _screen:
		"title": return 5
		"journey": return clampi(_chapter_idx, 0, 5)
		"chapter": return clampi(_chapter_idx, 0, 5)
		"game": return _current_chapter()
		"atlas": return clampi(_chapter_idx, 0, 5)
		"ledger": return 5
		"howto": return clampi(_chapter_idx, 0, 5)
		"settings": return 5
		_: return 5


func _current_chapter() -> int:
	match state.mode:
		"daily": return 1
		"weekly": return 4
		_:
			var d: Dictionary = Data.dial_by_id(state.puzzle_id)
			return int(d.get("chapter", 0))


func _has_progress() -> bool:
	return state.campaign_completed_count() > 0 or not state.daily_done.is_empty() or not state.weekly_done.is_empty() or not state.cards.is_empty()


# ── Title screen ───────────────────────────────────────────────────────────

func _show_title() -> void:
	_screen = "title"
	_chapter_idx = 0
	_reset_all_armed = false
	_reset_board_armed = false
	_apply_backdrop(5)
	var vb := _make_screen_vbox(16, 8)
	vb.add_theme_constant_override("separation", _gap(5))

	var kicker := _make_label("HALDEN REACH OBSERVATORY", 8.5, "semibold", _chapter_accent(5))
	vb.add_child(kicker)
	var title := _make_label("THE TURNING SKY", 28.0, "bold", _light_text())
	vb.add_child(title)
	var sub := _make_label("A Clockwork Ring Puzzle", 12.0, "italic", _light_muted())
	vb.add_child(sub)

	var art_wrap := CenterContainer.new()
	art_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := TitleArt.new()
	art.name = "TitleArt"
	art.custom_minimum_size = Vector2(326, 246)
	art.set_scene(5, _hc(), state.reduce_motion)
	art_wrap.add_child(art)
	vb.add_child(art_wrap)

	if _has_progress():
		var prog := _make_label("%d / 36 dials  ·  %d / 108 stars  ·  %d / 12 constellations" % [state.campaign_completed_count(), state.total_stars(), state.cards.size()], 9.5, "semibold", _light_muted())
		vb.add_child(prog)

	var start_text := "CONTINUE THE TURNING" if _has_progress() else "BEGIN THE TURNING"
	var start_btn := _add_button(vb, start_text, "primary", "StartButton", Callable(self, "_show_journey"))
	start_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var grid := GridContainer.new()
	grid.name = "TitleGrid"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", _gap(7))
	grid.add_theme_constant_override("v_separation", _gap(6))
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(grid)
	var daily_btn := _add_button(grid, "EVENING EPHEMERIS", "secondary", "DailyButton", Callable(self, "_start_daily_from_ui"))
	daily_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var weekly_btn := _add_button(grid, "GRAND ALIGNMENT", "secondary", "WeeklyButton", Callable(self, "_start_weekly_from_ui"))
	weekly_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var atlas_btn := _add_button(grid, "CELESTIAL ATLAS", "secondary", "AtlasButton", Callable(self, "_show_atlas"))
	atlas_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var settings_btn := _add_button(grid, "SETTINGS", "secondary", "SettingsButton", Callable(self, "_show_settings"))
	settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var how_btn := _add_button(vb, "HOW TO PLAY", "ghost", "HowToPlayButton", Callable(self, "_show_how_to").bind("title"))
	how_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


# ── Journey: chapter select ────────────────────────────────────────────────

func _chapter_stars(ch: int) -> int:
	var total := 0
	for d in Data.DIALS:
		if int(d["chapter"]) == ch:
			var sid := str(d["id"])
			total += int(state.completed_dials.get(sid, 0))
	return total


func _show_journey() -> void:
	_screen = "journey"
	_chapter_idx = 0
	_apply_backdrop(0)
	var vb := _make_screen_vbox(14, 10)
	vb.add_child(_make_title_bar("THE JOURNEY", Callable(self, "_show_title"), "JourneyBackButton"))
	var stat_text := "%d / 36 dials aligned  ·  %d / 108 stars  ·  Rank: %s" % [state.campaign_completed_count(), state.total_stars(), state.current_rank()]
	vb.add_child(_make_label(stat_text, 10.0, "semibold", _light_muted()))

	var scroll := ScrollContainer.new()
	scroll.name = "JourneyScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "ChapterList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", _gap(7))
	scroll.add_child(list)

	for i in range(Data.CHAPTERS.size()):
		var ch: Dictionary = Data.CHAPTERS[i]
		var unlocked: bool = state.chapter_unlocked(i)
		var done := state.chapter_done_count(i)
		var stars := _chapter_stars(i)
		var is_complete: bool = state.is_chapter_complete(i)
		var head := "CHAPTER %s  ·  %s" % [str(ch["tab"]), str(ch["name"]).to_upper()]
		var status := ("COMPLETE" if is_complete else ("%d / 6 dials  ·  %d / 18 stars" % [done, stars])) if unlocked else "LOCKED — complete the previous chapter"
		var text := "%s\n%s\n%s" % [head, str(ch["tagline"]), status]
		var kind := "secondary" if unlocked else "small"
		var btn := _make_button(text, kind, "ChapterCard%d" % i)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size = Vector2(0, ceil(62.0 * (1.18 if state.larger_text else 1.0)))
		btn.add_theme_font_size_override("font_size", _fs(10.5))
		if not unlocked:
			btn.disabled = true
		btn.pressed.connect(_open_chapter.bind(i))
		list.add_child(btn)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", _gap(8))
	vb.add_child(bottom)
	_add_button(bottom, "SKY LEDGER", "dark", "LedgerButton", Callable(self, "_show_ledger"))
	_add_button(bottom, "TITLE", "secondary", "JourneyTitleButton", Callable(self, "_show_title"))


func _open_chapter(idx: int) -> void:
	if not state.chapter_unlocked(idx):
		_toast("Complete the previous chapter to open this one.")
		_play("locked")
		return
	_play("page")
	_show_chapter(idx)


func _show_chapter(idx: int) -> void:
	_screen = "chapter"
	_chapter_idx = clampi(idx, 0, Data.CHAPTERS.size() - 1)
	_apply_backdrop(_chapter_idx)
	var ch: Dictionary = Data.CHAPTERS[_chapter_idx]
	var accent := _chapter_title_color(_chapter_idx)
	var vb := _make_screen_vbox(14, 10)
	vb.add_child(_make_title_bar("CHAPTER %s" % str(ch["tab"]), Callable(self, "_show_journey"), "ChapterBackButton", accent))
	vb.add_child(_make_label(str(ch["name"]), 24.0, "bold", accent, HORIZONTAL_ALIGNMENT_CENTER, true))
	var tag := _make_label(str(ch["tagline"]), 11.5, "italic", _light_muted(), HORIZONTAL_ALIGNMENT_CENTER, true)
	vb.add_child(tag)

	var prog_row := HBoxContainer.new()
	prog_row.alignment = BoxContainer.ALIGNMENT_CENTER
	prog_row.add_theme_constant_override("separation", _gap(8))
	var note_btn := _make_button("CHAPTER NOTE", "ghost", "ChapterNoteButton")
	note_btn.pressed.connect(_show_chapter_note.bind(_chapter_idx, ""))
	prog_row.add_child(note_btn)
	var prog := _make_label("%d / 6 dials  ·  %d / 18 stars" % [state.chapter_done_count(_chapter_idx), _chapter_stars(_chapter_idx)], 10.0, "semibold", _light_muted())
	prog_row.add_child(prog)
	vb.add_child(prog_row)

	var grid := GridContainer.new()
	grid.name = "DialGrid"
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", _gap(7))
	grid.add_theme_constant_override("v_separation", _gap(7))
	vb.add_child(grid)
	for d in Data.DIALS:
		if int(d["chapter"]) != _chapter_idx:
			continue
		var did := str(d["id"])
		var unlocked: bool = state.is_dial_unlocked(did)
		var best := state.best_stars_for(did)
		var star_line := ("Not yet aligned" if best == 0 else ("Best: %d / 3 stars" % best if best < 3 else "Perfect: 3 / 3 stars")) if unlocked else "Locked — align the previous dial"
		var text := "DIAL %d\n%s\n%s" % [int(d["slot"]) + 1, str(d["title"]), star_line]
		var kind := "secondary" if unlocked else "small"
		var btn := _make_button(text, kind, "DialCard_%s" % did)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size = Vector2(0, ceil(80.0 * (1.16 if state.larger_text else 1.0)))
		btn.add_theme_font_size_override("font_size", _fs(11.5))
		if not unlocked:
			btn.disabled = true
		elif best == 3 and not _hc():
			btn.add_theme_color_override("font_color", Color("#6B4A12"))
		btn.pressed.connect(_on_dial_card_clicked.bind(did))
		grid.add_child(btn)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", _gap(8))
	vb.add_child(bottom)
	_add_button(bottom, "JOURNEY", "secondary", "ChapterJourneyButton", Callable(self, "_show_journey"))
	_add_button(bottom, "NEXT CHAPTER", "dark", "NextChapterButton", Callable(self, "_next_chapter"))


func _next_chapter() -> void:
	var nxt := _chapter_idx + 1
	if nxt >= Data.CHAPTERS.size():
		_toast("This is the final chapter. The sky is waiting.")
		_play("locked")
		return
	if not state.chapter_unlocked(nxt):
		_toast("Complete all six dials here to open the next chapter.")
		_play("locked")
		return
	_show_chapter(nxt)


func _on_dial_card_clicked(id: String) -> void:
	if not state.is_dial_unlocked(id):
		_toast("Align the previous dial to wake this one.")
		_play("locked")
		return
	var d: Dictionary = Data.dial_by_id(id)
	var ch := int(d.get("chapter", 0))
	if int(d.get("slot", 0)) == 0 and state.chapter_done_count(ch) == 0 and state.best_stars_for(id) == 0:
		_show_chapter_note(ch, id)
		return
	_start_campaign_dial(id)


func _show_chapter_note(ch: int, pending_dial: String) -> void:
	var chapter: Dictionary = Data.CHAPTERS[ch]
	var accent := _chapter_title_color(ch)
	var body := str(chapter["intro"])
	var pending_slot := 1
	if not pending_dial.is_empty():
		var pd: Dictionary = Data.dial_by_id(pending_dial)
		pending_slot = int(pd.get("slot", 0)) + 1
		body += "\n\nDial %d: %s" % [pending_slot, str(pd.get("title", ""))]
	var buttons := []
	if not pending_dial.is_empty():
		buttons.append({"text": "BEGIN DIAL %d" % pending_slot, "name": "BeginDialButton", "kind": "primary", "callback": Callable(self, "_start_campaign_dial").bind(pending_dial)})
		buttons.append({"text": "NOT YET", "name": "NoteCloseButton", "kind": "secondary"})
	else:
		buttons.append({"text": "CLOSE", "name": "NoteCloseButton", "kind": "primary"})
	_show_modal("CHAPTER %s  ·  %s" % [str(chapter["tab"]), str(chapter["name"]).to_upper()], body, buttons, [], accent)
	_play("page")


# ── Game HUD ───────────────────────────────────────────────────────────────

func _start_campaign_dial(id: String) -> void:
	var p: Dictionary = state.start_campaign(id)
	if p.is_empty():
		_toast("That dial is missing from the observatory.")
		return
	_screen = "game"
	_chapter_idx = int(p.get("chapter", 0))
	_reset_board_armed = false
	_hint_message = DEFAULT_HINT
	_play("page")
	_build_game_hud()


func _start_daily_from_ui() -> void:
	state.forced_date = forced_date
	var p: Dictionary = state.start_daily(_today())
	if p.is_empty():
		_toast("No evening ephemeris is ready.")
		return
	_screen = "game"
	_chapter_idx = 1
	_reset_board_armed = false
	_hint_message = DEFAULT_HINT
	_play("page")
	_build_game_hud()
	if state.daily_done.has(state.active_key):
		_toast("Today's ephemeris is already marked. Replay for a higher star count.")


func _start_weekly_from_ui() -> void:
	state.forced_date = forced_date
	var p: Dictionary = state.start_weekly(_today())
	if p.is_empty():
		_toast("No grand alignment is ready.")
		return
	_screen = "game"
	_chapter_idx = 4
	_reset_board_armed = false
	_hint_message = DEFAULT_HINT
	_play("page")
	_build_game_hud()
	if state.weekly_done.has(state.active_key):
		_toast("This week's seal is already claimed. Replay for a higher star count.")


func _hud_kicker_text() -> String:
	match state.mode:
		"daily":
			return "EVENING EPHEMERIS"
		"weekly":
			return "GRAND ALIGNMENT"
		_:
			var d: Dictionary = Data.dial_by_id(state.puzzle_id)
			var ch: Dictionary = Data.CHAPTERS[int(d.get("chapter", 0))]
			return "CHAPTER %s  ·  DIAL %d" % [str(ch["tab"]), int(d.get("slot", 0)) + 1]


func _hud_title_text() -> String:
	match state.mode:
		"daily":
			return str(state.puzzle.get("title", "Evening Ephemeris"))
		"weekly":
			return str(state.puzzle.get("title", "Grand Alignment"))
		_:
			return str(state.puzzle.get("title", "The Turning"))


func _build_game_hud() -> void:
	_apply_backdrop(_current_chapter())
	var accent := _chapter_title_color(_current_chapter())
	var vp: Vector2 = _view_size()
	var vb := _make_screen_vbox(14, 8)
	vb.add_theme_constant_override("separation", _gap(5))

	# Header row: back, kicker + title, moves/par
	var top := HBoxContainer.new()
	top.name = "HudTop"
	top.add_theme_constant_override("separation", _gap(7))
	vb.add_child(top)
	var back := _make_button("‹", "dark", "GameBackButton")
	back.custom_minimum_size = Vector2(34, 38)
	back.add_theme_font_size_override("font_size", _fs(21.0))
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(_back_from_game)
	top.add_child(back)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 0)
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(title_box)
	_hud_kicker = _make_label(_hud_kicker_text(), 8.0, "semibold", accent, HORIZONTAL_ALIGNMENT_LEFT)
	title_box.add_child(_hud_kicker)
	_hud_title = _make_label(_hud_title_text(), 13.0, "bold", _light_text(), HORIZONTAL_ALIGNMENT_LEFT, true)
	_hud_title.name = "HudTitle"
	_hud_title.max_lines_visible = 2
	title_box.add_child(_hud_title)
	_moves_label = _make_label("", 9.5, "bold", _light_text(), HORIZONTAL_ALIGNMENT_RIGHT)
	_moves_label.name = "MovesLabel"
	_moves_label.custom_minimum_size = Vector2(74, 0)
	top.add_child(_moves_label)

	# Orrery board
	var side := minf(vp.x - 28.0, 344.0)
	side = minf(side, vp.y * 0.53)
	var center_wrap := CenterContainer.new()
	center_wrap.name = "BoardWrap"
	center_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(center_wrap)
	_board = OrreryBoard.new()
	_board.name = "OrreryBoard"
	_board.custom_minimum_size = Vector2(side, side)
	center_wrap.add_child(_board)
	_board.setup(state.puzzle, state.state, _current_chapter(), _hc(), state.reduce_motion)
	_board.selected = clampi(state.selected, 0, maxi(state.ring_count() - 1, 0))
	_board.solved = state.solved
	_board.hint_ring = state.hint_ring
	_board.hint_dir = state.hint_dir
	_board.sync_state(state.state, state.solved)
	if state.hint_ring >= 0:
		_board.selected = clampi(state.hint_ring, 0, maxi(state.ring_count() - 1, 0))
	_board.ring_tapped.connect(_on_ring_tapped)

	# Selection / coupling panel
	var info_panel := _make_panel(Color(0.03, 0.055, 0.095, 0.86) if not _hc() else Color("#050505"), Color(accent.r, accent.g, accent.b, 0.42), 11, 1, 11, 6)
	info_panel.name = "SelectionPanel"
	vb.add_child(info_panel)
	var info_box := VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 1)
	info_panel.add_child(info_box)
	_selected_label = _make_label("", 10.5, "bold", accent, HORIZONTAL_ALIGNMENT_LEFT)
	_selected_label.name = "SelectedLabel"
	info_box.add_child(_selected_label)
	_coupling_label = _make_label("", 10.5, "regular", _light_muted(), HORIZONTAL_ALIGNMENT_LEFT, true)
	_coupling_label.name = "CouplingLabel"
	info_box.add_child(_coupling_label)

	# Turn row
	var turn_row := HBoxContainer.new()
	turn_row.name = "TurnRow"
	turn_row.add_theme_constant_override("separation", _gap(8))
	vb.add_child(turn_row)
	_turn_left_button = _add_button(turn_row, "TURN LEFT  ←", "turn", "TurnLeftButton", Callable(self, "_turn_selected").bind(-1))
	_turn_right_button = _add_button(turn_row, "TURN RIGHT  →", "turn", "TurnRightButton", Callable(self, "_turn_selected").bind(1))

	# Utility row
	var util_row := HBoxContainer.new()
	util_row.name = "UtilityRow"
	util_row.add_theme_constant_override("separation", _gap(7))
	vb.add_child(util_row)
	_hint_button = _add_button(util_row, "HINT", "secondary", "HintButton", Callable(self, "_on_hint_pressed"))
	_undo_button = _add_button(util_row, "UNDO", "secondary", "UndoButton", Callable(self, "_on_undo_pressed"))
	_reset_button = _add_button(util_row, "RESET", "secondary", "ResetButton", Callable(self, "_on_reset_board_pressed"))

	_hint_label = _make_label("", 10.5, "regular", _light_muted(), HORIZONTAL_ALIGNMENT_CENTER, true)
	_hint_label.name = "HintLabel"
	_hint_label.custom_minimum_size = Vector2(0, ceil(32.0 * (1.14 if state.larger_text else 1.0)))
	_hint_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vb.add_child(_hint_label)

	_update_hud()


func _back_from_game() -> void:
	_play("page")
	if state.mode == "campaign":
		_show_chapter(_current_chapter())
	else:
		_show_title()


func _default_hint_text() -> String:
	if state.puzzle.is_empty():
		return DEFAULT_HINT
	var idx := clampi(state.selected, 0, maxi(state.ring_count() - 1, 0))
	if state.mode == "campaign":
		if state.puzzle_id == "d01" and state.moves == 0:
			return "Ring 1 is selected. Press TURN LEFT or TURN RIGHT once to move its star one stop toward the gold notch."
		if state.puzzle_id == "d02" and state.moves == 0:
			return "New: Ring 1 and Ring 3 are linked with a + badge. Turning one turns the other with it."
		if state.puzzle_id == "d04" and state.moves == 0:
			return "New: Ring 2 is a one-way ratchet. It only turns clockwise — TURN LEFT is disabled for it."
		if state.puzzle_id == "d01" and state.moves >= 1:
			return "Keep matching every star to its gold notch. Tap another ring to select it, or press HINT."
	return "Turn Ring %d with the keys below. Linked rings answer the turn." % (idx + 1)


func _update_hud() -> void:
	if _moves_label != null:
		_moves_label.text = "MOVES %d\nPAR %d" % [state.moves, state.par()]
	if _hud_kicker != null:
		_hud_kicker.text = _hud_kicker_text()
	if _hud_title != null:
		_hud_title.text = _hud_title_text()
	if state.puzzle.is_empty():
		return
	var n := state.ring_count()
	var idx := clampi(state.selected, 0, maxi(n - 1, 0))
	var is_ratchet: bool = bool(state.puzzle["ratchet"][idx]) if idx < state.puzzle["ratchet"].size() else false
	if _selected_label != null:
		_selected_label.text = "RING %d OF %d  ·  %s" % [idx + 1, n, "ONE-WAY RATCHET" if is_ratchet else "FREE TURN"]
	if _coupling_label != null:
		var ctext: String = state.coupling_text(idx)
		if is_ratchet:
			ctext += " Turns clockwise only."
		_coupling_label.text = ctext
	if _turn_left_button != null:
		_turn_left_button.disabled = state.solved or is_ratchet
	if _turn_right_button != null:
		_turn_right_button.disabled = state.solved
	if _undo_button != null:
		_undo_button.disabled = state.solved or state.undo_stack.is_empty()
	if _hint_button != null:
		_hint_button.disabled = state.solved
	if _reset_button != null:
		_reset_button.disabled = state.solved or (state.moves == 0 and state.undo_stack.is_empty())
		_reset_button.text = "RESET AGAIN?" if _reset_board_armed else "RESET"
		_reset_button.add_theme_font_size_override("font_size", _fs(10.5 if _reset_board_armed else 12.5))
	if _hint_label != null:
		if state.solved:
			_hint_label.text = "Every star is home. The dial is aligned."
		elif not _hint_message.is_empty() and _hint_message != DEFAULT_HINT:
			_hint_label.text = _hint_message
		elif _hint_message == DEFAULT_HINT or _hint_message.is_empty():
			_hint_label.text = _default_hint_text()
		else:
			_hint_label.text = DEFAULT_HINT


func _on_ring_tapped(idx: int) -> void:
	if state.solved or state.puzzle.is_empty():
		return
	state.selected = clampi(idx, 0, state.ring_count() - 1)
	state.hint_ring = -1
	state.hint_dir = 0
	if _board != null:
		_board.selected = state.selected
		_board.hint_ring = -1
		_board.hint_dir = 0
		_board.queue_redraw()
	_reset_board_armed = false
	_hint_message = ""
	_update_hud()
	_play("select")


func _turn_selected(dir: int) -> void:
	if state.solved or state.puzzle.is_empty():
		return
	var res: Dictionary = state.rotate(state.selected, dir)
	if not bool(res.get("ok", false)):
		if str(res.get("reason", "")) == "ratchet":
			_toast("One-way ratchet: this ring only turns clockwise.")
			_hint_message = "This ring is a one-way ratchet. Use TURN RIGHT to move it."
			_play("locked")
			_update_hud()
		return
	_reset_board_armed = false
	_hint_message = ""
	if _board != null:
		_board.selected = state.selected
		_board.hint_ring = -1
		_board.hint_dir = 0
		_board.sync_state(state.state, state.solved)
	_update_hud()
	if bool(res.get("solved", false)):
		_on_puzzle_solved(res)
	else:
		_play("tick")


func _on_puzzle_solved(res: Dictionary) -> void:
	_play("solve")
	_update_hud()
	_show_solve_modal(res)


func _on_hint_pressed() -> void:
	if state.solved or state.puzzle.is_empty():
		return
	var h: Dictionary = state.hint()
	var hring := int(h.get("ring", -1))
	_hint_message = str(h.get("text", ""))
	_reset_board_armed = false
	if _board != null:
		_board.hint_ring = hring
		_board.hint_dir = int(h.get("dir", 0))
		if hring >= 0:
			state.selected = hring
			_board.selected = hring
		_board.queue_redraw()
	_play("hint" if hring >= 0 else "chime")
	_update_hud()


func _on_undo_pressed() -> void:
	if state.puzzle.is_empty():
		return
	if state.undo():
		_reset_board_armed = false
		_hint_message = "Move undone."
		if _board != null:
			_board.selected = state.selected
			_board.hint_ring = -1
			_board.hint_dir = 0
			_board.sync_state(state.state, state.solved)
		_play("page")
		_update_hud()


func _on_reset_board_pressed() -> void:
	if state.solved or state.puzzle.is_empty():
		return
	if not _reset_board_armed:
		if state.moves == 0 and state.undo_stack.is_empty():
			return
		_reset_board_armed = true
		_hint_message = "Tap RESET again to return every ring to its opening position."
		_update_hud()
		return
	_reset_board_armed = false
	state.reset_board()
	_hint_message = "Dial returned to its opening position."
	if _board != null:
		_board.selected = state.selected
		_board.hint_ring = -1
		_board.hint_dir = 0
		_board.sync_state(state.state, state.solved)
	_play("page")
	_update_hud()


# ── Solve / ending modals ──────────────────────────────────────────────────

func _next_dial_in_chapter(id: String) -> String:
	var d: Dictionary = Data.dial_by_id(id)
	if d.is_empty() or int(d.get("slot", 0)) >= 5:
		return ""
	var next_id := "d%02d" % (int(str(id).substr(1)) + 1)
	var nd: Dictionary = Data.dial_by_id(next_id)
	if nd.is_empty() or int(nd.get("chapter", -1)) != int(d.get("chapter", -2)):
		return ""
	return next_id


func _show_solve_modal(res: Dictionary) -> void:
	var stars := int(res.get("stars", 0))
	var rewards: Array = res.get("rewards", [])
	var title_text := "DIAL ALIGNED"
	var body_parts := []
	var buttons := []
	var extra := StarRow.new()
	extra.name = "SolveStars"
	extra.custom_minimum_size = Vector2(170, 36)
	extra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	extra.set_stars(stars, 3, _hc(), 12.0)

	var has_new_card := false
	var has_new_lens := false
	var has_ending := false
	for r in rewards:
		var rt := str(r.get("type", ""))
		var is_new := bool(r.get("new", false))
		if rt == "card":
			has_new_card = has_new_card or is_new
			var card: Dictionary = Data.card_by_id(str(r.get("id", "")))
			if is_new:
				body_parts.append("New constellation recovered: %s." % str(card.get("name", "Unknown star")))
		elif rt == "lens":
			has_new_lens = has_new_lens or is_new
			var chd: Dictionary = Data.CHAPTERS[int(r.get("chapter", 0))]
			if is_new:
				body_parts.append("New lens recovered: %s." % str(chd.get("lens_name", "Orrery lens")))
		elif rt == "ending" and is_new:
			has_ending = true
		elif rt == "daily":
			if is_new:
				body_parts.append("Today is marked in the Sky Ledger. A new evening ephemeris will arrive tomorrow.")
			else:
				body_parts.append("Replay recorded. Your best star count is kept.")
			body_parts.append("Daily streak: %d day(s)  ·  Longest: %d." % [state.daily_streak_current(), state.daily_streak_best()])
		elif rt == "weekly":
			var seal_name := str(Data.WEEKLY_SEALS[int(r.get("pool", 0)) % Data.WEEKLY_SEALS.size()])
			if is_new:
				body_parts.append("Seal earned: %s." % seal_name)
			else:
				body_parts.append("This week's seal (%s) was already in your ledger. Replay recorded." % seal_name)
			body_parts.append("Weekly seals: %d / 8." % state.weekly_seal_count())

	match state.mode:
		"campaign":
			title_text = "DIAL ALIGNED"
			body_parts.append(str(state.puzzle.get("story", "The ring settles into its notch.")))
			if body_parts.size() == 1 and not has_ending:
				body_parts.append("Recorded in the Sky Ledger.")
			var next_dial := _next_dial_in_chapter(str(state.puzzle_id))
			if has_ending:
				buttons.append({"text": "SEE THE DAWN", "name": "ContinueButton", "kind": "primary", "callback": Callable(self, "_show_ending_modal")})
			elif not next_dial.is_empty():
				buttons.append({"text": "NEXT DIAL  →", "name": "NextDialButton", "kind": "primary", "callback": Callable(self, "_start_campaign_dial").bind(next_dial)})
				buttons.append({"text": "BACK TO CHAPTER", "name": "ContinueButton", "kind": "secondary", "callback": Callable(self, "_show_chapter").bind(_current_chapter())})
			else:
				buttons.append({"text": "BACK TO CHAPTER", "name": "ContinueButton", "kind": "primary", "callback": Callable(self, "_show_chapter").bind(_current_chapter())})
			if (has_new_card or has_new_lens) and not has_ending:
				buttons.append({"text": "OPEN CELESTIAL ATLAS", "name": "SolveAtlasButton", "kind": "secondary", "callback": Callable(self, "_show_atlas")})
		"daily":
			title_text = "EVENING EPHEMERIS"
			buttons.append({"text": "RETURN TO TITLE", "name": "ContinueButton", "kind": "primary", "callback": Callable(self, "_show_title")})
			buttons.append({"text": "SKY LEDGER", "name": "SolveLedgerButton", "kind": "secondary", "callback": Callable(self, "_show_ledger")})
		"weekly":
			title_text = "GRAND ALIGNMENT"
			buttons.append({"text": "RETURN TO TITLE", "name": "ContinueButton", "kind": "primary", "callback": Callable(self, "_show_title")})
			buttons.append({"text": "SKY LEDGER", "name": "SolveLedgerButton", "kind": "secondary", "callback": Callable(self, "_show_ledger")})

	var body := "\n\n".join(body_parts)
	_show_modal(title_text, body, buttons, [extra], _chapter_title_color(_current_chapter()))
	if has_new_card or has_new_lens:
		_play("card")


func _show_ending_modal() -> void:
	_screen = "ledger"
	_apply_backdrop(5)
	var card: Dictionary = Data.card_by_id("c11")
	var art := ConstellationView.new()
	art.name = "EndingConstellation"
	art.custom_minimum_size = Vector2(250, 124)
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	art.setup(card, true, 5, _hc(), state.reduce_motion)
	var body := "The last star settles into its notch. Above you, the dome opens on a sky that seems to turn with the brass.\n\nIn Master Quill's letter you find a single line: 'I did not leave because the work was finished. I left because it was yours.'\n\nBelow Halden Reach, the fishing fleet carries your new chart safely home. Tomorrow the rings will need turning again — and you will be here, keeping the sky."
	var buttons := [
		{"text": "RETURN TO TITLE", "name": "EndingButton", "kind": "primary", "callback": Callable(self, "_show_title")},
		{"text": "SKY LEDGER", "name": "EndingLedgerButton", "kind": "secondary", "callback": Callable(self, "_show_ledger")},
	]
	_show_modal("THE SKY TURNS", body, buttons, [art], _chapter_title_color(5))
	_play("chime")


# ── Daily / Weekly informative routing ─────────────────────────────────────

func _start_daily_from_title() -> void:
	_start_daily_from_ui()


func _start_weekly_from_title() -> void:
	_start_weekly_from_ui()


# ── Modal implementation ───────────────────────────────────────────────────

func _show_modal(title_text: String, body_text: String, buttons: Array, extras: Array = [], accent: Color = Color.TRANSPARENT) -> void:
	_close_modal()
	_modal_root.mouse_filter = Control.MOUSE_FILTER_STOP
	var accent_col: Color = Palette.accent(_hc()) if accent == Color.TRANSPARENT else accent
	var dim := ColorRect.new()
	dim.name = "ModalDim"
	dim.color = Color(0.0, 0.0, 0.0, 0.68)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_root.add_child(dim)

	var center := CenterContainer.new()
	center.name = "ModalCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_root.add_child(center)

	var vp: Vector2 = _view_size()
	var panel := PanelContainer.new()
	panel.name = "ModalPanel"
	panel.custom_minimum_size.x = minf(vp.x - 36.0, 332.0)
	var pbg := Color(0.032, 0.055, 0.094, 0.985) if not _hc() else Color("#050505")
	panel.add_theme_stylebox_override("panel", _sb(pbg, accent_col, 16, 1, 16, 14))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.name = "ModalBox"
	vb.add_theme_constant_override("separation", _gap(9))
	panel.add_child(vb)

	var title_lbl := _make_label(title_text, 17.0, "bold", accent_col if not _hc() else Palette.HC_ACCENT, HORIZONTAL_ALIGNMENT_CENTER, true)
	title_lbl.name = "ModalTitle"
	vb.add_child(title_lbl)

	for ex in extras:
		if ex is Control:
			var ctl: Control = ex
			if ctl.size_flags_horizontal == Control.SIZE_FILL:
				ctl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			vb.add_child(ctl)

	if not body_text.is_empty():
		var body_lbl := _make_label(body_text, 12.0, "regular", Color("#F8EBCB") if not _hc() else Color("#FFFFFF"), HORIZONTAL_ALIGNMENT_LEFT, true)
		body_lbl.name = "ModalBody"
		body_lbl.add_theme_constant_override("line_spacing", 3)
		vb.add_child(body_lbl)

	for bdef in buttons:
		var bdict: Dictionary = bdef
		var btn := _make_button(str(bdict.get("text", "OK")), str(bdict.get("kind", "primary")), str(bdict.get("name", "ModalButton")))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cb: Callable = bdict.get("callback", Callable())
		var do_close: bool = bool(bdict.get("close", true))
		btn.pressed.connect(_run_modal_action.bind(cb, do_close))
		vb.add_child(btn)


func _run_modal_action(cb: Callable, do_close: bool) -> void:
	if do_close:
		_close_modal()
	if cb.is_valid():
		cb.call()


# ── Celestial Atlas ────────────────────────────────────────────────────────

func _show_atlas() -> void:
	_screen = "atlas"
	_apply_backdrop(_chapter_idx if _chapter_idx > 0 else 5)
	var vb := _make_screen_vbox(14, 10)
	vb.add_child(_make_title_bar("CELESTIAL ATLAS", Callable(self, "_show_journey"), "AtlasBackButton"))
	var stat := "%d / 12 constellations  ·  %d / 6 lenses" % [state.cards.size(), state.lenses.size()]
	vb.add_child(_make_label(stat, 10.0, "semibold", _light_muted()))

	var scroll := ScrollContainer.new()
	scroll.name = "AtlasScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", _gap(8))
	scroll.add_child(list)

	var sec1 := _make_label("CONSTELLATIONS", 10.0, "semibold", Palette.accent(_hc()) if not _hc() else Palette.HC_ACCENT, HORIZONTAL_ALIGNMENT_LEFT)
	list.add_child(sec1)
	var grid := GridContainer.new()
	grid.name = "CardGrid"
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", _gap(6))
	grid.add_theme_constant_override("v_separation", _gap(6))
	list.add_child(grid)
	for c in Data.CARDS:
		var cid := str(c["id"])
		var unlocked: bool = state.cards.has(cid)
		var cname := str(c["name"]) if unlocked else "??? "
		var status := "Recovered" if unlocked else "Locked"
		var btn := _make_button("%s\n%s" % [cname, status], "secondary" if unlocked else "small", "Card_%s" % cid)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, ceil(52.0 * (1.14 if state.larger_text else 1.0)))
		btn.add_theme_font_size_override("font_size", _fs(10.5))
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.pressed.connect(_on_card_pressed.bind(cid))
		grid.add_child(btn)

	var sec2 := _make_label("ORRERY LENSES", 10.0, "semibold", Palette.accent(_hc()) if not _hc() else Palette.HC_ACCENT, HORIZONTAL_ALIGNMENT_LEFT)
	list.add_child(sec2)
	var lgrid := GridContainer.new()
	lgrid.name = "LensGrid"
	lgrid.columns = 2
	lgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lgrid.add_theme_constant_override("h_separation", _gap(6))
	lgrid.add_theme_constant_override("v_separation", _gap(6))
	list.add_child(lgrid)
	for li in range(Data.LENSES.size()):
		var lens: Dictionary = Data.LENSES[li]
		var lunlocked: bool = state.lenses.has(str(li))
		var lname := str(lens["name"]) if lunlocked else "??? "
		var lstatus := "Recovered" if lunlocked else "Locked"
		var lbtn := _make_button("%s\n%s" % [lname, lstatus], "secondary" if lunlocked else "small", "Lens_%d" % li)
		lbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbtn.custom_minimum_size = Vector2(0, ceil(52.0 * (1.14 if state.larger_text else 1.0)))
		lbtn.add_theme_font_size_override("font_size", _fs(10.5))
		lbtn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbtn.pressed.connect(_on_lens_pressed.bind(li))
		lgrid.add_child(lbtn)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", _gap(8))
	vb.add_child(bottom)
	_add_button(bottom, "JOURNEY", "dark", "AtlasJourneyButton", Callable(self, "_show_journey"))
	_add_button(bottom, "TITLE", "secondary", "AtlasTitleButton", Callable(self, "_show_title"))


func _on_card_pressed(cid: String) -> void:
	var unlocked: bool = state.cards.has(cid)
	var card: Dictionary = Data.card_by_id(cid)
	if unlocked:
		_show_card_modal(card, true)
	elif not card.is_empty():
		_show_card_modal(card, false)


func _show_card_modal(card: Dictionary, unlocked: bool) -> void:
	var ch := int(card.get("chapter", 0))
	var chapter: Dictionary = Data.CHAPTERS[ch]
	var slot := int(card.get("slot", 3))
	var art := ConstellationView.new()
	art.name = "CardArt"
	art.custom_minimum_size = Vector2(252, 128)
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	art.setup(card, unlocked, ch, _hc(), state.reduce_motion)
	var title_text: String = str(card.get("name", "Unknown Star")) if unlocked else "UNDISCOVERED CONSTELLATION"
	var body := ""
	if unlocked:
		body = str(card.get("text", "")) + "\n\nRecovered in Chapter %s: %s." % [str(chapter["tab"]), str(chapter["name"])]
		_play("card")
	else:
		body = "The brass chart still shows an empty space here.\n\nAlign dial %d of Chapter %s — %s to recover this constellation." % [slot, str(chapter["tab"]), str(chapter["name"])]
		_play("locked")
	var buttons := [{"text": "CLOSE", "name": "CloseCardButton", "kind": "primary"}]
	_show_modal(title_text, body, buttons, [art], _chapter_title_color(ch))


func _on_lens_pressed(idx: int) -> void:
	var lens: Dictionary = Data.LENSES[idx]
	var unlocked: bool = state.lenses.has(str(idx))
	var chapter: Dictionary = Data.CHAPTERS[idx]
	var title_text: String = str(lens["name"]) if unlocked else "UNDISCOVERED LENS"
	var body := ""
	if unlocked:
		body = str(lens["text"]) + "\n\nRecovered by aligning all six dials of Chapter %s: %s." % [str(chapter["tab"]), str(chapter["name"])]
		_play("card")
	else:
		body = "A sixth dial still hides this lens.\n\nAlign all six dials of Chapter %s — %s to recover it." % [str(chapter["tab"]), str(chapter["name"])]
		_play("locked")
	var buttons := [{"text": "CLOSE", "name": "CloseLensButton", "kind": "primary"}]
	_show_modal(title_text, body, buttons, [], _chapter_title_color(idx))


# ── Sky Ledger ─────────────────────────────────────────────────────────────

func _stat_card(value_text: String, caption: String) -> PanelContainer:
	var accent := Palette.accent(_hc()) if not _hc() else Palette.HC_ACCENT
	var p := _make_panel(Color(0.03, 0.055, 0.095, 0.86) if not _hc() else Color("#080808"), Color(accent.r, accent.g, accent.b, 0.38), 11, 1, 10, 7)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	p.add_child(v)
	var num := _make_label(value_text, 18.0, "bold", _light_text())
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(num)
	var cap := _make_label(caption, 8.5, "semibold", _light_muted())
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cap)
	return p


func _show_ledger() -> void:
	_screen = "ledger"
	_apply_backdrop(5)
	var vb := _make_screen_vbox(14, 10)
	vb.add_child(_make_title_bar("SKY LEDGER", Callable(self, "_show_journey"), "LedgerBackButton"))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", _gap(9))
	scroll.add_child(content)

	var rank := _make_label(state.current_rank(), 23.0, "bold", _chapter_title_color(5), HORIZONTAL_ALIGNMENT_CENTER, true)
	content.add_child(rank)
	content.add_child(_make_label("KEEPER'S RANK", 8.5, "semibold", _light_muted()))
	var star_wrap := CenterContainer.new()
	var stars_row := StarRow.new()
	stars_row.name = "LedgerStars"
	stars_row.custom_minimum_size = Vector2(150, 30)
	var rank_idx := 0
	for pair in Data.RANKS:
		if state.campaign_completed_count() >= int(pair[0]):
			rank_idx += 1
	stars_row.set_stars(clampi(rank_idx, 0, 7), 7, _hc(), 8.5)
	star_wrap.add_child(stars_row)
	content.add_child(star_wrap)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", _gap(7))
	grid.add_theme_constant_override("v_separation", _gap(7))
	content.add_child(grid)
	grid.add_child(_stat_card("%d / 36" % state.campaign_completed_count(), "DIALS ALIGNED"))
	grid.add_child(_stat_card("%d / 108" % state.total_stars(), "STARS EARNED"))
	grid.add_child(_stat_card("%d / 12" % state.cards.size(), "CONSTELLATIONS"))
	grid.add_child(_stat_card("%d / 6" % state.lenses.size(), "ORRERY LENSES"))
	grid.add_child(_stat_card("%d day%s" % [state.daily_done.size(), "" if state.daily_done.size() == 1 else "s"], "DAILY MARKED"))
	grid.add_child(_stat_card("%d / 8" % state.weekly_seal_count(), "WEEKLY SEALS"))

	var streak_panel := _make_panel(Color(0.03, 0.055, 0.095, 0.86) if not _hc() else Color("#080808"), Color(Palette.accent(_hc()).r, Palette.accent(_hc()).g, Palette.accent(_hc()).b, 0.35), 11, 1, 12, 8)
	content.add_child(streak_panel)
	var sbox := VBoxContainer.new()
	sbox.add_theme_constant_override("separation", 2)
	streak_panel.add_child(sbox)
	sbox.add_child(_make_label("DAILY STREAK", 8.5, "semibold", _light_muted(), HORIZONTAL_ALIGNMENT_LEFT))
	sbox.add_child(_make_label("%d day(s) now  ·  best %d" % [state.daily_streak_current(), state.daily_streak_best()], 12.0, "bold", _light_text(), HORIZONTAL_ALIGNMENT_LEFT))
	sbox.add_child(_make_label("GRAND ALIGNMENTS", 8.5, "semibold", _light_muted(), HORIZONTAL_ALIGNMENT_LEFT))
	sbox.add_child(_make_label("%d weeks aligned  ·  %d seals" % [state.weekly_done.size(), state.weekly_seal_count()], 12.0, "bold", _light_text(), HORIZONTAL_ALIGNMENT_LEFT))

	var sum_panel := _make_panel(Color(0.03, 0.055, 0.095, 0.72) if not _hc() else Color("#080808"), Color(1, 1, 1, 0.14), 11, 1, 12, 9)
	content.add_child(sum_panel)
	var sum_text := _make_label(state.summary_text(), 10.0, "regular", _light_muted(), HORIZONTAL_ALIGNMENT_LEFT, true)
	sum_text.name = "SummaryText"
	sum_panel.add_child(sum_text)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", _gap(8))
	vb.add_child(bottom)
	_add_button(bottom, "COPY SUMMARY", "primary", "CopySummaryButton", Callable(self, "_copy_summary"))
	_add_button(bottom, "JOURNEY", "secondary", "LedgerJourneyButton", Callable(self, "_show_journey"))


func _copy_summary() -> void:
	var text: String = state.summary_text()
	DisplayServer.clipboard_set(text)
	_toast("Sky Ledger summary copied to clipboard.")
	_play("chime")


# ── Settings ───────────────────────────────────────────────────────────────

func _show_settings() -> void:
	_screen = "settings"
	_apply_backdrop(5)
	var vb := _make_screen_vbox(16, 10)
	vb.add_child(_make_title_bar("SETTINGS", Callable(self, "_show_title"), "SettingsBackButton"))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", _gap(8))
	scroll.add_child(content)

	content.add_child(_make_label("ACCESSIBILITY & SOUND", 9.0, "semibold", _light_muted(), HORIZONTAL_ALIGNMENT_LEFT))
	_add_button(content, "LARGER TEXT: %s" % ("ON" if state.larger_text else "OFF"), "secondary", "ToggleLargerText", Callable(self, "_toggle_larger_text"))
	_add_button(content, "HIGH CONTRAST: %s" % ("ON" if state.high_contrast else "OFF"), "secondary", "ToggleHighContrast", Callable(self, "_toggle_high_contrast"))
	_add_button(content, "REDUCE MOTION: %s" % ("ON" if state.reduce_motion else "OFF"), "secondary", "ToggleReduceMotion", Callable(self, "_toggle_reduce_motion"))
	_add_button(content, "SOUND: %s" % ("ON" if state.sound_on else "OFF"), "secondary", "ToggleSound", Callable(self, "_toggle_sound"))

	content.add_child(_make_label("REFERENCE", 9.0, "semibold", _light_muted(), HORIZONTAL_ALIGNMENT_LEFT))
	_add_button(content, "HOW TO PLAY", "secondary", "SettingsHowToButton", Callable(self, "_show_how_to").bind("settings"))

	content.add_child(_make_label("PROGRESS", 9.0, "semibold", _light_muted(), HORIZONTAL_ALIGNMENT_LEFT))
	var reset_text := "TAP AGAIN TO ERASE ALL PROGRESS" if _reset_all_armed else "RESET ALL PROGRESS"
	_add_button(content, reset_text, "danger", "ResetAllButton", Callable(self, "_on_reset_all_pressed"))
	if _reset_all_armed:
		content.add_child(_make_label("This will clear every dial, star, constellation, lens, streak and seal. Settings stay as they are.", 10.0, "regular", Color("#FFC2B3") if not _hc() else Color("#FF8A70"), HORIZONTAL_ALIGNMENT_CENTER, true))

	var foot := _make_label("The Turning Sky  ·  Version 1.0\nOffline. No accounts, no ads, no in-app purchases.", 9.5, "regular", _light_muted(), HORIZONTAL_ALIGNMENT_CENTER, true)
	vb.add_child(foot)


func _toggle_larger_text() -> void:
	state.set_larger_text(not state.larger_text)
	_play("page")
	_refresh_current_screen()


func _toggle_high_contrast() -> void:
	state.set_high_contrast(not state.high_contrast)
	_play("page")
	_refresh_current_screen()


func _toggle_reduce_motion() -> void:
	state.set_reduce_motion(not state.reduce_motion)
	_play("page")
	_refresh_current_screen()


func _toggle_sound() -> void:
	state.set_sound_on(not state.sound_on)
	if sfx != null:
		sfx.set_enabled(state.sound_on)
	if state.sound_on:
		_play("chime")
	_refresh_current_screen()


func _on_reset_all_pressed() -> void:
	if not _reset_all_armed:
		_reset_all_armed = true
		_play("page")
		_show_settings()
		return
	_reset_all_armed = false
	state.reset_all_progress()
	_play("page")
	_show_title()
	_toast("All progress erased. The observatory is quiet again.")


# ── How to Play ────────────────────────────────────────────────────────────

func _show_how_to(return_screen: String = "title") -> void:
	_screen = "howto"
	_howto_return = return_screen
	_apply_backdrop(0)
	var vb := _make_screen_vbox(16, 10)
	vb.add_child(_make_title_bar("HOW TO PLAY", Callable(self, "_return_from_howto"), "HowToBackButton"))
	var scroll := ScrollContainer.new()
	scroll.name = "HowToScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", _gap(7))
	scroll.add_child(content)

	var sections := [
		["THE DIAL", "Each brass ring carries one bright star marker. A fixed golden notch sits at the edge of every ring. A dial is solved when every star marker rests in its notch at the same time."],
		["TURNING A RING", "Tap a ring on the dial to select it, then press TURN LEFT (counterclockwise) or TURN RIGHT (clockwise). Each turn advances the selected ring by one stop."],
		["READING THE BRASS", "Some rings are linked. A small brass badge marked + means the linked ring turns the same way; − means it turns the opposite way. A ring marked ONE-WAY RATCHET only turns clockwise — TURN LEFT is disabled for that ring."],
		["KEEPING YOUR PLACE", "HINT works out a useful next turn from the current position and highlights that ring. UNDO steps back one move. RESET returns every ring to its opening position and must be pressed twice."],
		["STARS & MODES", "Every dial has a par. Finish within par + 2 moves for three stars, or par + 6 for two stars. The Journey has six chapters of six dials. Evening Ephemeris gives one fresh four-ring dial each local day. Grand Alignment offers a five-ring challenge and one of eight seals each week."],
		["YOUR LEDGER", "All progress is saved offline on this device. The Celestial Atlas collects a constellation from every third and sixth dial of each chapter, and a lens when a chapter is completed. No timer, no lives, no fail state."],
	]
	for sec in sections:
		var h := _make_label(str(sec[0]), 10.0, "semibold", _chapter_title_color(1), HORIZONTAL_ALIGNMENT_LEFT)
		content.add_child(h)
		var p := _make_label(str(sec[1]), 12.0, "regular", _light_text(), HORIZONTAL_ALIGNMENT_LEFT, true)
		p.add_theme_constant_override("line_spacing", 3)
		content.add_child(p)

	var legend := _make_panel(Color(0.03, 0.055, 0.095, 0.86) if not _hc() else Color("#080808"), Color(_chapter_title_color(1).r, _chapter_title_color(1).g, _chapter_title_color(1).b, 0.45), 11, 1, 12, 9)
	content.add_child(legend)
	var legend_lbl := _make_label("PLUS (+)  same direction   ·   MINUS (−)  opposite direction\nSTAR MARKER  rotates with its ring   ·   GOLD NOTCH  stays still\nRING NUMBERS  shown on the left edge of each band", 10.0, "semibold", _light_text(), HORIZONTAL_ALIGNMENT_CENTER, true)
	legend.add_child(legend_lbl)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", _gap(8))
	vb.add_child(bottom)
	_add_button(bottom, "BACK", "dark", "HowToBottomBackButton", Callable(self, "_return_from_howto"))
	_add_button(bottom, "BEGIN THE TURNING", "primary", "HowToStartButton", Callable(self, "_show_journey"))


func _return_from_howto() -> void:
	_play("page")
	if _howto_return == "settings":
		_show_settings()
	else:
		_show_title()
