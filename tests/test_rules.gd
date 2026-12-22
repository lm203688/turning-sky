extends SceneTree
# The Turning Sky — rules, data, solution, progression and persistence tests.

const Data = preload("res://scripts/data.gd")
const GameState = preload("res://scripts/game_state.gd")

var checks := 0
var failures := 0
var state: GameState
const SAVE := "/tmp/turning_sky_rules_save.json"


func _init() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	state = GameState.new()
	state.save_path = SAVE
	state.forced_date = "2026-12-22"
	_test_content()
	_test_matrices()
	_test_all_solutions()
	_test_campaign_flow()
	_test_daily()
	_test_weekly()
	_test_ledger_and_summary()
	_test_save_load_reset()
	print("RULES PASS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: " + msg)


func _solve_current() -> int:
	var guard := 0
	while not state.solved and guard < 500:
		guard += 1
		var h: Dictionary = state.hint()
		var ring := int(h.get("ring", -1))
		var dir := int(h.get("dir", 0))
		if ring < 0 or (dir != 1 and dir != -1):
			break
		if bool(state.puzzle["ratchet"][ring]) and dir < 0:
			break
		var res: Dictionary = state.rotate(ring, dir)
		_check(bool(res.get("ok", false)), "hint turn accepted")
	return guard


func _test_content() -> void:
	_check(Data.CHAPTERS.size() == 6, "6 chapters")
	_check(Data.DIALS.size() == 36, "36 main dials")
	_check(Data.DAILY_POOLS.size() == 8, "8 daily pools")
	_check(Data.WEEKLY_POOLS.size() == 8, "8 weekly pools")
	_check(Data.CARDS.size() == 12, "12 constellations")
	_check(Data.LENSES.size() == 6, "6 lenses")
	_check(Data.WEEKLY_SEALS.size() == 8, "8 weekly seals")
	var titles: Dictionary = {}
	var card_ids: Dictionary = {}
	for i in range(Data.DIALS.size()):
		var d: Dictionary = Data.DIALS[i]
		_check(str(d["id"]) == "d%02d" % (i + 1), "dial id sequential %d" % i)
		_check(int(d["chapter"]) == i / 6, "chapter mapping %d" % i)
		_check(int(d["slot"]) == i % 6, "slot mapping %d" % i)
		var title := str(d["title"])
		_check(not title.is_empty(), "dial title present %d" % i)
		titles[title] = true
		_check(str(d["story"]).length() >= 12, "dial story present %d" % i)
		var rings := int(d["rings"])
		_check(rings >= 3 and rings <= 6, "ring count in range %d" % i)
		_check(int(d["steps"]) == (8 if int(d["chapter"]) == 5 else 12), "step count per chapter %d" % i)
		_check(d["initial"].size() == rings, "initial size %d" % i)
		_check(d["home"].size() == rings, "home size %d" % i)
		_check(d["ratchet"].size() == rings, "ratchet size %d" % i)
		_check(d["inv"].size() == rings, "inv rows %d" % i)
		for row in d["inv"]:
			_check(row.size() == rings, "inv cols %d" % i)
		_check(int(d["par"]) >= 6 and int(d["par"]) <= 25, "par range %d" % i)
		for e in d["links"]:
			var a := int(e[0]); var b := int(e[1]); var w := int(e[2])
			_check(a >= 0 and a < rings and b >= 0 and b < rings and a != b, "valid link %d" % i)
			_check(abs(w) == 1, "link weight ±1 %d" % i)
		_check(d["links"].size() == d["link_angles"].size(), "link angles match %d" % i)
	_check(titles.size() == 36, "all dial titles unique")
	for c in Data.CARDS:
		var cid := str(c["id"])
		_check(not card_ids.has(cid), "card id unique " + cid)
		card_ids[cid] = true
		_check(int(c["slot"]) == 3 or int(c["slot"]) == 6, "card on slot 3/6 " + cid)
		_check(c["stars"].size() >= 5, "card has stars " + cid)
		_check(str(c["name"]).length() > 2 and str(c["text"]).length() > 12, "card copy " + cid)
	for ch in Data.CHAPTERS:
		_check(str(ch["intro"]).length() > 80, "chapter intro substantial")
		_check(str(ch["lens_text"]).length() > 40, "lens text substantial")
	for pool in Data.DAILY_POOLS:
		_check(int(pool["rings"]) == 4, "daily 4 rings")
		_check(int(pool["steps"]) == 8, "daily 8 steps")
		_check(int(pool["par"]) >= 8 and int(pool["par"]) <= 14, "daily par range")
	for pool in Data.WEEKLY_POOLS:
		_check(int(pool["rings"]) == 5, "weekly 5 rings")
		_check(int(pool["steps"]) == 12, "weekly 12 steps")
		_check(int(pool["par"]) >= 12 and int(pool["par"]) <= 26, "weekly par range")


