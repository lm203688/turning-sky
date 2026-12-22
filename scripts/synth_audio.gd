extends Node
# Procedural, dependency-free audio for The Turning Sky (bell chimes, gear ticks,
# warm pad, completion arpeggio). Safe/no-op when disabled or on headless hosts.

var enabled := true
var _players: Array = []
var _pad: AudioStreamPlayer
var _streams := {}


func _ready() -> void:
	_build_streams()
	_pad = AudioStreamPlayer.new()
	_pad.name = "Pad"
	add_child(_pad)
	var pad_stream := _make_pad()
	if pad_stream != null:
		_pad.stream = pad_stream
		_pad.volume_db = -20.0
		_pad.bus = "Master"


func _build_streams() -> void:
	_streams["select"] = _make_tone([660.0], 0.06, 0.15, 0.002)
	_streams["tick"] = _make_click(0.045, 0.45)
	_streams["chime"] = _make_tone([880.0, 1320.0], 0.36, 0.28, 0.008)
	_streams["locked"] = _make_tone([180.0], 0.12, 0.18, 0.004)
	_streams["hint"] = _make_tone([1046.5, 1568.0], 0.28, 0.20, 0.006)
	_streams["solve"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.26, 0.32)
	_streams["card"] = _make_arpeggio([659.25, 880.0, 1174.66], 0.30, 0.28)
	_streams["page"] = _make_tone([392.0, 523.25], 0.10, 0.14, 0.004)


func set_enabled(value: bool) -> void:
	enabled = value
	if _pad != null:
		if enabled and not _pad.playing:
			_pad.play()
		elif not enabled:
			_pad.stop()


func _play(key: String, volume_db: float = -8.0) -> void:
	if not enabled:
		return
	if not _streams.has(key):
		return
	var p := AudioStreamPlayer.new()
	p.stream = _streams[key]
	p.volume_db = volume_db
	add_child(p)
	p.finished.connect(func(): p.queue_free())
	p.play()


func play_select() -> void:
	_play("select", -12.0)


func play_tick() -> void:
	_play("tick", -7.0)


func play_chime() -> void:
	_play("chime", -8.0)


func play_locked() -> void:
	_play("locked", -10.0)


func play_hint() -> void:
	_play("hint", -10.0)


func play_solve() -> void:
	_play("solve", -5.0)


func play_card() -> void:
	_play("card", -7.0)


func play_page() -> void:
	_play("page", -12.0)


func _make_tone(freqs: Array, duration: float, amp: float, attack: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(duration * rate)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(rate)
		var env := minf(1.0, t / maxf(attack, 0.0001)) * exp(-3.3 * t / maxf(duration, 0.001))
		var s := 0.0
		for f in freqs:
			s += sin(TAU * float(f) * t) * 0.55
			s += sin(TAU * float(f) * 2.0 * t) * 0.12
		s *= env * amp
		var v := int(clampf(s * 32767.0, -32767.0, 32767.0))
		data.encode_s16(i * 2, v)
	return _wav(data, rate)


func _make_arpeggio(notes: Array, spacing: float, tail: float) -> AudioStreamWAV:
	var rate := 22050
	var duration := spacing * float(notes.size() - 1) + tail + 0.08
	var count := int(duration * rate)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(rate)
		var s := 0.0
		for n in range(notes.size()):
			var start := spacing * float(n)
			if t >= start:
				var tt := t - start
				var env := minf(1.0, tt / 0.008) * exp(-3.8 * tt / (tail + 0.08))
				s += sin(TAU * float(notes[n]) * tt) * 0.52 * env
				s += sin(TAU * float(notes[n]) * 2.0 * tt) * 0.09 * env
		s *= 0.42
		var v := int(clampf(s * 32767.0, -32767.0, 32767.0))
		data.encode_s16(i * 2, v)
	return _wav(data, rate)


func _make_click(duration: float, amp: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(duration * rate)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(rate)
		var env := exp(-70.0 * t)
		var s := sin(TAU * 210.0 * t) * 0.5 + sin(TAU * 940.0 * t) * 0.35
		s *= env * amp
		var v := int(clampf(s * 32767.0, -32767.0, 32767.0))
		data.encode_s16(i * 2, v)
	return _wav(data, rate)


func _make_pad() -> AudioStreamWAV:
	var rate := 11025
	var duration := 8.0
	var count := int(duration * rate)
	var data := PackedByteArray()
	data.resize(count * 2)
	var freqs := [110.0, 164.81, 220.0, 329.63]
	for i in range(count):
		var t := float(i) / float(rate)
		var s := 0.0
		for k in range(freqs.size()):
			s += sin(TAU * freqs[k] * t + sin(0.11 * t + k) * 0.3) * 0.16
		s *= 0.5 + 0.5 * sin(TAU * 0.125 * t)
		var v := int(clampf(s * 32767.0, -32767.0, 32767.0))
		data.encode_s16(i * 2, v)
	return _wav(data, rate)


func _wav(data: PackedByteArray, rate: int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return wav
