extends SceneTree
# Deterministic screenshot driver for The Turning Sky.
# Run under xvfb-run; set TURNING_SKY_SHOT_DIR and window resolution per tier.

const Data = preload("res://scripts/data.gd")

var main: Control
var out_dir := ""
var shot_count := 0
var save_path := "/tmp/turning_sky_capture_save.json"
var date_str := "2026-12-22"


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _shot(filename: String, keep_toast: bool = false) -> void:
	if not keep_toast:
		main._toast_panel.visible = false
		main._toast_left = 0.0
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_texture().get_image()
	var path: String = out_dir.path_join(filename)
	var err: int = img.save_png(path)
	if err != OK:
		push_error("failed to save " + path)
	else:
		shot_count += 1
		print("shot ", filename, " ", img.get_width(), "x", img.get_height())


func _snap_board() -> void:
	if main._board != null:
		main._board.snap_visual()
	await _frames(2)


func _hint_turn() -> bool:
	if main.state.solved:
		return false
	main._on_hint_pressed()
	if int(main.state.hint_ring) < 0:
		return false
	main._turn_selected(int(main.state.hint_dir))
	return true


func _hint_steps(n: int) -> void:
	var done := 0
	var guard := 0
	while done < n and not main.state.solved and guard < 60:
		guard += 1
		if not _hint_turn():
			break
		done += 1
	if main._board != null:
		main._board.snap_visual()


func _solve_loop() -> void:
	var guard := 0
	while not main.state.solved and guard < 500:
		guard += 1
		if not _hint_turn():
			break
	await _frames(3)


func _set_fixture() -> void:
	var s = main.state
	s.larger_text = false
	s.high_contrast = false
	s.reduce_motion = false
	s.sound_on = true
	s.forced_date = date_str
	s.completed_dials = {}
	s.cards = {}
	s.lenses = {}
	s.daily_done = {}
	s.weekly_done = {}
	s.weekly_seals = {}
	s.ending_seen = false
	s.reset_board()
	s.puzzle = {}
	s.puzzle_id = ""
	s.mode = "campaign"
	var pattern := [3, 3, 2, 3, 2, 3]
	for i in range(26):
		var d: Dictionary = Data.DIALS[i]
		s.completed_dials[str(d["id"])] = pattern[int(d["slot"])]
		if i % 6 == 2 or i % 6 == 5:
			s.cards["c%d" % (s.cards.size() + 1)] = true
	for ch in range(4):
		s.lenses[str(ch)] = true
	s.daily_done["2026-12-19"] = 3
	s.daily_done["2026-12-20"] = 2
	s.daily_done["2026-12-21"] = 3
	var cur_w: int = int(s.weekly_index(date_str))
	var prior := []
	for k in range(8):
		if k != cur_w and prior.size() < 3:
			prior.append(k)
	var prior_dates := ["2026-12-01", "2026-12-08", "2026-12-15"]
	for j in range(3):
		s.weekly_done[s.week_key(prior_dates[j])] = {"pool": prior[j], "stars": 3 - j}
		s.weekly_seals[str(prior[j])] = true
	s.save_game()


func _set_full_fixture() -> void:
	_set_fixture()
	var s = main.state
	var pattern := [3, 3, 2, 3, 2, 3]
	for i in range(36):
		var d: Dictionary = Data.DIALS[i]
		s.completed_dials[str(d["id"])] = pattern[int(d["slot"])]
	for c in Data.CARDS:
		s.cards[str(c["id"])] = true
	for ch in range(6):
		s.lenses[str(ch)] = true
	s.ending_seen = true
	s.save_game()


func _run() -> void:
	out_dir = OS.get_environment("TURNING_SKY_SHOT_DIR")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)

	var scene: PackedScene = load("res://scenes/TurningSky.tscn")
	main = scene.instantiate()
	main.save_path_override = save_path
	root.add_child(main)
	await _frames(4)
	main.set_forced_date(date_str)
	main.state.forced_date = date_str

	# 01 — fresh title
	main._show_title()
	await _shot("01_title.png")

	# Fixture progress for the remaining shots
	_set_fixture()
	main._show_journey()
	await _frames(2)
	await _shot("02_journey.png")

	main._show_chapter(4)
	await _frames(2)
	await _shot("03_chapter.png")

	main._show_chapter_note(4, "d27")
	await _shot("04_chapter_note.png")
	main._close_modal()

	# 05 — mid-game hint on an ember chapter dial
	main._start_campaign_dial("d22")
	await _frames(2)
	_hint_steps(3)
	main._on_hint_pressed()
	await _snap_board()
	await _shot("05_game_hint.png")

	# 06 — one-way ratchet selected, turn left disabled
	main._start_campaign_dial("d28")
	await _frames(2)
	main._on_ring_tapped(1)
	await _snap_board()
	await _shot("06_game_ratchet.png")

	# 07 — dial aligned result modal (3 stars + new constellation unlock)
	main._start_campaign_dial("d27")
	await _frames(2)
	await _solve_loop()
	if main._board != null:
		main._board.snap_visual()
	await _shot("07_dial_aligned.png")

	# 08 — recovered constellation card
	main._close_modal()
	main._show_card_modal(Data.card_by_id("c9"), true)
	await _shot("08_card_recovered.png")
	main._close_modal()

	# 09 — Celestial Atlas
	main._show_atlas()
	await _frames(3)
	await _shot("09_atlas.png")

	# 10 — recovered lens detail
	main._on_lens_pressed(1)
	await _shot("10_lens_modal.png")
	main._close_modal()

	# 11 — Sky Ledger
	main._show_ledger()
	await _frames(3)
	await _shot("11_ledger.png")

	# 12 — How to Play
	main._show_how_to("title")
	await _frames(3)
	await _shot("12_howto.png")

	# 13 — Evening Ephemeris in progress
	main._start_daily_from_ui()
	await _frames(2)
	_hint_steps(3)
	main._on_hint_pressed()
	await _snap_board()
	await _shot("13_daily.png")

	# 14 — Daily result
	if main._board != null:
		main._board.snap_visual()
	await _solve_loop()
	await _shot("14_daily_result.png")
	main._close_modal()

	# 15 — Weekly Grand Alignment in progress
	main._start_weekly_from_ui()
	await _frames(2)
	_hint_steps(4)
	main._on_hint_pressed()
	await _snap_board()
	await _shot("15_weekly.png")

	# 16 — Weekly result with new seal
	if main._board != null:
		main._board.snap_visual()
	await _solve_loop()
	await _shot("16_weekly_result.png")
	main._close_modal()

	# 17 — ending modal
	_set_full_fixture()
	main._show_ending_modal()
	await _frames(3)
	await _shot("17_ending.png")
	main._close_modal()

	# 18 — Settings
	main._show_settings()
	await _frames(2)
	await _shot("18_settings.png")

	# 19 — High contrast board
	main.state.high_contrast = true
	main._start_campaign_dial("d33")
	await _frames(2)
	_hint_steps(2)
	main._on_hint_pressed()
	await _snap_board()
	await _shot("19_hc_board.png")

	# 20 — Larger text board
	main.state.high_contrast = false
	main.state.larger_text = true
	main._start_campaign_dial("d02")
	await _frames(2)
	main._on_hint_pressed()
	await _snap_board()
	await _shot("20_larger_text.png")

	main.state.larger_text = false
	main.state.save_game()
	print("CAPTURE DONE: %d shots in %s" % [shot_count, out_dir])
	quit(0)