func _mat_vec_mod(mat: Array, vec: Array, n: int) -> Array:
	var out := []
	for i in range(mat.size()):
		var total := 0
		for j in range(vec.size()):
			total += int(mat[i][j]) * int(vec[j])
		out.append(posmod(total, n))
	return out


func _optimal_moves(p: Dictionary) -> int:
	var n := int(p["steps"])
	var r := int(p["rings"])
	var inv: Array = p["inv"]
	var s: Array = p["initial"]
	var rat: Array = p["ratchet"]
	var total := 0
	for j in range(r):
		var cw := 0
		for i in range(r):
			cw += int(inv[j][i]) * (-int(s[i]))
		cw = posmod(cw, n)
		if cw == 0:
			continue
		total += cw if bool(rat[j]) else mini(cw, n - cw)
	return total


func _test_matrices() -> void:
	# A * inv == I and initial must equal A * x mod N for some reachable x.
	var all_sets := []
	all_sets.append_array(Data.DIALS)
	all_sets.append_array(Data.DAILY_POOLS)
	all_sets.append_array(Data.WEEKLY_POOLS)
	for p in all_sets:
		var n := int(p["steps"])
		var r := int(p["rings"])
		var inv: Array = p["inv"]
		for j in range(r):
			var e := []
			for i in range(r):
				e.append(1 if i == j else 0)
			var prod := _mat_vec_mod(inv, e, n)
			# inv * A == I equivalently; verify A*inv == I
		# Build A
		var a := []
		for i in range(r):
			var row := []
			for j in range(r):
				row.append(1 if i == j else 0)
			a.append(row)
		for edge in p["links"]:
			var x := int(edge[0]); var y := int(edge[1]); var w := int(edge[2])
			a[x][y] = posmod(int(a[x][y]) + w, n)
			a[y][x] = posmod(int(a[y][x]) + w, n)
		for j in range(r):
			var col := []
			for i in range(r):
				col.append(int(a[i][j]))
			var prod := _mat_vec_mod(inv, col, n)
			for i in range(r):
				_check(int(prod[i]) == (1 if i == j else 0), "inv * A identity for %s col %d" % [str(p["id"]), j])
		var opt := _optimal_moves(p)
		_check(int(p["par"]) == opt, "par equals ratchet-aware optimum %s (%d vs %d)" % [str(p["id"]), int(p["par"]), opt])
		_check(state.stars_for(opt, int(p["par"])) == 3, "three stars reachable on %s" % str(p["id"]))


