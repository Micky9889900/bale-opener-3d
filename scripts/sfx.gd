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
var music_b: AudioStreamPlayer
var music_layer: AudioStreamPlayer
var _combo_level := 0
var _music_name := ""
var _music_tw: Tween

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
	# v2.2: custom horns + Mill Rush sounds (all procedural)
	streams["horn_classic"] = _beeps([1150.0, 1450.0], 0.16, 0.07, 2, 0.32)
	streams["horn_truck"] = _sustain([233.0, 294.0, 349.0], 1.0, 0.42, "saw", 5.5, 0.012, 0.03)
	streams["horn_whistle"] = _sustain([880.0, 1318.0, 1760.0], 1.1, 0.32, "sine", 6.0, 0.006, 0.18, 0.08)
	streams["horn_boss"] = _sustain([98.0, 147.0, 196.0, 247.0], 1.3, 0.48, "square", 3.0, 0.02, 0.02, 0.0, true)
	streams["crunch"] = _noise(0.22, 0.75, 0.55, 14.0)
	streams["cheer"] = _cheer()
	streams["rush"] = _arp([392.0, 523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0, 2093.0, 2637.0], 0.045, 0.4, "square")
	streams["rush_end"] = _arp([1046.5, 783.99, 659.25, 523.25], 0.07, 0.3)
	streams["sparkle"] = _arp([2093.0, 2637.0, 3136.0, 2637.0, 3520.0], 0.035, 0.22)
	streams["spin_win"] = _arp([523.25, 783.99, 1046.5, 1568.0, 2093.0], 0.06, 0.38)
	# v2.3: metallic scissor snip + tensioned steel band twang/ping + bale expansion whump/poof
	streams["steel_snip"] = _steel_snip(false)
	streams["steel_snap_heavy"] = _steel_snip(true)
	streams["bale_poof"] = _bale_poof()
	streams["horn_port_fog"] = _sustain([110.0, 146.8, 220.0], 1.4, 0.45, "saw", 3.5, 0.015, 0.25)
	streams["horn_mill_siren"] = _sustain([440.0, 660.0, 880.0], 1.0, 0.34, "sine", 9.0, 0.04, 0.15)
	streams["fever_start"] = _arp([523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0, 2093.0], 0.055, 0.42)
	streams["golden_gem"] = _arp([1046.5, 1318.5, 1568.0, 2093.0, 2637.0], 0.06, 0.40)
	streams["coffee_pour"] = _coffee_pour()
	music = AudioStreamPlayer.new()
	music.volume_db = -11.0
	add_child(music)
	music_b = AudioStreamPlayer.new()
	music_b.volume_db = -40.0
	add_child(music_b)
	music_layer = AudioStreamPlayer.new()
	music_layer.volume_db = -44.0
	add_child(music_layer)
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

func current_music() -> String:
	return _music_name

static func music_for_context(loc: String, level: int, boss: bool, rush: bool, fever: bool) -> String:
	if fever:
		return "fever"
	if rush:
		return "rush_hi"
	if boss:
		return "boss"
	match loc:
		"outside":
			return "loc_outside"
		"port":
			return "loc_port"
		"fionorte":
			return "loc_fionorte"
		_:
			return "loc_fabrica_hi" if level >= 15 else "loc_fabrica"

func set_music(n: String, fade := 0.65) -> void:
	if n == _music_name and music.playing:
		return
	_music_name = n
	if not music_on or n == "":
		if _music_tw and _music_tw.is_valid():
			_music_tw.kill()
		music.stop()
		if music_b:
			music_b.stop()
		return
	var path := "res://music/%s.ogg" % n
	if not ResourceLoader.exists(path):
		path = "res://music/game.ogg"
		if not ResourceLoader.exists(path):
			music.stop()
			return
	var st: AudioStream = load(path)
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	if _music_tw and _music_tw.is_valid():
		_music_tw.kill()
	if music.playing and fade > 0.05 and music_b != null:
		# Crossfade: move old track to music_b, fade in new track on music
		music_b.stream = music.stream
		music_b.volume_db = music.volume_db
		music_b.play(music.get_playback_position())
		music.stream = st
		music.volume_db = -36.0
		music.play()
		_music_tw = create_tween()
		_music_tw.set_parallel(true)
		_music_tw.tween_property(music, "volume_db", -11.0, fade)
		_music_tw.tween_property(music_b, "volume_db", -42.0, fade)
		_music_tw.chain().tween_callback(func() -> void:
			if music_b:
				music_b.stop())
	else:
		music.stream = st
		music.volume_db = -11.0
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

# sustained horn-like chord with vibrato, an attack/release envelope and optional breath noise
func _sustain(freqs: Array, dur: float, vol: float, shape: String, vib_hz: float, vib_amt: float, release: float, breath := 0.0, wah := false) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phases: Array[float] = []
	for f in freqs:
		phases.append(0.0)
	var y := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		var vib := 1.0 + sin(t * TAU * vib_hz) * vib_amt
		for k in freqs.size():
			phases[k] += float(freqs[k]) * vib / RATE
			v += _osc(shape, phases[k])
		v /= float(freqs.size())
		if breath > 0.0:
			y = lerpf(y, randf_range(-1.0, 1.0), 0.6)
			v += y * breath
		if wah:
			var cut := 0.08 + 0.25 * (0.5 + 0.5 * sin(t * 5.0))
			lp = lerpf(lp, v, cut)
			v = lp * 1.6
		var env := minf(1.0, t / 0.04) * minf(1.0, (dur - t) / maxf(release, 0.05))
		s[i] = clampf(v * env * vol, -1.0, 1.0)
	return _wav(s)

