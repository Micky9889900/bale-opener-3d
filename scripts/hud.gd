class_name Hud
extends CanvasLayer

class StarRow extends Control:
	var count := 3
	var filled := 0
	var star_size := 22.0
	func _draw() -> void:
		var gap := star_size * 2.4
		var w := gap * (count - 1)
		for i in count:
			var c := Vector2(size.x * 0.5 - w * 0.5 + i * gap, size.y * 0.5)
			var pts := PackedVector2Array()
			for k in 10:
				var a := -PI / 2 + k * PI / 5
				var r := star_size if k % 2 == 0 else star_size * 0.45
				pts.append(c + Vector2(cos(a), sin(a)) * r)
			var sh := PackedVector2Array()
			for p in pts:
				sh.append(p + Vector2(0, 3))
			draw_colored_polygon(sh, Color(0, 0, 0, 0.35))
			draw_colored_polygon(pts, Color("ffd21a") if i < filled else Color("3b4252"))
			var outline := pts.duplicate()
			outline.append(pts[0])
			draw_polyline(outline, Color("fff6c8") if i < filled else Color(1, 1, 1, 0.35), 2.0, true)

class QuotaBar extends Control:
	var frac := 0.0
	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.1, 0.22, 0.8)
		sb.set_corner_radius_all(int(size.y * 0.5))
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var w := size.x * clampf(frac / 1.4, 0.0, 1.0)
		if w > 4.0:
			var fb := StyleBoxFlat.new()
			fb.bg_color = Color("4cd964") if frac >= 1.0 else Color("8be04e").lerp(Color("ffd21a"), 1.0 - frac)
			fb.set_corner_radius_all(int(size.y * 0.5))
			draw_style_box(fb, Rect2(Vector2.ZERO, Vector2(w, size.y)))
			draw_rect(Rect2(Vector2(6, 3), Vector2(maxf(0.0, w - 12), size.y * 0.3)), Color(1, 1, 1, 0.25))
		for m in [1.0, 1.2, 1.4]:
			var x: float = size.x * float(m) / 1.4
			draw_line(Vector2(x - 1, 0), Vector2(x - 1, size.y), Color(1, 1, 1, 0.8), 2.0)

class FlowGauge extends Control:
	var value := 0.0
	var band := Vector2(450, 950)
	var vmax := 1500.0
	var font: Font
	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.2, 0.42, 0.9)
		sb.border_color = Color.WHITE
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(14)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var bar := Rect2(16, 34, size.x - 32, size.y - 72)
		draw_rect(bar, Color(0.02, 0.05, 0.12))
		var y1 := bar.end.y - bar.size.y * band.y / vmax
		var y0 := bar.end.y - bar.size.y * band.x / vmax
		draw_rect(Rect2(bar.position.x, bar.position.y, bar.size.x, y1 - bar.position.y), Color(0.9, 0.25, 0.2, 0.35))
		draw_rect(Rect2(bar.position.x, y1, bar.size.x, y0 - y1), Color(0.3, 0.9, 0.4, 0.45))
		var v := clampf(value / vmax, 0.0, 1.0)
		var fill_col := Color("4cd964")
		if value > band.y:
			fill_col = Color("ff4d3d")
		elif value < band.x:
			fill_col = Color("ffc21a")
		draw_rect(Rect2(bar.position.x + 4, bar.end.y - bar.size.y * v, bar.size.x - 8, bar.size.y * v), fill_col)
		draw_line(Vector2(bar.position.x - 4, y1), Vector2(bar.end.x + 4, y1), Color.WHITE, 2.0)
		draw_line(Vector2(bar.position.x - 4, y0), Vector2(bar.end.x + 4, y0), Color.WHITE, 2.0)
		if font:
			draw_string(font, Vector2(0, 24), "FLOW", HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color("ffe14a"))
			var st := "OK"
			if value > band.y:
				st = "HIGH"
			elif value < band.x:
				st = "LOW"
			draw_string(font, Vector2(0, size.y - 22), str(int(value)), HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color.WHITE)
			draw_string(font, Vector2(0, size.y - 6), st, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, fill_col)

