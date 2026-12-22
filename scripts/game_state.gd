extends RefCounted
# The Turning Sky — rules, progression, daily/weekly pools, settings and save.

const Data = preload("res://scripts/data.gd")

var save_path := "user://turning_sky_save.json"
var forced_date := ""

var mode := "campaign"
var puzzle: Dictionary = {}
var puzzle_id := ""
var active_key := ""
var pool_index := -1

var initial: Array = []
var state: Array = []
var moves := 0
var undo_stack: Array = []
var selected := 0
var solved := false
var hint_ring := -1
var hint_dir := 0

var completed_dials: Dictionary = {}
var cards: Dictionary = {}
var lenses: Dictionary = {}
var daily_done: Dictionary = {}
var weekly_done: Dictionary = {}
var weekly_seals: Dictionary = {}
var ending_seen := false

var larger_text := false
var high_contrast := false
var reduce_motion := false
var sound_on := true


func _init() -> void:
	pass


# ── Dates & pools ──────────────────────────────────────────────────────────

func today_string() -> String:
	if not forced_date.is_empty():
		return forced_date
	return Time.get_date_string_from_system()


static func days_from_date(date_s: String) -> int:
	var parts := date_s.split("-")
	if parts.size() != 3:
		return 0
	var d := {"year": int(parts[0]), "month": int(parts[1]), "day": int(parts[2]), "hour": 0, "minute": 0, "second": 0}
	return int(floor(Time.get_unix_time_from_datetime_dict(d) / 86400.0))


func daily_index(date_s: String = "") -> int:
	var ds := date_s if not date_s.is_empty() else today_string()
	var days := days_from_date(ds)
	var n := Data.DAILY_POOLS.size()
	return posmod(days * 7 + 3, n)


func week_key(date_s: String = "") -> String:
	var ds := date_s if not date_s.is_empty() else today_string()
	var days := days_from_date(ds)
	return str(int(floor((days + 3) / 7.0)))


func weekly_index(date_s: String = "") -> int:
	var ds := date_s if not date_s.is_empty() else today_string()
	var days := days_from_date(ds)
	var n := Data.WEEKLY_POOLS.size()
	return posmod(int(floor((days + 3) / 7.0)) * 5 + 1, n)


# ── Starting puzzles ───────────────────────────────────────────────────────

func start_campaign(id: String) -> Dictionary:
	var p := Data.dial_by_id(id)
	if p.is_empty():
		return {}
	return _start_puzzle(p, id, "campaign", "", -1)


func start_daily(date_s: String = "") -> Dictionary:
	var ds := date_s if not date_s.is_empty() else today_string()
	var idx := daily_index(ds)
	var p: Dictionary = Data.DAILY_POOLS[idx]
	return _start_puzzle(p, str(p["id"]), "daily", ds, idx)


func start_weekly(date_s: String = "") -> Dictionary:
	var ds := date_s if not date_s.is_empty() else today_string()
	var idx := weekly_index(ds)
	var p: Dictionary = Data.WEEKLY_POOLS[idx]
	return _start_puzzle(p, str(p["id"]), "weekly", week_key(ds), idx)


func _start_puzzle(p: Dictionary, id: String, mode_name: String, key: String, pool: int) -> Dictionary:
	puzzle = p
	puzzle_id = id
	mode = mode_name
	active_key = key
	pool_index = pool
	initial = []
	for v in p["initial"]:
		initial.append(int(v))
	state = initial.duplicate()
	moves = 0
	undo_stack.clear()
	selected = 0
	solved = false
	hint_ring = -1
	hint_dir = 0
	return p


func puzzle_mode_title() -> String:
	if puzzle.is_empty():
		return ""
	match mode:
		"daily":
			return "Evening Ephemeris"
		"weekly":
			return "Grand Alignment"
		_:
			return str(puzzle.get("title", ""))


# ── Board rules ────────────────────────────────────────────────────────────

func ring_count() -> int:
	return int(puzzle.get("rings", 0))


func step_count() -> int:
	return int(puzzle.get("steps", 12))


func par() -> int:
	return int(puzzle.get("par", 0))


