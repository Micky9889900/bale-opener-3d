class_name Sfx
extends Node

const RATE := 22050
var streams := {}
var players: Array[AudioStreamPlayer] = []
var engine: AudioStreamPlayer
var hum: AudioStreamPlayer
var alarm: AudioStreamPlayer
var hydro: AudioStreamPlayer
var muted := false
var music_on := true
var music: AudioStreamPlayer
var _music_name := ""

func _ready() -> void:
	streams["click"] = _tone([880.0], 0.08, 0.45, "sine", 30.0)
	streams["beep"] = _tone([1450.0], 0.13, 0.28, "square", 4.0)
	streams["snip"] = _noise(0.09, 0.7, 0.85, 30.0)
	streams["whoosh"] = _noise(0.5, 0.45, 0.18, 4.0)
	streams["clang"] = _tone([523.0, 1187.0, 1873.0, 2610.0], 0.8, 0.5, "sine", 5.0)
	streams["chime"] = _arp([523.25, 659.25, 783.99, 1046.5], 0.1, 0.4)
	streams["fail"] = _arp([392.0, 311.0, 233.0], 0.18, 0.3, "square")
	streams["drop"] = _thud()
	streams["pick"] = _arp([330.0, 495.0], 0.06, 0.4)
	streams["place"] = _arp([660.0, 880.0, 1320.0], 0.06, 0.4)
	streams["star"] = _arp([1046.5, 1318.5, 1568.0, 2093.0], 0.07, 0.35)
	streams["warn"] = _arp([988.0, 740.0, 988.0, 740.0], 0.12, 0.3, "square")
	streams["coin"] = _arp([1568.0, 2093.0], 0.045, 0.28)
	streams["cash"] = _arp([1046.5, 1318.5, 1568.0, 2093.0, 2637.0], 0.05, 0.32)
	streams["pop"] = _tone([620.0, 930.0], 0.09, 0.4, "sine", 24.0)
	streams["tick"] = _tone([2200.0], 0.03, 0.25, "square", 60.0)
	streams["levelup"] = _arp([523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0], 0.085, 0.38)
	streams["combo"] = _arp([784.0, 988.0, 1175.0], 0.05, 0.35, "square")
	streams["horn"] = _tone([196.0, 247.0, 294.0], 0.9, 0.4, "square", 2.0)
	streams["bell"] = _tone([1318.0, 1760.0, 2637.0], 0.6, 0.35, "sine", 6.0)
	streams["unlock"] = _arp([392.0, 523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0, 2093.0], 0.07, 0.36)
	streams["fix"] = _arp([880.0, 1320.0, 1760.0], 0.05, 0.35)
	music = AudioStreamPlayer.new()
	music.volume_db = -11.0
	add_child(music)
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	engine = _loop(_engine_wave(), -13.0)
	hum = _loop(_hum_wave(), -15.0)
	alarm = _loop(_alarm_wave(), -10.0)
	hydro = _loop(_hydro_wave(), -18.0)

func play(n: String, pitch := 1.0, db := 0.0) -> void:
	if muted or not streams.has(n):
		return
	for p in players:
		if not p.playing:
			p.stream = streams[n]
			p.pitch_scale = pitch
			p.volume_db = db
			p.play()
			return

func set_loop(p: AudioStreamPlayer, on: bool, pitch := 1.0) -> void:
	if p == null:
		return
	on = on and not muted
	if on and not p.playing:
		p.play()
	elif not on and p.playing:
		p.stop()
	p.pitch_scale = clampf(pitch, 0.3, 3.0)

func set_music(n: String) -> void:
	if n == _music_name and music.playing:
		return
	_music_name = n
	if not music_on or n == "":
		music.stop()
		return
	var path := "res://music/%s.ogg" % n
	if not ResourceLoader.exists(path):
		music.stop()
		return
	var st: AudioStream = load(path)
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	music.stream = st
	music.play()

func set_music_on(on: bool) -> void:
	music_on = on
	if not on:
		music.stop()
	else:
		var n := _music_name
		_music_name = ""
		set_music(n)