class SlotStrip extends Control:
	var opener: Opener
	var font: Font
	signal tapped(i: int)
	var touch_mode := false
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		touch_mode = DisplayServer.is_touchscreen_available()
	func _process(_d: float) -> void:
		queue_redraw()
	func _input(e: InputEvent) -> void:
		if not is_visible_in_tree() or opener == null:
			return
		var p := Vector2(-1, -1)
		if e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed:
			p = (e as InputEventScreenTouch).position
		elif not touch_mode and e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			p = (e as InputEventMouseButton).position
		else:
			return
		var r := get_global_rect()
		if r.has_point(p):
			var w := size.x / float(opener.n)
			var i := int((p.x - r.position.x) / w)
			tapped.emit(clampi(i, 0, opener.n - 1))
	func _draw() -> void:
		if opener == null:
			return
		var w := size.x / float(opener.n)
		var tu := opener.index_under()
		for i in opener.n:
			var rr := Rect2(i * w + 3, 4, w - 6, size.y - 8)
			var sb := StyleBoxFlat.new()
			sb.set_corner_radius_all(8)
			sb.set_border_width_all(2)
			sb.border_color = Color(1, 1, 1, 0.8)
			var b: Bale = opener.slot_bales[i]
			var label := "+"
			var tc := Color(0.6, 1.0, 0.65)
			if b == null:
				sb.bg_color = Color(0.05, 0.12, 0.25, 0.85)
			elif b.state == Bale.WRAPPED:
				sb.bg_color = Color("dfe8f5")
				label = "CUT"
				tc = Color("2a62d6")
			else:
				sb.bg_color = Color(0.12, 0.2, 0.35, 0.9)
				label = str(int(b.kg))
				tc = Color.WHITE
			if b != null and b.has_metal:
				sb.border_color = Color("ff3b30")
				sb.set_border_width_all(4)
			draw_style_box(sb, rr)
			if b != null and b.state == Bale.OPEN:
				var fr := b.kg / Bale.KG_MAX
				draw_rect(Rect2(rr.position.x + 4, rr.end.y - 4 - (rr.size.y - 8) * fr, rr.size.x - 8, (rr.size.y - 8) * fr), Color(0.95, 0.94, 0.9, 0.85))
				tc = Color("1d3f86")
			elif b != null:
				draw_rect(Rect2(rr.get_center().x - 3, rr.position.y + 2, 6, rr.size.y - 4), Color("2a62d6", 0.6))
			if font:
				draw_string_outline(font, Vector2(rr.position.x, rr.get_center().y + 7), label, HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, 18, 4, Color(1, 1, 1, 0.6) if b != null else Color(0, 0, 0, 0.4))
				draw_string(font, Vector2(rr.position.x, rr.get_center().y + 7), label, HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, 18, tc)
			if i == tu:
				var cx := rr.get_center().x
				draw_colored_polygon(PackedVector2Array([Vector2(cx, rr.position.y + 6), Vector2(cx - 9, rr.position.y - 8), Vector2(cx + 9, rr.position.y - 8)]), Color("f27a12"))

var game: Node
var font: Font
var root: Control
var play_ui: Control
var joy: Joystick
var b_up: TButton
var b_down: TButton
var b_cut: TButton
var b_start: TButton
var b_speed: TButton
var b_metal: TButton
var b_pause: TButton
var strip: SlotStrip
var gauge: FlowGauge
var cut: CutGame
var time_lbl: Label
var quota_lbl: Label
var quota_bar: QuotaBar
var quota_stars: StarRow
var shift_lbl: Label
var goal_lbl: Label
var toast_lbl: Label
var toast_t := 0.0
var flash: ColorRect
var menu: Control
var howto: Control
var pause_ui: Control
var results: Control
var level_box: HBoxContainer
var mode_coop: Button
var mode_solo: Button
var sound_btn: Button
var res_title: Label
var res_stars: StarRow
var res_text: Label
var res_next: Button
var hold_t := 0.0
var p1_lbl: Label
var p2_lbl: Label

