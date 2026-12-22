extends SceneTree
# Full UI playthrough for The Turning Sky.
# Drives real buttons through all 36 dials, cards/lenses, Daily, Weekly,
# Atlas, Sky Ledger, Settings, How To Play, ending and reset.

const Data = preload("res://scripts/data.gd")

var main: Control
var checks := 0
var failures := 0


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("FAIL: " + msg)


func _frames(n: int = 1) -> void:
	for i in range(n):
		await process_frame


func _find(node: Node, target: String) -> Node:
	if node == null:
		return null
	if node.name == target:
		return node
	for c in node.get_children():
		var f: Node = _find(c, target)
		if f != null:
			return f
	return null


func _button(target: String) -> Button:
	return _find(main, target) as Button


func _press(target: String) -> Button:
	var b: Button = _button(target)
	check(b != null, "button exists: " + target)
	if b != null:
		check(not b.disabled, "button enabled: " + target)
		b.pressed.emit()
	return b


func _label_contains(target: String, text: String) -> bool:
	var l := _find(main, target) as Label
	return l != null and l.text.contains(text)


func _solve_current_ui() -> void:
	var guard := 0
	while not main.state.solved and guard < 500:
		guard += 1
		_press("HintButton")
		await _frames(1)
		if main.state.solved:
			break
		if int(main.state.hint_ring) < 0:
			break
		if int(main.state.hint_dir) < 0:
			_press("TurnLeftButton")
		else:
			_press("TurnRightButton")
		await _frames(1)
	check(main.state.solved, "dial solved through UI buttons")
	check(_find(main, "ModalTitle") != null, "result modal appears after solve")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var save_path := "/tmp/turning_sky_playthrough_save.json"
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	var scene: PackedScene = load("res://scenes/TurningSky.tscn")
	main = scene.instantiate()
	main.save_path_override = save_path
	root.add_child(main)
	await _frames(3)
	main.set_forced_date("2026-12-22")

	# ── Title
	check(main._screen == "title", "boots to title")
	check(_find(main, "TitleArt") != null, "title art present")
	check(_button("StartButton").text.contains("BEGIN"), "fresh title starts journey")
	check(main._backdrop.chapter == 5, "title backdrop uses final chapter theme")

	# ── Journey / Chapter 1
	_press("StartButton")
	await _frames(2)
	check(main._screen == "journey", "start opens journey")
	check(not _button("ChapterCard0").disabled, "chapter 1 open")
	check(_button("ChapterCard1").disabled, "chapter 2 locked at start")
	_press("ChapterCard0")
	await _frames(2)
	check(main._screen == "chapter" and main._chapter_idx == 0, "chapter 1 opens")
	check(_button("DialCard_d01") != null and not _button("DialCard_d01").disabled, "dial 1 unlocked")
	check(_button("DialCard_d02") != null and _button("DialCard_d02").disabled, "dial 2 locked at start")

	# ── Dial 1: note modal, then play
	_press("DialCard_d01")
	await _frames(1)
	check(_label_contains("ModalTitle", "CHAPTER I"), "chapter note shown before first dial")
	check(_find(main, "BeginDialButton") != null, "begin dial button on note")
	_press("BeginDialButton")
	await _frames(2)
	check(main._screen == "game", "dial 1 starts")
	check(main._board != null, "orrery board created")
	check(_find(main, "HudTitle") != null, "HUD title present")
	check(_button("DialCard_d01") == null, "chapter screen cleared when game opens")
	check(_button("TurnLeftButton") != null and _button("TurnRightButton") != null, "turn controls exist")
	check(_button("UndoButton").disabled, "undo disabled at start")
	check(_button("ResetButton").disabled, "reset disabled at start")
	check(_label_contains("HintLabel", "Ring 1 is selected"), "first dial tutorial names the selected ring")
	# A manual turn, undo and two-step reset before solving
	_press("TurnRightButton")
	await _frames(1)
	check(main.state.moves == 1, "turn right increments moves")
	check(not _button("UndoButton").disabled, "undo enabled after move")
	check(not _button("ResetButton").disabled, "reset enabled after move")
	_press("UndoButton")
	await _frames(1)
	check(main.state.moves == 0, "undo restores move count")
	_press("TurnRightButton")
	await _frames(1)
	_press("ResetButton")
	await _frames(1)
	check(main.state.moves == 1, "first reset press only arms")
	check(_button("ResetButton").text.contains("AGAIN"), "reset button asks for confirmation")
	_press("ResetButton")
	await _frames(1)
	check(main.state.moves == 0, "second reset press restores opening")

	await _solve_current_ui()
	check(_label_contains("ModalTitle", "DIAL ALIGNED"), "dial 1 aligned modal")
	check(_find(main, "SolveStars") != null, "result modal has stars")
	check(_label_contains("ModalBody", "The first ring gives way"), "dial 1 story shown")
	check(_button("ContinueButton") != null, "continue button present")
	check(_button("NextDialButton") != null, "next dial shortcut offered")
	_press("NextDialButton")
	await _frames(2)
	check(main._screen == "game" and main.state.puzzle_id == "d02", "next dial shortcut opens dial 2")
	check(_label_contains("HintLabel", "linked"), "second dial teaches linked rings")
	_press("GameBackButton")
	await _frames(2)
	check(main._screen == "chapter" and main._chapter_idx == 0, "back from dial 2 returns to chapter")
	check(not _button("DialCard_d02").disabled, "dial 2 unlocked after dial 1")

	# ── Remaining 35 dials through real dial cards and chapter buttons
	for ch in range(6):
		if main._screen == "journey":
			_press("ChapterCard%d" % ch)
			await _frames(2)
		check(main._screen == "chapter" and main._chapter_idx == ch, "at chapter %d" % ch)
		if ch > 0:
			_press("ChapterNoteButton")
			await _frames(1)
			check(_label_contains("ModalTitle", "CHAPTER"), "chapter note opens ch %d" % ch)
			_press("NoteCloseButton")
			await _frames(1)
		for slot in range(6):
			var did := "d%02d" % (ch * 6 + slot + 1)
			if main.state.completed_dials.has(did):
				continue
			var dbtn := _button("DialCard_%s" % did)
			check(dbtn != null and not dbtn.disabled, "dial card available " + did)
			_press("DialCard_%s" % did)
			await _frames(1)
			if _find(main, "BeginDialButton") != null:
				_press("BeginDialButton")
				await _frames(2)
			check(main._screen == "game", "game opens " + did)
			if did == "d04":
				check(_label_contains("HintLabel", "one-way ratchet"), "ratchet dial introduces the pawl")
				# One-way ratchet ring is index 1
				main._on_ring_tapped(1)
				await _frames(1)
				check(main.state.selected == 1, "tapping ring selects it")
				check(_button("TurnLeftButton").disabled, "ratchet disables turn left")
				check(_label_contains("CouplingLabel", "ne-way ratchet"), "ratchet coupling explained")
				var moves0: int = main.state.moves
				main._turn_selected(-1)
				check(main.state.moves == moves0, "ratchet rejects counterclockwise")
				main._on_ring_tapped(0)
				await _frames(1)
				check(not _button("TurnLeftButton").disabled, "free ring allows turn left")
			await _solve_current_ui()
			if did == "d03":
				check(_label_contains("ModalBody", "New constellation recovered: The Key"), "first card reward noted")
				check(_find(main, "SolveAtlasButton") != null, "atlas shortcut offered")
				_press("SolveAtlasButton")
				await _frames(2)
				check(main._screen == "atlas", "atlas opens from solve modal")
				check(_button("Card_c1") != null, "card c1 visible in atlas")
				_press("Card_c1")
				await _frames(1)
				check(_label_contains("ModalTitle", "The Key"), "card detail opens")
				check(_find(main, "CardArt") != null, "constellation art present")
				_press("CloseCardButton")
				await _frames(1)
				check(main._screen == "atlas", "close card returns to atlas")
				_press("AtlasJourneyButton")
				await _frames(2)
				check(main._screen == "journey", "atlas journey button works")
				_press("ChapterCard0")
				await _frames(2)
				check(main._screen == "chapter" and main._chapter_idx == 0, "re-enter chapter 1 after atlas")
			elif did == "d06":
				check(_label_contains("ModalBody", "New lens recovered"), "first lens reward noted")
				_press("ContinueButton")
				await _frames(2)
			elif did == "d18":
				check(_label_contains("ModalBody", "New lens recovered"), "chapter 3 lens reward noted")
				_press("ContinueButton")
				await _frames(2)
			elif did == "d36":
				check(_label_contains("ModalBody", "New constellation recovered: The Home Star"), "final card reward noted")
				check(_button("ContinueButton").text.contains("SEE THE DAWN"), "ending button label")
				_press("ContinueButton")
				await _frames(2)
				check(_label_contains("ModalTitle", "THE SKY TURNS"), "ending modal appears")
				check(_find(main, "EndingConstellation") != null, "ending constellation art present")
				check(_label_contains("ModalBody", "Master Quill"), "ending story present")
				_press("EndingButton")
				await _frames(3)
				check(main._screen == "title", "ending returns to title")
			else:
				_press("ContinueButton")
				await _frames(2)
				check(main._screen == "chapter" and main._chapter_idx == ch, "continue returns to chapter after " + did)
		if ch < 5:
			check(main._screen == "chapter", "chapter screen before next chapter")
			_press("NextChapterButton")
			await _frames(2)
			check(main._screen == "chapter" and main._chapter_idx == ch + 1, "next chapter opens %d" % (ch + 1))

	check(main.state.campaign_completed_count() == 36, "all 36 dials completed through UI")
	check(main.state.cards.size() == 12, "all 12 constellations collected")
	check(main.state.lenses.size() == 6, "all 6 lenses collected")
	check(main.state.ending_seen, "ending seen flag set")
	check(main.state.current_rank() == "Keeper of the Turning Sky", "max rank reached")
	check(_button("StartButton").text.contains("CONTINUE"), "title now continues")

	# ── Celestial Atlas full state
	_press("AtlasButton")
	await _frames(2)
	check(main._screen == "atlas", "atlas opens from title")
	for i in range(12):
		var cid := "c%d" % (i + 1)
		var cb := _button("Card_%s" % cid)
		check(cb != null and cb.text.contains("Recovered"), "card recovered " + cid)
	for li in range(6):
		var lb := _button("Lens_%d" % li)
		check(lb != null and lb.text.contains("Recovered"), "lens recovered %d" % li)
	_press("Card_c11")
	await _frames(1)
	check(_label_contains("ModalTitle", "The Turning Sky"), "turning sky card details")
	_press("CloseCardButton")
	await _frames(1)
	_press("Lens_5")
	await _frames(1)
	check(_label_contains("ModalTitle", "Turning Sky Lens"), "lens details")
	_press("CloseLensButton")
	await _frames(1)
	_press("AtlasTitleButton")
	await _frames(2)
	check(main._screen == "title", "atlas returns to title")

	# ── Sky Ledger + copy summary
	_press("StartButton")
	await _frames(2)
	check(main._screen == "journey", "continue opens journey")
	_press("LedgerButton")
	await _frames(2)
	check(main._screen == "ledger", "ledger opens")
	check(_label_contains("SummaryText", "Campaign: 36/36"), "summary shows full campaign")
	check(_label_contains("SummaryText", "Atlas: 12/12"), "summary shows full atlas")
	check(_find(main, "LedgerStars") != null, "ledger rank stars present")
	_press("CopySummaryButton")
	await _frames(1)
	check(main._toast_panel.visible, "copy summary shows toast")
	_press("LedgerJourneyButton")
	await _frames(2)
	check(main._screen == "journey", "ledger returns to journey")
	_press("JourneyTitleButton")
	await _frames(2)
	check(main._screen == "title", "journey returns to title")

	# ── Daily (first play + replay same day)
	_press("DailyButton")
	await _frames(2)
	check(main._screen == "game" and main.state.mode == "daily", "daily opens")
	check(_label_contains("SelectedLabel", "RING 1 OF 4"), "daily has 4 rings")
	await _solve_current_ui()
	check(_label_contains("ModalTitle", "EVENING EPHEMERIS"), "daily result modal")
	check(_label_contains("ModalBody", "Today is marked"), "daily first play marked")
	_press("ContinueButton")
	await _frames(2)
	check(main._screen == "title", "daily returns to title")
	check(main.state.daily_done.size() == 1, "daily stored once")
	_press("DailyButton")
	await _frames(2)
	check(main._screen == "game", "daily replay opens")
	await _solve_current_ui()
	check(_label_contains("ModalBody", "Replay recorded"), "daily replay noted")
	_press("ContinueButton")
	await _frames(2)
	check(main.state.daily_done.size() == 1, "daily replay does not duplicate")

	# ── Weekly
	_press("WeeklyButton")
	await _frames(2)
	check(main._screen == "game" and main.state.mode == "weekly", "weekly opens")
	check(_label_contains("SelectedLabel", "RING 1 OF 5"), "weekly has 5 rings")
	await _solve_current_ui()
	check(_label_contains("ModalTitle", "GRAND ALIGNMENT"), "weekly result modal")
	check(_label_contains("ModalBody", "Seal earned"), "weekly seal earned")
	_press("ContinueButton")
	await _frames(2)
	check(main._screen == "title", "weekly returns to title")
	check(main.state.weekly_done.size() == 1, "weekly stored once")
	check(main.state.weekly_seal_count() == 1, "one weekly seal")

	# ── Settings toggles
	_press("SettingsButton")
	await _frames(2)
	check(main._screen == "settings", "settings opens")
	_press("ToggleLargerText")
	await _frames(2)
	check(main.state.larger_text and main._screen == "settings", "larger text toggles on")
	_press("ToggleLargerText")
	await _frames(2)
	check(not main.state.larger_text, "larger text toggles off")
	_press("ToggleHighContrast")
	await _frames(2)
	check(main.state.high_contrast and main._backdrop.hc, "high contrast toggles on")
	_press("ToggleHighContrast")
	await _frames(2)
	check(not main.state.high_contrast and not main._backdrop.hc, "high contrast toggles off")
	_press("ToggleReduceMotion")
	await _frames(2)
	check(main.state.reduce_motion, "reduce motion toggles on")
	_press("ToggleReduceMotion")
	await _frames(2)
	check(not main.state.reduce_motion, "reduce motion toggles off")
	_press("ToggleSound")
	await _frames(2)
	check(not main.state.sound_on and not main.sfx.enabled, "sound toggles off")
	_press("ToggleSound")
	await _frames(2)
	check(main.state.sound_on and main.sfx.enabled, "sound toggles on")
	_press("SettingsHowToButton")
	await _frames(2)
	check(main._screen == "howto", "settings opens how to play")
	_press("HowToBottomBackButton")
	await _frames(2)
	check(main._screen == "settings", "how to play returns to settings")
	_press("SettingsBackButton")
	await _frames(2)
	check(main._screen == "title", "settings returns to title")

	# ── How to Play from title
	_press("HowToPlayButton")
	await _frames(2)
	check(main._screen == "howto", "how to play opens from title")
	check(_find(main, "HowToScroll") != null, "how to play scroll present")
	_press("HowToStartButton")
	await _frames(2)
	check(main._screen == "journey", "how to play start opens journey")
	_press("JourneyTitleButton")
	await _frames(2)
	check(main._screen == "title", "back to title")

	# ── Reset all progress (two-step)
	_press("SettingsButton")
	await _frames(2)
	check(_button("ResetAllButton").text == "RESET ALL PROGRESS", "reset label initial")
	_press("ResetAllButton")
	await _frames(2)
	check(main._reset_all_armed, "reset arms on first press")
	check(main.state.campaign_completed_count() == 36, "first reset press keeps progress")
	check(_button("ResetAllButton").text.contains("TAP AGAIN"), "reset asks for confirmation")
	_press("ResetAllButton")
	await _frames(3)
	check(main._screen == "title", "reset returns to title")
	check(main.state.campaign_completed_count() == 0, "reset clears campaign")
	check(main.state.cards.is_empty() and main.state.lenses.is_empty(), "reset clears atlas")
	check(main.state.daily_done.is_empty() and main.state.weekly_done.is_empty() and main.state.weekly_seals.is_empty(), "reset clears daily/weekly")
	check(not main.state.ending_seen, "reset clears ending")
	check(main.state.sound_on and not main.state.larger_text and not main.state.high_contrast, "reset preserves settings")
	check(_button("StartButton").text.contains("BEGIN"), "title fresh after reset")

	print("PLAYTHROUGH PASS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