func is_solved() -> bool:
	for v in state:
		if int(v) != 0:
			return false
	return true


func rotate(ring: int, dir: int) -> Dictionary:
	if puzzle.is_empty():
		return {"ok": false, "reason": "no_puzzle"}
	if solved:
		return {"ok": false, "reason": "solved"}
	if ring < 0 or ring >= ring_count():
		return {"ok": false, "reason": "ring"}
	if dir != 1 and dir != -1:
		return {"ok": false, "reason": "direction"}
	if bool(puzzle["ratchet"][ring]) and dir < 0:
		return {"ok": false, "reason": "ratchet"}
	undo_stack.append({"state": state.duplicate(), "moves": moves, "selected": selected})
	if undo_stack.size() > 500:
		undo_stack.pop_front()
	var n := step_count()
	state[ring] = posmod(int(state[ring]) + dir, n)
	var links: Array = puzzle["links"]
	for edge in links:
		var a := int(edge[0])
		var b := int(edge[1])
		var w := int(edge[2])
		if a == ring:
			state[b] = posmod(int(state[b]) + dir * w, n)
		elif b == ring:
			state[a] = posmod(int(state[a]) + dir * w, n)
	moves += 1
	hint_ring = -1
	hint_dir = 0
	selected = ring
	var won := is_solved()
	var out := {"ok": true, "ring": ring, "dir": dir, "solved": won, "moves": moves, "stars": 0, "rewards": []}
	if won:
		solved = true
		out["stars"] = stars_for(moves, par())
		out["rewards"] = _on_solved(int(out["stars"]))
	return out


func undo() -> bool:
	if solved or undo_stack.is_empty():
		return false
	var snap: Dictionary = undo_stack.pop_back()
	state = snap["state"].duplicate()
	moves = int(snap["moves"])
	selected = int(snap["selected"])
	hint_ring = -1
	hint_dir = 0
	return true


func reset_board() -> void:
	state = initial.duplicate()
	moves = 0
	undo_stack.clear()
	selected = 0
	solved = false
	hint_ring = -1
	hint_dir = 0


func stars_for(move_count: int, par_value: int) -> int:
	if move_count <= par_value + 2:
		return 3
	if move_count <= par_value + 6:
		return 2
	return 1


func hint() -> Dictionary:
	if puzzle.is_empty():
		return {"ring": -1, "dir": 0, "text": "No dial is open."}
	if solved:
		return {"ring": -1, "dir": 0, "text": "The dial is already home."}
	var n := step_count()
	var r := ring_count()
	var inv: Array = puzzle["inv"]
	var rhs := []
	for i in range(r):
		rhs.append(posmod(-int(state[i]), n))
	var u := []
	for j in range(r):
		var total := 0
		for i in range(r):
			total += int(inv[j][i]) * int(rhs[i])
		u.append(posmod(total, n))
	for j in range(r):
		var cw := int(u[j])
		if cw == 0:
			continue
		var ratchet := bool(puzzle["ratchet"][j])
		var dir := 1
		var needed := cw
		if not ratchet and cw > n - cw:
			dir = -1
			needed = n - cw
		hint_ring = j
		hint_dir = dir
		var direction_name := "clockwise" if dir == 1 else "counterclockwise"
		var stops := "stop" if needed == 1 else "stops"
		var text := "Ring %d is %d %s short of its notch. Turn it %s." % [j + 1, needed, stops, direction_name]
		if ratchet:
			text += " Its ratchet only goes clockwise."
		return {"ring": j, "dir": dir, "text": text}
	return {"ring": -1, "dir": 0, "text": "Every ring is home."}


func ring_couplings(ring: int) -> Array:
	var out := []
	if puzzle.is_empty():
		return out
	for edge in puzzle["links"]:
		var a := int(edge[0])
		var b := int(edge[1])
		var w := int(edge[2])
		if a == ring:
			out.append({"ring": b, "dir": w})
		elif b == ring:
			out.append({"ring": a, "dir": w})
	if bool(puzzle["ratchet"][ring]):
		out.append({"ratchet": true})
	return out