func build(g: Node) -> void:
	game = g
	font = load("res://fonts/LilitaOne-Regular.ttf") as Font
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var th := Theme.new()
	th.default_font = font
	th.default_font_size = 22
	root.theme = th
	_build_play()
	_build_menu()
	_build_howto()
	_build_pause()
	_build_results()
	flash = ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(1, 0.1, 0.05, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash)

func _style(col: Color, radius := 18, border := 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = Color(1, 1, 1, 0.95)
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(radius)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 4)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _label(parent: Node, text: String, fsize: int, col := Color.WHITE, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", maxi(4, fsize / 5))
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.1, 0.25, 0.9))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _button(parent: Node, text: String, col: Color, cb: Callable, fsize := 26, minsize := Vector2(220, 64)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = minsize
	b.add_theme_font_size_override("font_size", fsize)
	b.add_theme_stylebox_override("normal", _style(col))
	b.add_theme_stylebox_override("hover", _style(col.lightened(0.1)))
	b.add_theme_stylebox_override("pressed", _style(col.darkened(0.2)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled", _style(Color("5b6270")))
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.4))
	b.add_theme_constant_override("outline_size", 6)
	b.pressed.connect(func() -> void:
		game.sfx.play("click")
		cb.call())
	parent.add_child(b)
	return b

func _place(c: Control, anchor: int, pos: Vector2, sz: Vector2) -> void:
	c.set_anchors_preset(anchor)
	c.position = Vector2.ZERO
	var ax := 0.0
	var ay := 0.0
	if anchor in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_RIGHT]:
		ax = 1.0
	if anchor in [Control.PRESET_CENTER_TOP, Control.PRESET_CENTER, Control.PRESET_CENTER_BOTTOM]:
		ax = 0.5
	if anchor in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_BOTTOM]:
		ay = 1.0
	if anchor in [Control.PRESET_CENTER_LEFT, Control.PRESET_CENTER, Control.PRESET_CENTER_RIGHT]:
		ay = 0.5
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = pos.x
	c.offset_top = pos.y
	c.offset_right = pos.x + sz.x
	c.offset_bottom = pos.y + sz.y

func _tb(parent: Control, text: String, icon: String, col: Color, anchor: int, pos: Vector2, sz: Vector2) -> TButton:
	var b := TButton.new()
	b.text = text
	b.icon = icon
	b.color = col
	parent.add_child(b)
	_place(b, anchor, pos, sz)
	return b