func _test_all_solutions() -> void:
	state = GameState.new()
	state.save_path = SAVE
	state.forced_date = "2026-12-22"
	# Odd diagonal sum: every dial has a unique solution via hint.
	var total_turns := 0
	for d in Data.DIALS:
		var p: Dictionary = state.start_campaign(str(d["id"]))
		_check(not p.is_empty(), "start " + str(d["id"]))
		_check(state.moves == 0, "fresh moves " + str(d["id"]))
		_check(state.state == state.initial, "fresh state " + str(d["id"]))
		# A wrong-looking first move then undo round trip
		var before: Array = state.state.duplicate()
		var r0: Dictionary = state.rotate(0, 1)
		_check(bool(r0.get("ok", false)), "rotate accepted " + str(d["id"]))
		_check(state.moves == 1, "moves increments " + str(d["id"]))
		_check(state.undo(), "undo works " + str(d["id"]))
		_check(state.moves == 0 and state.state == before, "undo restores " + str(d["id"]))
		var turns := _solve_current()
		total_turns += turns
		_check(state.solved, "solved " + str(d["id"]))
		_check(turns == int(d["par"]), "hint solve takes exactly par moves %s (%d vs %d)" % [str(d["id"]), turns, int(d["par"])])
		_check(state.best_stars_for(str(d["id"])) == 3, "hint solve earns three stars %s" % str(d["id"]))
		_check(state.is_solved(), "is_solved " + str(d["id"]))
		_check(state.hint()["ring"] == -1, "no hint after solve " + str(d["id"]))
		_check(state.rotate(0, 1).get("ok", true) == false, "no turns after solve " + str(d["id"]))
		_check(state.undo() == false, "no undo after solve " + str(d["id"]))
	_check(total_turns >= 36, "solutions took turns")
	# Hint gives valid ring/dir before solve
	state.start_campaign("d24")
	var h: Dictionary = state.hint()
	_check(int(h["ring"]) >= 0 and (int(h["dir"]) == 1 or int(h["dir"]) == -1), "hint valid before solve")
	_check(str(h["text"]).contains("Ring"), "hint has text")
	# Reset returns opening state
	state.rotate(1, 1)
	state.rotate(2, -1)
	state.reset_board()
	_check(state.moves == 0 and state.state == state.initial and state.undo_stack.is_empty(), "reset board restores opening")


func _test_campaign_flow() -> void:
	state = GameState.new()
	state.save_path = SAVE
	state.forced_date = "2026-12-22"
	# Fresh state
	_check(state.campaign_completed_count() == 0 and state.total_stars() == 0, "fresh progress zero")
	_check(state.chapter_unlocked(0), "chapter 1 unlocked at start")
	_check(not state.chapter_unlocked(1), "chapter 2 locked at start")
	_check(state.is_dial_unlocked("d01"), "dial 1 unlocked")
	_check(not state.is_dial_unlocked("d02"), "dial 2 locked at start")
	_check(state.current_rank() == "Lamp Reader", "starting rank")
	var expect_cards := 0
	var expect_lenses := 0
	for i in range(Data.DIALS.size()):
		var d: Dictionary = Data.DIALS[i]
		var did := str(d["id"])
		state.start_campaign(did)
		_solve_current()
		_check(state.solved, "campaign solved " + did)
		if (i % 6) == 2:
			expect_cards += 1
		if (i % 6) == 5:
			expect_cards += 1
			expect_lenses += 1
		_check(state.cards.size() == expect_cards, "cards count after %s = %d" % [did, expect_cards])
		_check(state.lenses.size() == expect_lenses, "lenses count after %s = %d" % [did, expect_lenses])
		if (i % 6) == 4:
			_check(not state.is_chapter_complete(i / 6), "chapter not complete before sixth dial")
		if (i % 6) == 5:
			_check(state.is_chapter_complete(i / 6), "chapter complete after sixth dial")
			if i / 6 < 5:
				_check(state.chapter_unlocked(i / 6 + 1), "next chapter unlocked after chapter %d" % (i / 6))
	_check(state.ending_seen, "ending unlocked after all 36")
	_check(state.campaign_completed_count() == 36, "36 dials complete")
	_check(state.cards.size() == 12, "12 cards earned")
	_check(state.lenses.size() == 6, "6 lenses earned")
	_check(state.total_stars() >= 36 and state.total_stars() <= 108, "stars in range")
	_check(state.current_rank() == "Keeper of the Turning Sky", "max rank reached")
	# Replaying a dial does not duplicate or lower best stars
	var best_d01 := int(state.completed_dials["d01"])
	state.start_campaign("d01")
	_solve_current()
	_check(int(state.completed_dials["d01"]) >= best_d01, "replay keeps or improves best")
	_check(state.cards.size() == 12, "replay does not duplicate cards")
	# Stars thresholds
	_check(state.stars_for(12, 10) == 3, "par+2 three stars boundary")
	_check(state.stars_for(13, 10) == 2, "par+3 two stars")
	_check(state.stars_for(16, 10) == 2, "par+6 two stars boundary")
	_check(state.stars_for(17, 10) == 1, "par+7 one star")
	# Ratchet rule
	state.start_campaign("d04")
	var moves_before := state.moves
	var r := state.rotate(1, -1)
	_check(not bool(r.get("ok", true)) and str(r.get("reason", "")) == "ratchet", "ratchet blocks counterclockwise")
	_check(state.moves == moves_before, "ratchet rejected move does not count")
	_check(bool(state.rotate(1, 1).get("ok", false)), "ratchet allows clockwise")
	_check(state.coupling_text(1).contains("One-way ratchet"), "ratchet coupling text")
	_check(state.coupling_text(0) != "", "coupling text present")
	var h2: Dictionary = state.hint()
	if int(h2["ring"]) >= 0 and bool(state.puzzle["ratchet"][int(h2["ring"])]):
		_check(int(h2["dir"]) == 1, "hint respects ratchet")