func coupling_text(ring: int) -> String:
	var parts := []
	for edge in puzzle["links"]:
		var a := int(edge[0])
		var b := int(edge[1])
		var w := int(edge[2])
		var other := -1
		if a == ring:
			other = b
		elif b == ring:
			other = a
		if other >= 0:
			if w > 0:
				parts.append("Ring %d turns with it" % (other + 1))
			else:
				parts.append("Ring %d turns opposite" % (other + 1))
	if bool(puzzle["ratchet"][ring]):
		parts.append("one-way ratchet")
	if parts.is_empty():
		return "This ring turns alone."
	return "; ".join(parts) + "."


# ── Completion & rewards ───────────────────────────────────────────────────

func _on_solved(stars: int) -> Array:
	var rewards := []
	match mode:
		"campaign":
			var old := int(completed_dials.get(puzzle_id, 0))
			if stars > old:
				completed_dials[puzzle_id] = stars
			var chapter := int(puzzle["chapter"])
			var slot := int(puzzle["slot"]) + 1
			if slot == 3 or slot == 6:
				for card in Data.CARDS:
					if int(card["chapter"]) == chapter and int(card["slot"]) == slot:
						var cid := str(card["id"])
						if not cards.has(cid):
							cards[cid] = true
							rewards.append({"type": "card", "id": cid, "new": true})
						else:
							rewards.append({"type": "card", "id": cid, "new": false})
			if slot == 6:
				var key := str(chapter)
				if not lenses.has(key):
					lenses[key] = true
					rewards.append({"type": "lens", "chapter": chapter, "new": true})
			if campaign_completed_count() >= Data.DIALS.size() and not ending_seen:
				ending_seen = true
				rewards.append({"type": "ending", "new": true})
		"daily":
			var first := not daily_done.has(active_key)
			if first:
				daily_done[active_key] = stars
			elif stars > int(daily_done[active_key]):
				daily_done[active_key] = stars
			rewards.append({"type": "daily", "new": first, "stars": stars, "date": active_key})
		"weekly":
			var first_w := not weekly_done.has(active_key)
			if first_w:
				weekly_done[active_key] = {"pool": pool_index, "stars": stars}
				weekly_seals[str(pool_index)] = true
			else:
				var oldw: Dictionary = weekly_done[active_key]
				if stars > int(oldw.get("stars", 0)):
					oldw["stars"] = stars
					weekly_done[active_key] = oldw
			rewards.append({"type": "weekly", "new": first_w, "stars": stars, "week": active_key, "pool": pool_index})
	save_game()
	return rewards


# ── Progress queries ───────────────────────────────────────────────────────

func campaign_completed_count() -> int:
	return completed_dials.size()


func total_stars() -> int:
	var total := 0
	for k in completed_dials:
		total += int(completed_dials[k])
	return total


func best_stars_for(id: String) -> int:
	return int(completed_dials.get(id, 0))


func perfect_count() -> int:
	var count := 0
	for k in completed_dials:
		if int(completed_dials[k]) == 3:
			count += 1
	return count


func dial_index(id: String) -> int:
	for i in range(Data.DIALS.size()):
		if str(Data.DIALS[i]["id"]) == id:
			return i
	return -1


func is_dial_unlocked(id: String) -> bool:
	var idx := dial_index(id)
	if idx < 0:
		return false
	if idx == 0:
		return true
	return completed_dials.has(str(Data.DIALS[idx - 1]["id"]))


func chapter_done_count(chapter: int) -> int:
	var count := 0
	for d in Data.DIALS:
		if int(d["chapter"]) == chapter and completed_dials.has(str(d["id"])):
			count += 1
	return count


func chapter_unlocked(chapter: int) -> bool:
	for d in Data.DIALS:
		if int(d["chapter"]) == chapter:
			return is_dial_unlocked(str(d["id"]))
	return false


func is_chapter_complete(chapter: int) -> bool:
	return chapter_done_count(chapter) >= 6


func current_rank() -> String:
	return Data.rank_for(campaign_completed_count())