func _build_play() -> void:
	play_ui = Control.new()
	play_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	play_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(play_ui)
	# top bar
	var tp := Panel.new()
	tp.add_theme_stylebox_override("panel", _style(Color("1d4fa8")))
	play_ui.add_child(tp)
	_place(tp, Control.PRESET_CENTER_TOP, Vector2(-430, 10), Vector2(190, 72))
	var t1 := _label(tp, "SHIFT TIME", 15, Color("cfe0ff"))
	t1.position = Vector2(0, 6)
	t1.size = Vector2(190, 20)
	time_lbl = _label(tp, "03:00", 32)
	time_lbl.position = Vector2(0, 24)
	time_lbl.size = Vector2(190, 42)
	var qp := Panel.new()
	qp.add_theme_stylebox_override("panel", _style(Color("1d4fa8")))
	play_ui.add_child(qp)
	_place(qp, Control.PRESET_CENTER_TOP, Vector2(-230, 10), Vector2(460, 72))
	var q1 := _label(qp, "FIBRE QUOTA", 15, Color("cfe0ff"), HORIZONTAL_ALIGNMENT_LEFT)
	q1.position = Vector2(18, 4)
	q1.size = Vector2(200, 20)
	quota_bar = QuotaBar.new()
	quota_bar.position = Vector2(18, 28)
	quota_bar.size = Vector2(330, 18)
	qp.add_child(quota_bar)
	quota_lbl = _label(qp, "0%", 26, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	quota_lbl.position = Vector2(340, 16)
	quota_lbl.size = Vector2(104, 40)
	quota_stars = StarRow.new()
	quota_stars.star_size = 9.0
	quota_stars.position = Vector2(220, 50)
	quota_stars.size = Vector2(100, 20)
	quota_stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qp.add_child(quota_stars)
	var sp := Panel.new()
	sp.add_theme_stylebox_override("panel", _style(Color("1d4fa8")))
	play_ui.add_child(sp)
	_place(sp, Control.PRESET_CENTER_TOP, Vector2(240, 10), Vector2(200, 72))
	shift_lbl = _label(sp, "SHIFT 1", 24)
	shift_lbl.position = Vector2(0, 4)
	shift_lbl.size = Vector2(200, 34)
	goal_lbl = _label(sp, "Goal: 450 kg", 16, Color("cfe0ff"))
	goal_lbl.position = Vector2(0, 38)
	goal_lbl.size = Vector2(200, 26)
	b_pause = _tb(play_ui, "", "pause", Color("1d4fa8"), Control.PRESET_TOP_RIGHT, Vector2(-84, 12), Vector2(68, 68))
	b_pause.pressed.connect(func() -> void: game.pause_game())
	toast_lbl = _label(play_ui, "", 26, Color("fff6c8"))
	_place(toast_lbl, Control.PRESET_CENTER_TOP, Vector2(-450, 96), Vector2(900, 44))
	toast_lbl.add_theme_constant_override("outline_size", 9)
	# left: forklift
	p1_lbl = _label(play_ui, "PLAYER 1 - FORKLIFT", 16, Color("ffe14a"), HORIZONTAL_ALIGNMENT_LEFT)
	_place(p1_lbl, Control.PRESET_BOTTOM_LEFT, Vector2(30, -262), Vector2(300, 24))
	joy = Joystick.new()
	play_ui.add_child(joy)
	_place(joy, Control.PRESET_BOTTOM_LEFT, Vector2(40, -228), Vector2(196, 196))
	b_up = _tb(play_ui, "LIFT UP", "up", Color("2f6fd6"), Control.PRESET_BOTTOM_LEFT, Vector2(262, -206), Vector2(160, 84))
	b_down = _tb(play_ui, "LIFT DOWN", "down", Color("2f6fd6"), Control.PRESET_BOTTOM_LEFT, Vector2(262, -110), Vector2(160, 84))
	# right: operator
	p2_lbl = _label(play_ui, "PLAYER 2 - OPENER OPERATOR", 16, Color("ffe14a"), HORIZONTAL_ALIGNMENT_RIGHT)
	_place(p2_lbl, Control.PRESET_BOTTOM_RIGHT, Vector2(-540, -262), Vector2(440, 24))
	strip = SlotStrip.new()
	strip.font = font
	play_ui.add_child(strip)
	_place(strip, Control.PRESET_BOTTOM_RIGHT, Vector2(-440, -234), Vector2(330, 54))
	strip.tapped.connect(func(i: int) -> void: game.open_cut_for_slot(i))
	b_cut = _tb(play_ui, "CUT STRAPS", "scissors", Color("2f6fd6"), Control.PRESET_BOTTOM_RIGHT, Vector2(-440, -170), Vector2(134, 150))
	b_cut.pressed.connect(func() -> void: game.open_cut_for_slot(-1))
	b_start = _tb(play_ui, "START", "play", Color("33b249"), Control.PRESET_BOTTOM_RIGHT, Vector2(-296, -170), Vector2(134, 150))
	b_start.pressed.connect(func() -> void: game.on_start_pressed())
	b_speed = _tb(play_ui, "SPEED\n1.0x", "gauge", Color("2f6fd6"), Control.PRESET_BOTTOM_RIGHT, Vector2(-152, -170), Vector2(134, 150))
	b_speed.pressed.connect(func() -> void: game.cycle_speed())
	gauge = FlowGauge.new()
	gauge.font = font
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_ui.add_child(gauge)
	_place(gauge, Control.PRESET_BOTTOM_RIGHT, Vector2(-98, -500), Vector2(80, 256))
	b_metal = _tb(play_ui, "REMOVE METAL!", "warn", Color("d83a2e"), Control.PRESET_BOTTOM_RIGHT, Vector2(-440, -366), Vector2(330, 110))
	b_metal.pulse = true
	b_metal.font_size = 24
	b_metal.visible = false
	b_metal.pressed.connect(func() -> void: game.remove_metal())
	cut = CutGame.new()
	cut.sfx = game.sfx
	play_ui.add_child(cut)
	_place(cut, Control.PRESET_BOTTOM_RIGHT, Vector2(-560, -580), Vector2(450, 340))
	cut.visible = false
	cut.done.connect(func(b: Bale) -> void: game.bale_unwrapped(b))

func _overlay_bg(parent: Control, alpha := 0.45) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.08, 0.2, alpha)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(bg)
	return bg