func stop_all() -> void:
	for p in [engine, hum, alarm, hydro]:
		set_loop(p, false)

func _wav(s: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(s.size() * 2)
	for i in s.size():
		data.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = s.size()
	return w

func _loop(w: AudioStreamWAV, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = w
	p.volume_db = db
	add_child(p)
	return p

func _osc(shape: String, ph: float) -> float:
	ph = fmod(ph, 1.0)
	if shape == "square":
		return 1.0 if ph < 0.5 else -1.0
	if shape == "saw":
		return ph * 2.0 - 1.0
	return sin(ph * TAU)

func _tone(freqs: Array, dur: float, vol: float, shape := "sine", decay := 8.0) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for f in freqs:
			v += _osc(shape, t * float(f))
		var env := exp(-t * decay) * minf(1.0, t * 300.0) * minf(1.0, (dur - t) * 60.0)
		s[i] = v / float(freqs.size()) * env * vol
	return _wav(s)

func _arp(freqs: Array, step: float, vol: float, shape := "sine") -> AudioStreamWAV:
	var tail := 0.35
	var dur := step * freqs.size() + tail
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var k := mini(int(t / step), freqs.size() - 1)
		var lt := t - k * step
		var f: float = freqs[k]
		var env := exp(-lt * 7.0) * minf(1.0, lt * 300.0) * minf(1.0, (dur - t) * 30.0)
		s[i] = (_osc(shape, t * f) * 0.8 + _osc("sine", t * f * 2.0) * 0.2) * env * vol
	return _wav(s)

func _noise(dur: float, vol: float, bright: float, decay: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		y = lerpf(y, randf_range(-1.0, 1.0), bright)
		var env := minf(1.0, t * 200.0) * exp(-t * decay) * minf(1.0, (dur - t) * 40.0)
		s[i] = y * env * vol * (1.0 + (1.0 - bright))
	return _wav(s)

func _thud() -> AudioStreamWAV:
	var dur := 0.45
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		ph += (120.0 - t * 150.0) / RATE
		y = lerpf(y, randf_range(-1.0, 1.0), 0.25)
		s[i] = (sin(ph * TAU) * 0.8 + y * 0.4) * exp(-t * 9.0) * 0.8
	return _wav(s)

func _engine_wave() -> AudioStreamWAV:
	var n := RATE
	var s := PackedFloat32Array()
	s.resize(n)
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		y = lerpf(y, randf_range(-1.0, 1.0), 0.08)
		var chug := 0.65 + 0.35 * sin(t * 24.0 * TAU)
		s[i] = (_osc("saw", t * 48.0) * 0.45 + _osc("square", t * 96.0) * 0.12 + sin(t * 24.0 * TAU) * 0.3 + y * 0.5) * chug * 0.6
	return _wav(s, true)

func _hum_wave() -> AudioStreamWAV:
	var n := RATE
	var s := PackedFloat32Array()
	s.resize(n)
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		y = lerpf(y, randf_range(-1.0, 1.0), 0.3)
		s[i] = (sin(t * 100.0 * TAU) * 0.35 + sin(t * 200.0 * TAU) * 0.12 + y * 0.35 * (0.8 + 0.2 * sin(t * 8.0 * TAU))) * 0.7
	return _wav(s, true)

func _alarm_wave() -> AudioStreamWAV:
	var n := RATE
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var f := 740.0 if fmod(t, 0.5) < 0.25 else 980.0
		s[i] = _osc("square", t * f) * 0.25
	return _wav(s, true)

func _hydro_wave() -> AudioStreamWAV:
	var n := RATE / 2
	var s := PackedFloat32Array()
	s.resize(n)
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		y = lerpf(y, randf_range(-1.0, 1.0), 0.5)
		s[i] = (sin(t * 220.0 * TAU) * 0.3 + sin(t * 440.0 * TAU) * 0.15 + y * 0.25) * 0.6
	return _wav(s, true)