func daily_streak_current() -> int:
	var today := days_from_date(today_string())
	var cur := today
	if not daily_done.has(_date_from_days(cur)):
		cur -= 1
	var streak := 0
	while daily_done.has(_date_from_days(cur)):
		streak += 1
		cur -= 1
	return streak


func daily_streak_best() -> int:
	var days := []
	for key in daily_done:
		days.append(days_from_date(str(key)))
	days.sort()
	var best := 0
	var run := 0
	var prev := -99999999
	for d in days:
		if d == prev + 1:
			run += 1
		else:
			run = 1
		prev = d
		if run > best:
			best = run
	return best


func _date_from_days(day_index: int) -> String:
	return Time.get_date_string_from_unix_time(int(day_index) * 86400)


func weekly_seal_count() -> int:
	return weekly_seals.size()


func summary_text() -> String:
	var lines := []
	lines.append("THE TURNING SKY")
	lines.append("Rank: %s" % current_rank())
	lines.append("Campaign: %d/%d dials · %d/%d stars · %d perfect" % [campaign_completed_count(), Data.DIALS.size(), total_stars(), Data.DIALS.size() * 3, perfect_count()])
	lines.append("Atlas: %d/%d constellations · %d/6 lenses" % [cards.size(), Data.CARDS.size(), lenses.size()])
	lines.append("Daily: %d day%s marked · streak %d (best %d)" % [daily_done.size(), "" if daily_done.size() == 1 else "s", daily_streak_current(), daily_streak_best()])
	lines.append("Weekly: %d/8 seals" % weekly_seal_count())
	return "\n".join(lines)


# ── Settings & persistence ─────────────────────────────────────────────────

func set_larger_text(v: bool) -> void:
	larger_text = v
	save_game()


func set_high_contrast(v: bool) -> void:
	high_contrast = v
	save_game()


func set_reduce_motion(v: bool) -> void:
	reduce_motion = v
	save_game()


func set_sound_on(v: bool) -> void:
	sound_on = v
	save_game()


func reset_all_progress() -> void:
	completed_dials.clear()
	cards.clear()
	lenses.clear()
	daily_done.clear()
	weekly_done.clear()
	weekly_seals.clear()
	ending_seen = false
	save_game()


func save_game() -> void:
	var data := {
		"version": 1,
		"completed_dials": completed_dials,
		"cards": cards,
		"lenses": lenses,
		"daily_done": daily_done,
		"weekly_done": weekly_done,
		"weekly_seals": weekly_seals,
		"ending_seen": ending_seen,
		"larger_text": larger_text,
		"high_contrast": high_contrast,
		"reduce_motion": reduce_motion,
		"sound_on": sound_on,
	}
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))


func load_game() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	completed_dials = _int_dict(parsed.get("completed_dials", {}))
	cards = _bool_dict(parsed.get("cards", {}))
	lenses = _bool_dict(parsed.get("lenses", {}))
	daily_done = _int_dict(parsed.get("daily_done", {}))
	weekly_seals = _bool_dict(parsed.get("weekly_seals", {}))
	weekly_done = {}
	var wd = parsed.get("weekly_done", {})
	if typeof(wd) == TYPE_DICTIONARY:
		for k in wd:
			var v = wd[k]
			if typeof(v) == TYPE_DICTIONARY:
				weekly_done[str(k)] = {"pool": int(v.get("pool", -1)), "stars": int(v.get("stars", 0))}
	ending_seen = bool(parsed.get("ending_seen", false))
	larger_text = bool(parsed.get("larger_text", false))
	high_contrast = bool(parsed.get("high_contrast", false))
	reduce_motion = bool(parsed.get("reduce_motion", false))
	sound_on = bool(parsed.get("sound_on", true))
	return true


func _int_dict(raw) -> Dictionary:
	var out := {}
	if typeof(raw) == TYPE_DICTIONARY:
		for k in raw:
			out[str(k)] = int(raw[k])
	return out


func _bool_dict(raw) -> Dictionary:
	var out := {}
	if typeof(raw) == TYPE_DICTIONARY:
		for k in raw:
			out[str(k)] = bool(raw[k])
	return out