func _build_menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(menu)
	var bg := _overlay_bg(menu, 0.18)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := _label(menu, "BALE OPENER 3D", 84, Color.WHITE)
	_place(title, Control.PRESET_CENTER_TOP, Vector2(-600, 18), Vector2(1200, 100))
	title.add_theme_constant_override("outline_size", 22)
	title.add_theme_color_override("font_outline_color", Color("1d3f86"))
	title.add_theme_constant_override("shadow_offset_y", 6)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.4))
	var sub := _label(menu, "MILL SIM  -  STEP 1: BALE OPENING", 28, Color("ffe14a"))
	_place(sub, Control.PRESET_CENTER_TOP, Vector2(-500, 112), Vector2(1000, 40))
	var mode := HBoxContainer.new()
	mode.add_theme_constant_override("separation", 16)
	mode.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.add_child(mode)
	_place(mode, Control.PRESET_CENTER, Vector2(-380, -30), Vector2(760, 70))
	mode_coop = _button(mode, "CO-OP  (2 PLAYERS)", Color("2f6fd6"), func() -> void: game.set_solo(false), 26, Vector2(360, 66))
	mode_solo = _button(mode, "SOLO  (1 PLAYER)", Color("2f6fd6"), func() -> void: game.set_solo(true), 26, Vector2(360, 66))
	var pick := _label(menu, "CHOOSE YOUR SHIFT", 24, Color.WHITE)
	_place(pick, Control.PRESET_CENTER, Vector2(-300, 50), Vector2(600, 34))
	level_box = HBoxContainer.new()
	level_box.add_theme_constant_override("separation", 14)
	level_box.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.add_child(level_box)
	_place(level_box, Control.PRESET_CENTER, Vector2(-560, 92), Vector2(1120, 150))
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 16)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.add_child(bottom)
	_place(bottom, Control.PRESET_CENTER_BOTTOM, Vector2(-400, -86), Vector2(800, 64))
	_button(bottom, "HOW TO PLAY", Color("f27a12"), func() -> void: show_howto(true), 24, Vector2(260, 60))
	sound_btn = _button(bottom, "SOUND: ON", Color("5b6b85"), func() -> void: game.toggle_sound(), 24, Vector2(230, 60))
	var credit := _label(menu, "FrostCore Games", 16, Color(1, 1, 1, 0.8))
	_place(credit, Control.PRESET_BOTTOM_RIGHT, Vector2(-240, -34), Vector2(220, 24))

