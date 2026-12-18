class_name Dialogue
extends CanvasLayer
# Visual-novel dialogue: portraits, typewriter text, voices, tap to advance, skip, drama effects.
# Also shows short in-game "barks" (portrait card + voice line).

signal scene_done(id: String)

const CPS := 140.0
var game: Node
var root: Control
var dim: ColorRect
var flash: ColorRect
var box: PanelContainer
var name_plate: PanelContainer
var name_lbl: Label
var text_lbl: Label
var tap_lbl: Label
var skip_btn: Button
var act_lbl: Label
var por_frame: PanelContainer
var por_tex: TextureRect
var bang: Label
var voice: AudioStreamPlayer
var sting: AudioStreamPlayer
var bark_voice: AudioStreamPlayer
var bark_card: PanelContainer
var bark_por: TextureRect
var bark_name: Label
var bark_text: Label
var big_card: Control
var big_por: TextureRect
var big_text: Label

var scene_id := ""
var lines: Array = []
var idx := -1
var typing := false
var shown := 0.0
var on_done: Callable = Callable()
var active := false
var shake_t := 0.0
var bark_t := 0.0
var big_t := 0.0
var _por_cache := {}
var _t := 0.0
var act_wait := 0.0

func _init() -> void:
	layer = 36

func setup(g: Node) -> void:
	game = g
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.visible = false
	add_child(root)
	root.gui_input.connect(_on_input)
	dim = ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.1, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# portrait
	por_frame = PanelContainer.new()
	por_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	por_frame.add_theme_stylebox_override("panel", UI.style(Color("ffffff"), 26, 6, Color("1d2a44"), 10))
	root.add_child(por_frame)
	por_tex = TextureRect.new()
	por_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	por_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	por_tex.custom_minimum_size = Vector2(300, 300)
	por_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	por_frame.add_child(por_tex)
	# text box
	box = UI.panel(root, Color("16203a"), 28)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", UI.style(Color(0.08, 0.11, 0.22, 0.96), 28, 5, Color("ffd21a"), 10))
	box.anchor_left = 0.0
	box.anchor_right = 1.0
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = 28
	box.offset_right = -28
	box.offset_top = -214
	box.offset_bottom = -20
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, 34)
	m.add_theme_constant_override("margin_top", 34)
	m.add_theme_constant_override("margin_bottom", 18)
	box.add_child(m)
	text_lbl = UI.label(m, "", 34, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 6)
	text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	text_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	name_plate = PanelContainer.new()
	name_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(name_plate)
	var nm := MarginContainer.new()
	nm.add_theme_constant_override("margin_left", 22)
	nm.add_theme_constant_override("margin_right", 22)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_plate.add_child(nm)
	name_lbl = UI.label(nm, "", 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 8)
	tap_lbl = UI.label(root, "TAP  >", 24, Color("ffd21a"), HORIZONTAL_ALIGNMENT_RIGHT, 6)
	tap_lbl.anchor_left = 1.0
	tap_lbl.anchor_right = 1.0
	tap_lbl.anchor_top = 1.0
	tap_lbl.anchor_bottom = 1.0
	tap_lbl.offset_left = -220
	tap_lbl.offset_right = -56
	tap_lbl.offset_top = -64
	tap_lbl.offset_bottom = -30
	skip_btn = UI.button(root, "SKIP STORY  >>", Color("4a5568"), func() -> void: skip(), 22, Vector2(250, 56))
	UI.place(skip_btn, Control.PRESET_TOP_RIGHT, Vector2(20, 20), Vector2(250, 56))
	act_lbl = UI.label(root, "", 72, Color("ffd21a"), HORIZONTAL_ALIGNMENT_CENTER, 18)
	act_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	act_lbl.offset_left = -600
	act_lbl.offset_right = 600
	act_lbl.offset_top = -200
	act_lbl.offset_bottom = -80
	act_lbl.pivot_offset = Vector2(600, 60)
	act_lbl.add_theme_color_override("font_outline_color", Color("8a1f4a"))
	bang = UI.label(root, "!", 150, Color("ff3b2f"), HORIZONTAL_ALIGNMENT_CENTER, 22)
	bang.size = Vector2(120, 170)
	bang.pivot_offset = Vector2(60, 85)
	bang.visible = false
	flash = ColorRect.new()
	flash.color = Color(1, 0.2, 0.15, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	voice = AudioStreamPlayer.new()
	voice.volume_db = 2.0
	add_child(voice)
	bark_voice = AudioStreamPlayer.new()
	bark_voice.volume_db = 2.0
	add_child(bark_voice)
	sting = AudioStreamPlayer.new()
	sting.volume_db = -3.0
	add_child(sting)
	_build_bark()
	_build_big()

func _build_bark() -> void:
	bark_card = PanelContainer.new()
	bark_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bark_card.add_theme_stylebox_override("panel", UI.style(Color(0.08, 0.11, 0.22, 0.95), 22, 4, Color("ffd21a"), 6))
	add_child(bark_card)
	bark_card.position = Vector2(-600, 118)
	bark_card.size = Vector2(560, 120)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bark_card.add_child(h)
	bark_por = TextureRect.new()
	bark_por.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bark_por.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bark_por.custom_minimum_size = Vector2(104, 104)
	h.add_child(bark_por)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	bark_name = UI.label(v, "", 26, Color("ffd21a"), HORIZONTAL_ALIGNMENT_LEFT, 6)
	bark_text = UI.label(v, "", 26, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 6)
	bark_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bark_text.custom_minimum_size = Vector2(400, 0)
	bark_card.visible = false

func _build_big() -> void:
	# full "angry boss zoom-in" card used for shift-end reactions
	big_card = Control.new()
	big_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	big_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(big_card)
	var fr := PanelContainer.new()
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fr.add_theme_stylebox_override("panel", UI.style(Color("ffffff"), 30, 8, Color("ff3b2f"), 14))
	big_card.add_child(fr)
	fr.name = "Frame"
	big_por = TextureRect.new()
	big_por.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	big_por.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	big_por.custom_minimum_size = Vector2(340, 340)
	big_por.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fr.add_child(big_por)
	big_text = UI.label(big_card, "", 46, Color("ffffff"), HORIZONTAL_ALIGNMENT_CENTER, 14)
	big_text.add_theme_color_override("font_outline_color", Color("8a1010"))
	big_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	big_text.custom_minimum_size = Vector2(900, 0)
	big_card.visible = false

func named(t: String) -> String:
	if not t.contains("{name}"):
		return t
	var n := "Rookie"
	if game and game.save:
		n = game.save.player_name()
	return t.replace("{name}", n)

func portrait(who: String) -> Texture2D:
	if _por_cache.has(who):
		return _por_cache[who]
	var c: Dictionary = StoryData.CAST.get(who, StoryData.CAST["player"])
	var t: Texture2D = load("res://story/portraits/%s.jpg" % String(c["portrait"]))
	_por_cache[who] = t
	return t

func _voice_stream(id: String) -> AudioStream:
	var p := "res://story/voice/%s.ogg" % id
	if not ResourceLoader.exists(p):
		return null
	return load(p)

func play_sting(n: String) -> void:
	if game and game.sfx.muted:
		return
	var p := "res://story/sfx/%s.ogg" % n
	if ResourceLoader.exists(p):
		sting.stream = load(p)
		sting.play()

func is_active() -> bool:
	return active

# ---------------------------------------------------------------- scenes
func play(id: String, done: Callable = Callable()) -> bool:
	if not StoryData.SCENES.has(id):
		if done.is_valid():
			done.call()
		return false
	var s: Dictionary = StoryData.SCENES[id]
	scene_id = id
	lines = s["lines"]
	idx = -1
	on_done = done
	active = true
	root.visible = true
	box.visible = false
	name_plate.visible = false
	por_frame.visible = false
	tap_lbl.visible = false
	var act := String(s.get("act", ""))
	if act != "":
		act_lbl.text = act
		act_lbl.visible = true
		act_lbl.scale = Vector2(2.2, 2.2)
		act_lbl.modulate.a = 0.0
		var tw := act_lbl.create_tween()
		tw.set_parallel(true)
		tw.tween_property(act_lbl, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(act_lbl, "modulate:a", 1.0, 0.2)
		play_sting("sting_drama")
		act_wait = 0.45
	else:
		act_lbl.visible = false
		act_wait = 0.0
		_next()
	return true

func _next() -> void:
	idx += 1
	voice.stop()
	if idx >= lines.size():
		_finish()
		return
	act_lbl.visible = false
	var ln: Dictionary = lines[idx]
	var who := String(ln["who"])
	var c: Dictionary = StoryData.CAST[who]
	var col := Color(String(c["color"]))
	box.visible = true
	name_plate.visible = true
	por_frame.visible = true
	tap_lbl.visible = false
	text_lbl.text = named(String(ln["text"]))
	text_lbl.visible_characters = 0
	text_lbl.add_theme_color_override("font_color", Color("cfe0ff") if String(ln["mood"]) == "whisper" else Color.WHITE)
	shown = 0.0
	typing = true
	name_lbl.text = named(String(c["name"]))
	name_plate.add_theme_stylebox_override("panel", UI.style(col.darkened(0.25), 16, 4, Color(1, 1, 1, 0.9), 4))
	por_tex.texture = portrait(who)
	por_frame.add_theme_stylebox_override("panel", UI.style(col, 26, 6, Color("1d2a44"), 10))
	var vw := root.size.x if root.size.x > 10.0 else 1280.0
	var vh := root.size.y if root.size.y > 10.0 else 720.0
	var right := who == "player"
	var px := vw - 60.0 - 312.0 if right else 60.0
	por_frame.size = Vector2(312, 312)
	por_frame.pivot_offset = Vector2(156, 312)
	por_frame.position = Vector2(px, vh - 214.0 - 300.0)
	name_plate.size = Vector2(0, 0)
	name_plate.reset_size()
	var nx := vw - 60.0 - 340.0 - name_plate.size.x if right else 60.0 + 340.0
	name_plate.position = Vector2(nx, vh - 214.0 - 30.0)
	# slide / pop in when speaker changes
	var prev := String(lines[idx - 1]["who"]) if idx > 0 else ""
	por_frame.scale = Vector2.ONE
	if prev != who:
		por_frame.modulate.a = 0.0
		por_frame.position.x += 80.0 if right else -80.0
		var tw := por_frame.create_tween()
		tw.set_parallel(true)
		tw.tween_property(por_frame, "modulate:a", 1.0, 0.18)
		tw.tween_property(por_frame, "position:x", px, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var mood := String(ln["mood"])
	match mood:
		"angry":
			_angry_fx(Vector2(px + (-40.0 if right else 300.0), vh - 214.0 - 330.0))
		"sting":
			play_sting("sting_drama")
			_bang(Vector2(px + (-40.0 if right else 300.0), vh - 214.0 - 330.0), Color("ffd21a"))
		"reveal":
			play_sting("sting_reveal")
			flash.color = Color(1, 1, 1, 0.9)
			if game:
				game.add_shake(0.5)
	var st := _voice_stream(String(ln["voice"]))
	if st and game and not game.sfx.muted:
		voice.stream = st
		voice.play()

func _angry_fx(bang_pos: Vector2) -> void:
	play_sting("sting_angry")
	flash.color = Color(1, 0.15, 0.1, 0.45)
	shake_t = 0.55
	var tw := por_frame.create_tween()
	tw.tween_property(por_frame, "scale", Vector2(1.32, 1.32), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(por_frame, "scale", Vector2(1.15, 1.15), 0.25)
	_bang(bang_pos, Color("ff3b2f"))
	if game:
		game.add_shake(0.55)
		game.haptic(90)

func _bang(p: Vector2, col: Color) -> void:
	bang.visible = true
	bang.add_theme_color_override("font_color", col)
	bang.position = p
	bang.scale = Vector2(0.2, 0.2)
	bang.modulate.a = 1.0
	bang.rotation = randf_range(-0.25, 0.25)
	var tw := bang.create_tween()
	tw.tween_property(bang, "scale", Vector2(1.2, 1.2), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.6)
	tw.tween_property(bang, "modulate:a", 0.0, 0.3)

func advance() -> void:
	if not active:
		return
	if act_wait > 0.0:
		act_wait = 0.0
		_next()
		return
	if typing:
		typing = false
		text_lbl.visible_characters = -1
		tap_lbl.visible = true
		return
	_next()

func skip() -> void:
	if not active:
		return
	voice.stop()
	_finish()

func _finish() -> void:
	active = false
	root.visible = false
	voice.stop()
	bang.visible = false
	var id := scene_id
	var cb := on_done
	on_done = Callable()
	scene_done.emit(id)
	if cb.is_valid():
		cb.call()

func _on_input(e: InputEvent) -> void:
	var pressed := false
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		pressed = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	elif e is InputEventScreenTouch:
		pressed = (e as InputEventScreenTouch).pressed
	if pressed:
		root.accept_event()
		advance()

func _process(delta: float) -> void:
	_t += delta
	flash.color.a = maxf(0.0, flash.color.a - delta * 1.6)
	if active:
		if act_wait > 0.0:
			act_wait -= delta
			if act_wait <= 0.0:
				_next()
		if typing:
			shown += delta * CPS
			var n := text_lbl.text.length()
			text_lbl.visible_characters = mini(int(shown), n)
			if int(shown) >= n:
				typing = false
				tap_lbl.visible = true
		tap_lbl.modulate.a = 0.55 + 0.45 * sin(_t * 6.0)
		if shake_t > 0.0:
			shake_t -= delta
			root.position = Vector2(randf_range(-9, 9), randf_range(-7, 7)) * (shake_t / 0.55)
		else:
			root.position = Vector2.ZERO
	if bark_t > 0.0:
		bark_t -= delta
		if bark_t <= 0.0:
			var tw := bark_card.create_tween()
			tw.tween_property(bark_card, "position:x", -620.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			tw.tween_callback(func() -> void: bark_card.visible = false)
	if big_t > 0.0:
		big_t -= delta
		var fr := big_card.get_node("Frame") as Control
		if big_t > 1.6:
			fr.position += Vector2(randf_range(-6, 6), randf_range(-6, 6))
		if big_t <= 0.0:
			var tw2 := big_card.create_tween()
			tw2.tween_property(big_card, "modulate:a", 0.0, 0.25)
			tw2.tween_callback(func() -> void: big_card.visible = false)

# ---------------------------------------------------------------- barks
func bark(id: String, dur := 2.8, text_override := "") -> void:
	if not StoryData.BARKS.has(id):
		return
	var b: Dictionary = StoryData.BARKS[id]
	var who := String(b["who"])
	var c: Dictionary = StoryData.CAST[who]
	bark_por.texture = portrait(who)
	bark_name.text = named(String(c["name"]))
	bark_name.add_theme_color_override("font_color", Color(String(c["color"])))
	bark_text.text = named(text_override if text_override != "" else String(b["text"]))
	bark_card.add_theme_stylebox_override("panel", UI.style(Color(0.08, 0.11, 0.22, 0.95), 22, 4, Color(String(c["color"])), 6))
	bark_card.visible = true
	bark_card.reset_size()
	bark_card.position = Vector2(-620, 118)
	var tw := bark_card.create_tween()
	tw.tween_property(bark_card, "position:x", 16.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	bark_t = dur
	var st := _voice_stream(String(b["voice"]))
	if st and game and not game.sfx.muted:
		bark_voice.stream = st
		bark_voice.play()

# big zoom-in reaction (boss yelling / praising) shown over the results
func big_reaction(id: String, angry: bool, dur := 2.6) -> void:
	if not StoryData.BARKS.has(id):
		return
	var b: Dictionary = StoryData.BARKS[id]
	var who := String(b["who"])
	var vw := big_card.size.x if big_card.size.x > 10.0 else 1280.0
	big_por.texture = portrait(who)
	var fr := big_card.get_node("Frame") as PanelContainer
	fr.add_theme_stylebox_override("panel", UI.style(Color("ffffff"), 30, 8, Color("ff3b2f") if angry else Color("33b249"), 14))
	fr.size = Vector2(352, 352)
	fr.pivot_offset = Vector2(176, 176)
	fr.position = Vector2(vw * 0.5 - 176.0, 90)
	big_text.text = named(String(b["text"]))
	big_text.add_theme_color_override("font_outline_color", Color("8a1010") if angry else Color("1d6b2a"))
	big_text.custom_minimum_size = Vector2(900, 0)
	big_text.position = Vector2(vw * 0.5 - 450.0, 470)
	big_text.size = Vector2(900, 0)
	big_text.reset_size()
	big_card.visible = true
	big_card.modulate.a = 1.0
	fr.scale = Vector2(0.3, 0.3)
	var tw := fr.create_tween()
	tw.tween_property(fr, "scale", Vector2(1.25, 1.25), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(fr, "scale", Vector2(1.0, 1.0), 0.3)
	big_t = dur
	if angry:
		play_sting("sting_angry")
		flash.color = Color(1, 0.15, 0.1, 0.5)
		if game:
			game.add_shake(0.7)
			game.haptic(120)
	else:
		play_sting("sting_win")
	var st := _voice_stream(String(b["voice"]))
	if st and game and not game.sfx.muted:
		bark_voice.stream = st
		bark_voice.play()

func hide_bark() -> void:
	bark_t = 0.0
	bark_card.visible = false
	if bark_voice.playing:
		bark_voice.stop()

func hide_reaction() -> void:
	big_t = 0.0
	big_card.visible = false