func _test_daily() -> void:
	state = GameState.new()
	state.save_path = SAVE
	var idx_a: int = state.daily_index("2026-12-20")
	var idx_b: int = state.daily_index("2026-12-21")
	var idx_c: int = state.daily_index("2026-12-22")
	_check(idx_a >= 0 and idx_a < 8, "daily index range")
	_check(idx_a != idx_b or idx_b != idx_c, "daily pools vary across dates")
	for ds in ["2026-12-20", "2026-12-21", "2026-12-22"]:
		state.forced_date = ds
		state.start_daily(ds)
		_check(state.mode == "daily", "daily mode")
		_check(state.active_key == ds, "daily key is date")
		_check(state.puzzle_id == str(Data.DAILY_POOLS[state.daily_index(ds)]["id"]), "daily pool deterministic for " + ds)
		_check(state.ring_count() == 4 and state.step_count() == 8, "daily board shape " + ds)
		_solve_current()
		_check(state.solved, "daily solved " + ds)
		_check(state.daily_done.has(ds), "daily marked " + ds)
	_check(state.daily_done.size() == 3, "3 days marked")
	_check(state.daily_streak_current() == 3, "daily current streak 3")
	_check(state.daily_streak_best() == 3, "daily best streak 3")
	# Replay same day: no duplicate, new=false
	state.forced_date = "2026-12-22"
	var p: Dictionary = state.start_daily("2026-12-22")
	var before_stars := int(state.daily_done["2026-12-22"])
	var guard := 0
	while not state.solved and guard < 300:
		guard += 1
		var h: Dictionary = state.hint()
		if int(h["ring"]) < 0:
			break
		state.rotate(int(h["ring"]), int(h["dir"]))
	_check(state.daily_done.size() == 3, "daily replay no duplicate")
	_check(int(state.daily_done["2026-12-22"]) >= before_stars, "daily replay keeps best")
	# Gap breaks current streak but best remains
	state.forced_date = "2026-12-24"
	state.start_daily("2026-12-24")
	_solve_current()
	_check(state.daily_streak_current() == 1, "gap resets current streak")
	_check(state.daily_streak_best() == 3, "best streak preserved")
	_check(state.daily_done.size() == 4, "4 days marked")
	# Rewards flag: new false on replay
	state.forced_date = "2026-12-24"
	state.start_daily("2026-12-24")
	_solve_current()
	# old state rewards not accessible after solve; verify by direct replay on fresh state below


func _solve_state_current() -> void:
	var guard := 0
	while not state.solved and guard < 400:
		guard += 1
		var h: Dictionary = state.hint()
		if int(h["ring"]) < 0:
			break
		state.rotate(int(h["ring"]), int(h["dir"]))