func refresh_menu(stars: Array, unlocked: int, solo: bool, sound_on: bool) -> void:
	for c in level_box.get_children():
		c.queue_free()
	var nlev: int = game.LEVELS.size()
	for i in nlev:
		var cfg: Dictionary = game.LEVELS[i]
		var locked := i >= unlocked
		var col := Color("1d4fa8") if not locked else Color("4a5263")
		var b := Button.new()
		b.custom_minimum_size = Vector2(206, 146)
		b.add_theme_stylebox_override("normal", _style(col))
		b.add_theme_stylebox_override("hover", _style(col.lightened(0.1)))
		b.add_theme_stylebox_override("pressed", _style(col.darkened(0.2)))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("disabled", _style(col))
		b.disabled = locked
		level_box.add_child(b)
		var n := _label(b, "SHIFT %d" % (i + 1), 28)
		n.position = Vector2(0, 8)
		n.size = Vector2(206, 34)
		var nm := _label(b, String(cfg["name"]) if not locked else "LOCKED", 19, Color("cfe0ff") if not locked else Color(1, 1, 1, 0.6))
		nm.position = Vector2(0, 42)
		nm.size = Vector2(206, 26)
		var gl := _label(b, "%d kg  -  %d slots" % [int(cfg["quota"]), int(cfg["slots"])], 15, Color(1, 1, 1, 0.85))
		gl.position = Vector2(0, 68)
		gl.size = Vector2(206, 22)
		var sr := StarRow.new()
		sr.star_size = 13.0
		sr.filled = int(stars[i])
		sr.position = Vector2(0, 96)
		sr.size = Vector2(206, 36)
		sr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(sr)
		var idx: int = i
		b.pressed.connect(func() -> void:
			game.sfx.play("click")
			game.start_level(idx))
	mode_coop.add_theme_stylebox_override("normal", _style(Color("33b249") if not solo else Color("2f6fd6")))
	mode_solo.add_theme_stylebox_override("normal", _style(Color("33b249") if solo else Color("2f6fd6")))
	sound_btn.text = "SOUND: ON" if sound_on else "SOUND: OFF"