func _beeps(freqs: Array, beep: float, gap: float, times: int, vol: float) -> AudioStreamWAV:
	var dur := (beep + gap) * times + 0.05
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var k := int(t / (beep + gap))
		var lt := t - k * (beep + gap)
		if k >= times or lt > beep:
			continue
		var v := 0.0
		for f in freqs:
			v += _osc("square", t * float(f)) * 0.6 + _osc("sine", t * float(f)) * 0.4
		var env := minf(1.0, lt * 200.0) * minf(1.0, (beep - lt) * 80.0)
		s[i] = v / float(freqs.size()) * env * vol
	return _wav(s)

func _cheer() -> AudioStreamWAV:
	var dur := 1.4
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var y := 0.0
	var y2 := 0.0
	for i in n:
		var t := float(i) / RATE
		y = lerpf(y, randf_range(-1.0, 1.0), 0.35)
		y2 = lerpf(y2, y, 0.25)
		var trem := 0.7 + 0.3 * sin(t * TAU * (7.0 + sin(t * 3.0) * 2.0))
		var env := minf(1.0, t / 0.25) * minf(1.0, (dur - t) / 0.6)
		var whistle := sin(t * TAU * (1800.0 + 400.0 * minf(t * 3.0, 1.0))) * 0.15 * maxf(0.0, 1.0 - absf(t - 0.5) * 4.0)
		s[i] = ((y - y2) * 1.4 * trem + whistle) * env * 0.45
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


func _steel_snip(heavy: bool) -> AudioStreamWAV:
	var dur := 0.52 if heavy else 0.38
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var y := 0.0
	var ph1 := 0.0
	var ph2 := 0.0
	var ph3 := 0.0
	var ph4 := 0.0
	var f0 := 540.0 if heavy else 790.0
	for i in n:
		var t := float(i) / RATE
		# 0..0.025s: sharp metallic scissor blade clack/snip
		var clack := 0.0
		if t < 0.028:
			y = lerpf(y, randf_range(-1.0, 1.0), 0.92)
			var c_env := exp(-t * 140.0)
			clack = (y * 0.6 + sin(t * TAU * 3400.0) * 0.4 + sin(t * TAU * 5100.0) * 0.3) * c_env * 0.85
		# 0.018s+: springy tensioned steel wire twang / ping with upward pitch recoil
		var twang := 0.0
		if t >= 0.016:
			var lt := t - 0.016
			var bend := 1.0 + 0.16 * exp(-lt * 22.0) * cos(lt * TAU * 18.0)
			ph1 += f0 * bend / RATE
			ph2 += (f0 * 2.04) * bend / RATE
			ph3 += (f0 * 3.17) * bend / RATE
			ph4 += (f0 * 4.62) / RATE
			var dec := 7.0 if heavy else 10.5
			var t_env := minf(1.0, lt * 350.0) * exp(-lt * dec)
			twang = (sin(ph1 * TAU) * 0.45 + sin(ph2 * TAU) * 0.3 + sin(ph3 * TAU) * 0.18 + sin(ph4 * TAU) * 0.12) * t_env * (0.72 if heavy else 0.58)
		s[i] = clampf(clack + twang, -1.0, 1.0)
	return _wav(s)

func _bale_poof() -> AudioStreamWAV:
	var dur := 0.46
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		# Soft low whump (98 Hz dropping to 42 Hz)
		var f := lerpf(98.0, 42.0, minf(1.0, t * 4.5))
		ph += f / RATE
		var whump := sin(ph * TAU) * minf(1.0, t * 50.0) * exp(-t * 8.0) * 0.58
		# Breathy compressed-cotton expansion poof (filtered noise)
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.16)
		var poof := lp * minf(1.0, t * 25.0) * exp(-t * 6.5) * 0.65
		s[i] = clampf(whump + poof, -1.0, 1.0)
	return _wav(s)

func _coffee_pour() -> AudioStreamWAV:
	var dur := 0.85
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		# 0..0.60s: frothy espresso steam hiss + liquid trickle
		var pour := 0.0
		if t < 0.62:
			var nz := randf_range(-1.0, 1.0)
			lp = lerpf(lp, nz, 0.35)
			var bubble := 0.7 + 0.3 * sin(t * TAU * (28.0 + t * 22.0))
			var env := minf(1.0, t * 20.0) * minf(1.0, (0.62 - t) * 14.0)
			pour = (nz * 0.25 + lp * 0.45) * bubble * env * 0.55
		# 0.58s+: crisp ceramic espresso cup clink
		var clink := 0.0
		if t >= 0.58:
			var lt := t - 0.58
			var cenv := exp(-lt * 24.0) * minf(1.0, lt * 350.0)
			clink = (sin(lt * TAU * 2380.0) * 0.55 + sin(lt * TAU * 4120.0) * 0.35 + sin(lt * TAU * 6290.0) * 0.15) * cenv * 0.65
		s[i] = clampf(pour + clink, -1.0, 1.0)
	return _wav(s)

func set_combo_intensity(combo_mult: int) -> void:
	_combo_level = clampi(combo_mult, 0, 10)
	if music_layer == null:
		return
	if not music_on or _combo_level < 2 or _music_name == "" or _music_name == "menu":
		if music_layer.playing:
			music_layer.stop()
		return
	var lp := "res://music/combo_layer.ogg"
	if not music_layer.playing and ResourceLoader.exists(lp):
		var st: AudioStream = load(lp)
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = true
		music_layer.stream = st
		music_layer.play()
	var frac := clampf(float(_combo_level - 1) / 9.0, 0.0, 1.0)
	music_layer.volume_db = lerpf(-28.0, -13.0, frac)
	music_layer.pitch_scale = lerpf(1.0, 1.12, frac)