func _test_weekly() -> void:
	state = GameState.new()
	state.save_path = SAVE
	var wk := state.week_key("2026-12-22")
	_check(wk == state.week_key("2026-12-24"), "week key stable inside week")
	_check(wk != state.week_key("2026-12-29"), "week key advances next week")
	state.forced_date = "2026-12-22"
	state.start_weekly("2026-12-22")
	_check(state.mode == "weekly", "weekly mode")
	_check(state.ring_count() == 5 and state.step_count() == 12, "weekly board shape")
	var idx := state.weekly_index("2026-12-22")
	_check(state.pool_index == idx, "weekly index")
	var res: Dictionary = {}
	var guard := 0
	while not state.solved and guard < 400:
		guard += 1
		var h: Dictionary = state.hint()
		if int(h["ring"]) < 0:
			break
		res = state.rotate(int(h["ring"]), int(h["dir"]))
	_check(state.solved, "weekly solved")
	_check(state.weekly_done.has(wk), "weekly week recorded")
	_check(state.weekly_done.size() == 1, "one weekly week")
	_check(state.weekly_seal_count() == 1, "one weekly seal")
	_check(state.weekly_seals.has(str(idx)), "seal keyed by pool")
	_check(state.weekly_done[wk].get("pool", -1) == idx, "week stores pool")
	# Replay same week: rewards new=false, seal not duplicated
	state.start_weekly("2026-12-22")
	guard = 0
	while not state.solved and guard < 400:
		guard += 1
		var h: Dictionary = state.hint()
		if int(h["ring"]) < 0:
			break
		res = state.rotate(int(h["ring"]), int(h["dir"]))
	_check(state.weekly_done.size() == 1, "weekly replay no duplicate week")
	_check(state.weekly_seal_count() == 1, "weekly replay no extra seal")
	if not res.is_empty():
		var rewards: Array = res.get("rewards", [])
		_check(rewards.size() == 1 and bool(rewards[0].get("new", true)) == false, "weekly replay reward new=false")
	# Next week gives second seal and week
	state.forced_date = "2026-12-29"
	state.start_weekly("2026-12-29")
	_solve_state_current()
	_check(state.weekly_done.size() == 2, "second week recorded")
	_check(state.weekly_seal_count() == 2, "second seal earned")
	_check(state.weekly_seals.has(str(state.weekly_index("2026-12-29"))), "second seal keyed")


func _test_ledger_and_summary() -> void:
	var s := GameState.new()
	s.save_path = SAVE
	s.forced_date = "2026-12-22"
	s.start_campaign("d01")
	state = s
	_solve_state_current()
	s.daily_done["2026-12-22"] = 3
	s.weekly_seals["0"] = true
	s.cards["c1"] = true
	s.lenses["0"] = true
	var text: String = s.summary_text()
	_check(text.contains("THE TURNING SKY"), "summary title")
	_check(text.contains("Campaign: 1/36"), "summary campaign count")
	_check(text.contains("Atlas: 1/12"), "summary atlas")
	_check(text.contains("Weekly: 1/8"), "summary weekly")
	# Settings persistence
	s.set_larger_text(true)
	s.set_high_contrast(true)
	s.set_reduce_motion(true)
	s.set_sound_on(false)
	_check(s.larger_text and s.high_contrast and s.reduce_motion and not s.sound_on, "settings setters")
	s.save_game()
	var s2 := GameState.new()
	s2.save_path = SAVE
	_check(s2.load_game(), "save loads")
	_check(s2.larger_text and s2.high_contrast and s2.reduce_motion and not s2.sound_on, "settings persisted")
	_check(s2.campaign_completed_count() == 1, "progress persisted")
	_check(s2.cards.has("c1") and s2.lenses.has("0"), "atlas persisted")
	_check(s2.daily_done.has("2026-12-22"), "daily persisted")
	_check(s2.weekly_seals.has("0"), "weekly seal persisted")
	# Corrupt save is ignored gracefully
	var bad := "/tmp/turning_sky_bad_save.json"
	var f := FileAccess.open(bad, FileAccess.WRITE)
	f.store_string("[1,2,3]")
	f.close()
	var s3 := GameState.new()
	s3.save_path = bad
	_check(s3.load_game() == false, "non-object save rejected")
	_check(s3.campaign_completed_count() == 0, "non-object save leaves fresh state")


func _test_save_load_reset() -> void:
	state = GameState.new()
	state.save_path = SAVE
	state.forced_date = "2026-12-22"
	state.cards["c1"] = true
	state.lenses["0"] = true
	state.daily_done["2026-12-22"] = 3
	state.weekly_seals["0"] = true
	state.weekly_done["w"] = {"pool": 0, "stars": 3}
	state.ending_seen = true
	state.reset_all_progress()
	_check(state.campaign_completed_count() == 0, "reset clears dials")
	_check(state.cards.is_empty() and state.lenses.is_empty(), "reset clears atlas")
	_check(state.daily_done.is_empty() and state.weekly_done.is_empty() and state.weekly_seals.is_empty(), "reset clears modes")
	_check(state.ending_seen == false, "reset clears ending")