func _build_howto() -> void:
	howto = Control.new()
	howto.set_anchors_preset(Control.PRESET_FULL_RECT)
	howto.visible = false
	root.add_child(howto)
	_overlay_bg(howto, 0.6)
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _style(Color("173f8a"), 24))
	howto.add_child(p)
	_place(p, Control.PRESET_CENTER, Vector2(-560, -310), Vector2(1120, 620))
	var t := _label(p, "HOW TO PLAY", 44, Color("ffe14a"))
	t.position = Vector2(0, 14)
	t.size = Vector2(1120, 56)
	var l1 := _label(p, "PLAYER 1  -  FORKLIFT  (left side)\n\n- Joystick: drive. Pull back to reverse.\n- LIFT UP / DOWN: raise and lower the forks.\n- Drive the forks into a bale from the TRUCK\n  or the STOCK to pick it up, then lift it.\n- Truck bales sit high: lift the forks to bed height.\n- Drop bales on the GREEN slots of the opener\n  by lowering the forks all the way.\n- Keep forks LOW when driving fast or the bale falls!\n- Never drive into the yellow OPERATOR ZONE.", 19, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	l1.position = Vector2(36, 80)
	l1.size = Vector2(520, 440)
	l1.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var l2 := _label(p, "PLAYER 2  -  OPENER OPERATOR  (right side)\n\n- CUT STRAPS: swipe across the 3 straps,\n  then swipe up to pull off the wrap.\n- START: run the take-off tower. It plucks fibre\n  from opened bales and blows it to the blowroom.\n- SPEED: faster = more fibre, but keep the FLOW\n  meter in the GREEN band. Too high = jams.\n- JAM: hold RESET to clear it.\n- METAL in a bale: tap REMOVE METAL before the\n  tower reaches it, or sparks and a jam!", 19, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	l2.position = Vector2(576, 80)
	l2.size = Vector2(520, 440)
	l2.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var l3 := _label(p, "Reach the fibre QUOTA before the shift ends.  100% = 1 star,  120% = 2,  140% = 3.\nSOLO: one player does both jobs, the tower speed runs on AUTO and events are rarer.", 17, Color("cfe0ff"))
	l3.position = Vector2(0, 498)
	l3.size = Vector2(1120, 50)
	var close := _button(p, "GOT IT!", Color("33b249"), func() -> void: show_howto(false), 26, Vector2(220, 56))
	close.position = Vector2(450, 552)

func show_howto(on: bool) -> void:
	howto.visible = on
	if not on:
		game.howto_closed()

func _build_pause() -> void:
	pause_ui = Control.new()
	pause_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_ui.visible = false
	root.add_child(pause_ui)
	_overlay_bg(pause_ui, 0.55)
	var t := _label(pause_ui, "PAUSED", 64, Color.WHITE)
	_place(t, Control.PRESET_CENTER, Vector2(-300, -230), Vector2(600, 80))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	pause_ui.add_child(v)
	_place(v, Control.PRESET_CENTER, Vector2(-150, -130), Vector2(300, 320))
	_button(v, "RESUME", Color("33b249"), func() -> void: game.resume_game(), 28, Vector2(300, 66))
	_button(v, "HOW TO PLAY", Color("f27a12"), func() -> void: show_howto(true), 26, Vector2(300, 62))
	_button(v, "RESTART SHIFT", Color("2f6fd6"), func() -> void: game.restart_level(), 26, Vector2(300, 62))
	_button(v, "MAIN MENU", Color("5b6b85"), func() -> void: game.goto_menu(), 26, Vector2(300, 62))

func _build_results() -> void:
	results = Control.new()
	results.set_anchors_preset(Control.PRESET_FULL_RECT)
	results.visible = false
	root.add_child(results)
	_overlay_bg(results, 0.5)
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _style(Color("173f8a"), 26))
	results.add_child(p)
	_place(p, Control.PRESET_CENTER, Vector2(-380, -300), Vector2(760, 600))
	res_title = _label(p, "SHIFT COMPLETE!", 52, Color("ffe14a"))
	res_title.position = Vector2(0, 18)
	res_title.size = Vector2(760, 70)
	res_stars = StarRow.new()
	res_stars.star_size = 40.0
	res_stars.position = Vector2(0, 92)
	res_stars.size = Vector2(760, 100)
	res_stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(res_stars)
	res_text = _label(p, "", 24, Color.WHITE)
	res_text.position = Vector2(40, 200)
	res_text.size = Vector2(680, 270)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(h)
	h.position = Vector2(30, 500)
	h.size = Vector2(700, 70)
	_button(h, "MENU", Color("5b6b85"), func() -> void: game.goto_menu(), 26, Vector2(200, 66))
	_button(h, "RETRY", Color("2f6fd6"), func() -> void: game.restart_level(), 26, Vector2(200, 66))
	res_next = _button(h, "NEXT SHIFT", Color("33b249"), func() -> void: game.next_level(), 26, Vector2(240, 66))

func show_results(passed: bool, stars: int, text: String, has_next: bool) -> void:
	results.visible = true
	res_title.text = "SHIFT COMPLETE!" if passed else "QUOTA MISSED"
	res_title.add_theme_color_override("font_color", Color("ffe14a") if passed else Color("ff8a7a"))
	res_stars.filled = 0
	res_stars.queue_redraw()
	res_text.text = text
	res_next.visible = passed and has_next
	for i in stars:
		var tw := create_tween()
		tw.tween_interval(0.45 + i * 0.4)
		tw.tween_callback(func() -> void:
			res_stars.filled = i + 1
			res_stars.queue_redraw()
			game.sfx.play("star", 1.0 + i * 0.12))

func set_mode(state: String) -> void:
	menu.visible = state == "menu"
	play_ui.visible = state == "play" or state == "pause" or state == "results"
	pause_ui.visible = state == "pause"
	results.visible = state == "results" and results.visible
	if state != "results":
		results.visible = false

func toast(msg: String, dur := 2.8) -> void:
	toast_lbl.text = msg
	toast_t = dur
	toast_lbl.modulate.a = 1.0
	toast_lbl.scale = Vector2.ONE

func flash_red() -> void:
	flash.color.a = 0.35

func update_play(delta: float) -> void:
	toast_t -= delta
	toast_lbl.modulate.a = clampf(toast_t / 0.4, 0.0, 1.0)
	flash.color.a = maxf(0.0, flash.color.a - delta * 0.8)
	var op: Opener = game.opener
	var cfg: Dictionary = game.cfg
	var tl := maxf(0.0, game.time_left)
	time_lbl.text = "%02d:%02d" % [int(tl) / 60, int(tl) % 60]
	time_lbl.add_theme_color_override("font_color", Color("ff6a5a") if tl < 30.0 and fmod(tl, 1.0) < 0.5 else Color.WHITE)
	var frac: float = game.kg / float(cfg["quota"])
	quota_bar.frac = frac
	quota_bar.queue_redraw()
	quota_lbl.text = "%d%%" % int(frac * 100.0)
	var qs := 0
	if frac >= 1.0:
		qs = 1
	if frac >= 1.2:
		qs = 2
	if frac >= 1.4:
		qs = 3
	if quota_stars.filled != qs:
		quota_stars.filled = qs
		quota_stars.queue_redraw()
	shift_lbl.text = "SHIFT %d" % (game.level + 1)
	goal_lbl.text = "Goal: %d kg   %d kg" % [int(cfg["quota"]), int(game.kg)]
	gauge.value = op.flow
	gauge.band = Vector2(float(cfg["band"][0]), float(cfg["band"][1]))
	gauge.queue_redraw()
	strip.opener = op
	b_cut.enabled = game.first_wrapped_slot() >= 0
	b_cut.pulse = b_cut.enabled and not cut.visible
	if op.jammed:
		b_start.text = "HOLD\nRESET"
		b_start.icon = "reset"
		b_start.color = Color("d83a2e")
		b_start.pulse = true
		if b_start.held:
			hold_t += delta
			b_start.progress = hold_t / 1.0
			if hold_t >= 1.0:
				hold_t = 0.0
				b_start.progress = -1.0
				game.clear_jam()
		else:
			hold_t = 0.0
			b_start.progress = -1.0
	else:
		hold_t = 0.0
		b_start.progress = -1.0
		b_start.pulse = not op.running and game.has_open_bale()
		if op.running:
			b_start.text = "STOP"
			b_start.icon = "stop"
			b_start.color = Color("e0892a")
		else:
			b_start.text = "START"
			b_start.icon = "play"
			b_start.color = Color("33b249")
	if game.solo:
		b_speed.text = "SPEED\nAUTO %.1fx" % op.speed_level
	else:
		b_speed.text = "SPEED\n%.1fx" % op.speed_level
	b_metal.visible = game.metal_bale != null
	var fl: Forklift = game.forklift
	fl.move_input = joy.value
	var li := 0.0
	if b_up.held:
		li += 1.0
	if b_down.held:
		li -= 1.0
	if not DisplayServer.is_touchscreen_available():
		var kv := Vector2.ZERO
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			kv.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			kv.y += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			kv.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			kv.x += 1.0
		if kv != Vector2.ZERO:
			fl.move_input = kv.normalized()
		if Input.is_key_pressed(KEY_R):
			li += 1.0
		if Input.is_key_pressed(KEY_F):
			li -= 1.0
	fl.lift_input = clampf(li, -1.0, 1.0)
	p1_lbl.text = "FORKS %.1f m" % fl.fork_h + ("   CARRYING" if fl.carried else "")
	p2_lbl.text = "SOLO - YOU DO BOTH JOBS" if game.solo else "PLAYER 2 - OPENER OPERATOR"
