class_name Hud
extends CanvasLayer
const BANNER_SAFE_PX := 58.0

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
var loc_pill: Label
var pick_next: Label
var fever_panel: Panel
var fever_fill: ColorRect
var fever_lbl: Label
var fever_border: ReferenceRect
var fever_ad_btn: Button
var side_job_btn: Button
var emerg_ad_btn: Button
var energy_panel: Panel
var energy_fill: ColorRect
var energy_lbl: Label
var cafe_btn: Button
var coffee_card: Panel
var coffee_title: Label
var coffee_gossip_lbl: Label
var coffee_raise_btn: Button
var coffee_ad_btn: Button
var coffee_go_btn: Button
var bph_panel: Panel
var bph_fill: ColorRect
var bph_lbl: Label
var feed_streak_lbl: Label
var grade_lbl: Label
var gem_skip_btn: Button
var finish_shift_btn: Button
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

# ---------------------------------------------------------------- v2.2 widgets
class RushMeter extends Control:
	var v := 0.0
	var active := false
	var font: Font
	var _t := 0.0
	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var pulse := 0.5 + 0.5 * sin(_t * (14.0 if active else 4.0))
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color("1a2340")
		bg.set_corner_radius_all(16)
		bg.set_border_width_all(3)
		bg.border_color = Color("ffd21a").lerp(Color("ff3fd0"), pulse) if active else Color(0, 0, 0, 0.4)
		draw_style_box(bg, Rect2(Vector2.ZERO, size))
		var inner := Rect2(Vector2(10, 34), Vector2(w - 20, h - 64))
		draw_rect(inner, Color("0c1226"))
		var fh := inner.size.y * clampf(v, 0.0, 1.0)
		if fh > 0.5:
			var steps := 12
			for i in steps:
				var y0 := inner.end.y - fh * float(i + 1) / steps
				var c := Color("ff7a1a").lerp(Color("ffe14a"), float(i) / steps)
				if active:
					c = c.lerp(Color("ffffff"), 0.25 * pulse)
				draw_rect(Rect2(Vector2(inner.position.x, y0), Vector2(inner.size.x, fh / steps + 0.5)), c)
		for k in 4:
			var yy := inner.position.y + inner.size.y * (k + 1) / 5.0
			draw_line(Vector2(inner.position.x, yy), Vector2(inner.end.x, yy), Color(1, 1, 1, 0.18), 1.0)
		if font:
			var txt := "RUSH"
			draw_string_outline(font, Vector2(0, 26), txt, HORIZONTAL_ALIGNMENT_CENTER, w, 20, 6, Color(0, 0, 0, 0.6))
			draw_string(font, Vector2(0, 26), txt, HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color("ffd21a"))
			var pct := "%d%%" % int(v * 100.0)
			if active:
				pct = "GO!"
			draw_string_outline(font, Vector2(0, h - 9), pct, HORIZONTAL_ALIGNMENT_CENTER, w, 20, 6, Color(0, 0, 0, 0.6))
			draw_string(font, Vector2(0, h - 9), pct, HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color.WHITE)

class RushGlow extends Control:
	var on := false
	var _t := 0.0
	func _process(delta: float) -> void:
		_t += delta
		if on:
			queue_redraw()
	func _draw() -> void:
		if not on:
			return
		var p := 0.5 + 0.5 * sin(_t * 10.0)
		var gold := Color(1.0, 0.82, 0.1, 0.22 + 0.25 * p)
		var mag := Color(1.0, 0.25, 0.8, 0.18 + 0.2 * (1.0 - p))
		for i in 6:
			var inset := float(i) * 7.0
			var c := gold.lerp(mag, float(i) / 6.0)
			c.a *= 1.0 - float(i) / 6.0
			draw_rect(Rect2(Vector2(inset, inset), size - Vector2(inset, inset) * 2.0), c, false, 8.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.85, 0.2, 0.05 * p))

class DualBar extends Control:
	var a := 0.0
	var b := 0.0
	var col_a := Color("ffd21a")
	var col_b := Color("ff4a6a")
	func _draw() -> void:
		var h := size.y * 0.5 - 3.0
		draw_rect(Rect2(Vector2(0, 0), Vector2(size.x, h)), Color("0c1226"))
		draw_rect(Rect2(Vector2(0, h + 6.0), Vector2(size.x, h)), Color("0c1226"))
		draw_rect(Rect2(Vector2(0, 0), Vector2(size.x * clampf(a, 0.0, 1.0), h)), col_a)
		draw_rect(Rect2(Vector2(0, h + 6.0), Vector2(size.x * clampf(b, 0.0, 1.0), h)), col_b)

var rush_meter: RushMeter
var rush_glow: RushGlow
var b_horn: TButton
var vip_panel: Panel
var vip_title: Label
var vip_info: Label
var vip_bar: DualBar
var vip_time_btn: Button
var vip_x2_btn: Button
var sd_panel: Panel
var sd_lbl: Label
var sd_bar: DualBar
# v2.3 warehouse & order board HUD
var order_panel: Panel
var order_title: Label
var order_pick: Label
var order_pay: Label
var order_btn: Button
var wh_badge: Label
var b_report_chief: Button
var b_rush_truck: Button

func _build_v22() -> void:
	rush_glow = RushGlow.new()
	rush_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rush_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	play_ui.add_child(rush_glow)
	play_ui.move_child(rush_glow, 0)
	rush_meter = RushMeter.new()
	rush_meter.font = font
	rush_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_ui.add_child(rush_meter)
	_place(rush_meter, Control.PRESET_TOP_LEFT, Vector2(14, 272), Vector2(64, 178))
	b_horn = _tb(play_ui, "HORN", "horn", Color("e0892a"), Control.PRESET_BOTTOM_LEFT, Vector2(436, -110), Vector2(104, 84))
	b_horn.font_size = 18
	b_horn.pressed.connect(func() -> void: game.honk())
	# VIP rush order panel
	vip_panel = Panel.new()
	vip_panel.add_theme_stylebox_override("panel", _style(Color("3a1d6e")))
	play_ui.add_child(vip_panel)
	_place(vip_panel, Control.PRESET_CENTER_TOP, Vector2(-230, 150), Vector2(460, 112))
	vip_title = _label(vip_panel, "VIP", 24, Color("ffe14a"))
	vip_title.position = Vector2(10, 4)
	vip_title.size = Vector2(440, 30)
	vip_info = _label(vip_panel, "", 18, Color.WHITE)
	vip_info.position = Vector2(10, 32)
	vip_info.size = Vector2(300, 24)
	vip_bar = DualBar.new()
	vip_bar.col_a = Color("7fe8ff")
	vip_bar.col_b = Color("ffb020")
	vip_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vip_panel.add_child(vip_bar)
	vip_bar.position = Vector2(14, 60)
	vip_bar.size = Vector2(290, 36)
	vip_time_btn = _button(vip_panel, "AD +10s", Color("8a5cff"), func() -> void: game.meta._rewarded("vip_time"), 18, Vector2(130, 44))
	vip_time_btn.position = Vector2(318, 34)
	vip_time_btn.size = Vector2(130, 44)
	vip_x2_btn = _button(vip_panel, "AD x2 PAY!", Color("33b249"), func() -> void: game.meta._rewarded("vip_double"), 18, Vector2(130, 44))
	vip_x2_btn.position = Vector2(318, 34)
	vip_x2_btn.size = Vector2(130, 44)
	vip_panel.visible = false
	# rival showdown dual bar
	sd_panel = Panel.new()
	sd_panel.add_theme_stylebox_override("panel", _style(Color("6e1d2e")))
	play_ui.add_child(sd_panel)
	_place(sd_panel, Control.PRESET_CENTER_TOP, Vector2(-230, 88), Vector2(460, 58))
	sd_lbl = _label(sd_panel, "YOU vs RIVAL", 18, Color.WHITE)
	sd_lbl.position = Vector2(8, 2)
	sd_lbl.size = Vector2(444, 22)
	sd_bar = DualBar.new()
	sd_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sd_panel.add_child(sd_bar)
	sd_bar.position = Vector2(14, 26)
	sd_bar.size = Vector2(432, 26)
	sd_panel.visible = false
	# v2.3 compact Order Pick List panel
	order_panel = Panel.new()
	order_panel.add_theme_stylebox_override("panel", _style(Color("16325c"), 14, 3))
	play_ui.add_child(order_panel)
	_place(order_panel, Control.PRESET_TOP_LEFT, Vector2(14, 162), Vector2(316, 102))
	order_title = _label(order_panel, "ORDER", 18, Color("ffd21a"), HORIZONTAL_ALIGNMENT_LEFT)
	order_title.position = Vector2(10, 6)
	order_title.size = Vector2(215, 26)
	order_btn = _button(order_panel, "BOARD", Color("2f6fd6"), func() -> void: game.meta.open_order_board(), 15, Vector2(80, 32))
	order_btn.position = Vector2(226, 6)
	order_btn.size = Vector2(80, 32)
	order_pick = _label(order_panel, "[ ] C  [ ] C  [ ] C", 20, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	order_pick.position = Vector2(10, 38)
	order_pick.size = Vector2(296, 28)
	order_pay = _label(order_panel, "Payout: $250", 16, Color("8dffb0"), HORIZONTAL_ALIGNMENT_LEFT)
	order_pay.position = Vector2(10, 70)
	order_pay.size = Vector2(296, 24)
	order_panel.visible = false
	# Warehouse location / camion indicator
	wh_badge = _label(play_ui, "", 20, Color("7fe8ff"), HORIZONTAL_ALIGNMENT_LEFT)
	_place(wh_badge, Control.PRESET_TOP_LEFT, Vector2(234, 86), Vector2(240, 32))
	# Out-of-stock Report to Chief & Rush Camion buttons
	b_report_chief = _button(play_ui, "REPORT TO CHIEF!", Color("d83a2e"), func() -> void: game.report_stockout_to_chief(), 19, Vector2(230, 68))
	_place(b_report_chief, Control.PRESET_BOTTOM_LEFT, Vector2(548, -102), Vector2(230, 68))
	b_report_chief.visible = false
	b_rush_truck = _button(play_ui, "AD: RUSH CAMION", Color("8a5cff"), func() -> void: game.meta._rewarded("rush_camion"), 18, Vector2(236, 68))
	_place(b_rush_truck, Control.PRESET_BOTTOM_LEFT, Vector2(548, -102), Vector2(236, 68))
	b_rush_truck.visible = false

func rush_fx(on: bool) -> void:
	rush_glow.on = on
	rush_glow.queue_redraw()
	rush_meter.active = on
	if on:
		rush_meter.pivot_offset = rush_meter.size * 0.5
		var tw := rush_meter.create_tween()
		tw.tween_property(rush_meter, "scale", Vector2(1.3, 1.3), 0.12)
		tw.tween_property(rush_meter, "scale", Vector2.ONE, 0.25)

func _update_v22(_delta: float) -> void:
	rush_meter.v = float(game.rush)
	var ev: Dictionary = game.event
	var is_vip := String(ev.get("type", "")) == "vip"
	var x2_open := float(game.vip_x2_t) > 0.0
	vip_panel.visible = is_vip or x2_open
	if is_vip:
		var need := maxf(1.0, float(ev["need"]))
		vip_title.text = String(ev.get("name", "VIP ORDER"))
		vip_info.text = "%d / %d kg   %ds" % [int(ev.get("got", 0.0)), int(need), int(maxf(0.0, float(ev["t"])))]
		vip_bar.a = float(ev.get("got", 0.0)) / need
		vip_bar.b = float(ev["t"]) / maxf(1.0, float(ev.get("t0", 30.0)))
		vip_bar.queue_redraw()
		vip_time_btn.visible = not bool(ev.get("extended", false))
		vip_x2_btn.visible = false
	elif x2_open:
		vip_title.text = "VIP DELIVERED!  +%d" % int(game.vip_last_pay)
		vip_info.text = "Double it?  %ds" % int(ceil(float(game.vip_x2_t)))
		vip_bar.a = 1.0
		vip_bar.b = float(game.vip_x2_t) / 6.0
		vip_bar.queue_redraw()
		vip_time_btn.visible = false
		vip_x2_btn.visible = true
	sd_panel.visible = bool(game.showdown)
	if game.showdown:
		var q := maxf(1.0, float(game.cfg["quota"]))
		sd_lbl.text = "YOU %d kg   vs   %s %d kg" % [int(game.kg), String(game.rival_name).to_upper(), int(game.rival_kg)]
		sd_bar.a = float(game.kg) / q
		sd_bar.b = float(game.rival_kg) / q
		sd_bar.queue_redraw()
	# v2.3 warehouse & order HUD update
	var ord: Dictionary = game.active_order()
	order_panel.visible = not ord.is_empty() and game.state == "play"
	if order_panel.visible:
		order_title.text = String(ord["title"])
		order_pick.text = game.order_pick_text()
		var x2_s := " (x2 AD!)" if bool(ord.get("x2", false)) else ""
		var mix_s := " · BLEND" if bool(ord.get("blend", false)) else ""
		order_pay.text = "Pay: $%d%s%s" % [int(ord["payout"]) * (2 if bool(ord.get("x2", false)) else 1), x2_s, mix_s]
	if game.world and game.world.warehouse:
		var wh: Warehouse = game.world.warehouse
		var inside := game.forklift != null and wh.is_inside(game.forklift.position)
		if wh.camion_state == "parked":
			wh_badge.text = "CAMION AT DOCK (%d bales)" % wh.camion_bales_left()
			wh_badge.add_theme_color_override("font_color", Color("ffd21a"))
		elif wh.camion_state == "ordered":
			wh_badge.text = "CAMION IN %ds" % int(ceil(wh.camion_timer))
			wh_badge.add_theme_color_override("font_color", Color("ff9ad8"))
		elif inside:
			wh_badge.text = "WAREHOUSE (RACKS A-F)"
			wh_badge.add_theme_color_override("font_color", Color("7fe8ff"))
		else:
			wh_badge.text = ""
		var empty_mat: String = game.missing_order_material()
		b_report_chief.visible = empty_mat != "" and wh.camion_state == "away"
		b_rush_truck.visible = wh.camion_state == "ordered"
		if b_rush_truck.visible:
			b_rush_truck.text = "CAMION %ds · AD RUSH" % int(ceil(wh.camion_timer))
	else:
		wh_badge.text = ""
		b_report_chief.visible = false
		b_rush_truck.visible = false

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
	_build_v2()
	_build_v24()
	_build_v22()
	_build_versus()
	_build_howto()
	_build_pause()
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
	var y_off := -BANNER_SAFE_PX if ay >= 0.99 else 0.0
	c.offset_left = pos.x
	c.offset_top = pos.y + y_off
	c.offset_right = pos.x + sz.x
	c.offset_bottom = pos.y + sz.y + y_off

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
	tp.add_theme_stylebox_override("panel", _style(Color("1d3f86")))
	play_ui.add_child(tp)
	_place(tp, Control.PRESET_CENTER_TOP, Vector2(-430, 10), Vector2(190, 72))
	var t1 := _label(tp, "SHIFT TIME", 15, Color("cfe0ff"))
	t1.position = Vector2(0, 6)
	t1.size = Vector2(190, 20)
	time_lbl = _label(tp, "03:00", 32)
	time_lbl.position = Vector2(0, 24)
	time_lbl.size = Vector2(190, 42)
	var qp := Panel.new()
	qp.add_theme_stylebox_override("panel", _style(Color("1d3f86")))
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
	sp.add_theme_stylebox_override("panel", _style(Color("1d3f86")))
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
	cut.request_auto_cut.connect(func() -> void: game.meta._rewarded("auto_cut"))

func _overlay_bg(parent: Control, alpha := 0.45) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.08, 0.2, alpha)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(bg)
	return bg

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
	_button(v, "LEVEL MAP", Color("5b6b85"), func() -> void: game.goto_map(), 26, Vector2(300, 62))

func set_mode(state: String) -> void:
	play_ui.visible = state == "play" or state == "pause"
	pause_ui.visible = state == "pause" or state == "vpause"
	vs_ui.visible = state == "versus" or state == "vpause"
	if state != "play":
		job.visible = false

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
	shift_lbl.text = ("BOSS %d" if cfg["boss"] else "SHIFT %d") % game.level
	if game.special:
		shift_lbl.text = "DAILY SPECIAL"
	if cfg["tutorial"]:
		time_lbl.text = "TRAINING"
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
	_update_v2(delta)
	_update_v24(delta)
	p2_lbl.text = "SOLO - YOU DO BOTH JOBS" if game.solo else "PLAYER 2 - OPENER OPERATOR"

# ======================= v2 additions =======================
var coin_panel: Panel
var coin_lbl: Label
var combo_lbl: Label
var combo_bar: ColorRect
var event_lbl: Label
var job_btns: Array[TButton] = []
var job: MiniJob
var boost_lbl: Label
var pointer: Control
var pointer_target: Control = null
var _bump := 0.0
var vs_ui: Control
var vs_joy1: Joystick
var vs_joy2: Joystick
var vs_up1: TButton
var vs_dn1: TButton
var vs_up2: TButton
var vs_dn2: TButton
var vs_s1: Label
var vs_s2: Label
var vs_time: Label

class Pointer extends Control:
	var t := 0.0
	func _process(d: float) -> void:
		t += d
		queue_redraw()
	func _draw() -> void:
		var o := Vector2(0, -abs(sin(t * 5.0)) * 22.0)
		var pts := PackedVector2Array([Vector2(0, 0), Vector2(-26, -40), Vector2(-10, -40), Vector2(-10, -80), Vector2(10, -80), Vector2(10, -40), Vector2(26, -40)])
		for i in pts.size():
			pts[i] += o
		var sh := pts.duplicate()
		for i in sh.size():
			sh[i] += Vector2(4, 5)
		draw_colored_polygon(sh, Color(0, 0, 0, 0.35))
		draw_colored_polygon(pts, Color("ffd21a"))
		var cl := pts.duplicate()
		cl.append(pts[0])
		draw_polyline(cl, Color("8a5a00"), 4.0, true)

func _build_v2() -> void:
	coin_panel = Panel.new()
	coin_panel.add_theme_stylebox_override("panel", _style(Color("1d3f86")))
	play_ui.add_child(coin_panel)
	_place(coin_panel, Control.PRESET_TOP_LEFT, Vector2(14, 12), Vector2(210, 66))
	var ci := UI.Icon.new("coin", 42)
	ci.position = Vector2(10, 12)
	coin_panel.add_child(ci)
	coin_lbl = _label(coin_panel, "0", 32, Color("ffe14a"), HORIZONTAL_ALIGNMENT_LEFT)
	coin_lbl.position = Vector2(60, 8)
	coin_lbl.size = Vector2(150, 50)
	combo_lbl = _label(play_ui, "", 34, Color("ff8a3d"))
	_place(combo_lbl, Control.PRESET_TOP_LEFT, Vector2(14, 84), Vector2(210, 44))
	combo_bar = ColorRect.new()
	combo_bar.color = Color("ff8a3d")
	play_ui.add_child(combo_bar)
	_place(combo_bar, Control.PRESET_TOP_LEFT, Vector2(24, 128), Vector2(190, 8))
	event_lbl = _label(play_ui, "", 30, Color("ffffff"))
	_place(event_lbl, Control.PRESET_CENTER_TOP, Vector2(-420, 140), Vector2(840, 46))
	event_lbl.add_theme_constant_override("outline_size", 10)
	boost_lbl = _label(play_ui, "", 20, Color("b8f0ff"), HORIZONTAL_ALIGNMENT_LEFT)
	_place(boost_lbl, Control.PRESET_TOP_LEFT, Vector2(18, 140), Vector2(300, 30))
	for i in 2:
		var b := _tb(play_ui, "FIX", "warn", Color("d83a2e"), Control.PRESET_TOP_RIGHT, Vector2(-420, 96 + i * 92), Vector2(320, 80))
		b.font_size = 18
		b.pulse = true
		b.visible = false
		var idx := i
		b.pressed.connect(func() -> void: game.on_job_button(idx))
		job_btns.append(b)
	job = MiniJob.new()
	job.sfx = game.sfx
	play_ui.add_child(job)
	_place(job, Control.PRESET_BOTTOM_RIGHT, Vector2(-560, -580), Vector2(450, 330))
	job.visible = false
	job.finished.connect(func(id: int, ok: bool) -> void: game.on_job_finished(id, ok))
	pointer = Pointer.new()
	pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pointer.visible = false
	root.add_child(pointer)

func point_at(c: Control) -> void:
	pointer_target = c
	pointer.visible = c != null

func bump_currency() -> void:
	_bump = 1.0

func coin_screen_pos() -> Vector2:
	return coin_panel.get_global_rect().position + Vector2(36, 34)

func _update_v2(delta: float) -> void:
	_bump = maxf(0.0, _bump - delta * 4.0)
	coin_lbl.text = UI.fmt(game.shift_coins)
	coin_panel.pivot_offset = coin_panel.size * 0.5
	coin_panel.scale = Vector2.ONE * (1.0 + _bump * 0.12)
	var cm: int = game.combo_mult()
	if cm > 1:
		combo_lbl.text = "COMBO x%d" % cm
		combo_lbl.visible = true
		combo_bar.visible = true
		combo_bar.size.x = 190.0 * clampf(game.combo_t / game.COMBO_WINDOW, 0.0, 1.0)
		combo_lbl.pivot_offset = combo_lbl.size * 0.5
		combo_lbl.scale = Vector2.ONE * (1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.012))
	else:
		combo_lbl.visible = false
		combo_bar.visible = false
	_update_v22(delta)
	event_lbl.text = game.event_text()
	event_lbl.add_theme_color_override("font_color", Color("ffd21a") if fmod(Time.get_ticks_msec() / 1000.0, 0.6) < 0.3 else Color("ffffff"))
	boost_lbl.text = game.boost_text()
	var jobs: Array = game.job_list()
	for i in job_btns.size():
		var b := job_btns[i]
		if i < jobs.size():
			var jd: Dictionary = jobs[i]
			b.visible = true
			b.text = String(jd["label"])
			b.color = jd["color"]
		else:
			b.visible = false
	if pointer.visible and pointer_target and is_instance_valid(pointer_target) and pointer_target.is_visible_in_tree():
		var r := pointer_target.get_global_rect()
		pointer.position = Vector2(r.get_center().x, r.position.y - 6)
	elif pointer_target != null and (not is_instance_valid(pointer_target) or not pointer_target.is_visible_in_tree()):
		pointer.visible = false
	elif pointer_target != null:
		pointer.visible = true

func _build_versus() -> void:
	vs_ui = Control.new()
	vs_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	vs_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vs_ui.visible = false
	root.add_child(vs_ui)
	var div := ColorRect.new()
	div.color = Color("ffffff")
	vs_ui.add_child(div)
	_place(div, Control.PRESET_CENTER_TOP, Vector2(-3, 0), Vector2(6, 720))
	div.anchor_bottom = 1.0
	div.offset_bottom = 0
	var tp := Panel.new()
	tp.add_theme_stylebox_override("panel", _style(Color("1d3f86")))
	vs_ui.add_child(tp)
	_place(tp, Control.PRESET_CENTER_TOP, Vector2(-90, 8), Vector2(180, 70))
	vs_time = _label(tp, "1:30", 40)
	vs_time.size = Vector2(180, 70)
	vs_s1 = _label(vs_ui, "P1  0", 40, Color("ffd21a"))
	_place(vs_s1, Control.PRESET_TOP_LEFT, Vector2(20, 14), Vector2(400, 56))
	vs_s2 = _label(vs_ui, "0  P2", 40, Color("6fc0ff"))
	_place(vs_s2, Control.PRESET_TOP_RIGHT, Vector2(-420, 14), Vector2(400, 56))
	var vp := _tb(vs_ui, "", "pause", Color("1d3f86"), Control.PRESET_CENTER_TOP, Vector2(-34, 86), Vector2(68, 60))
	vp.pressed.connect(func() -> void: game.pause_game())
	vs_joy1 = Joystick.new()
	vs_ui.add_child(vs_joy1)
	_place(vs_joy1, Control.PRESET_BOTTOM_LEFT, Vector2(30, -220), Vector2(190, 190))
	vs_up1 = _tb(vs_ui, "UP", "up", Color("d89a12"), Control.PRESET_BOTTOM_LEFT, Vector2(240, -200), Vector2(120, 82))
	vs_dn1 = _tb(vs_ui, "DOWN", "down", Color("d89a12"), Control.PRESET_BOTTOM_LEFT, Vector2(240, -108), Vector2(120, 82))
	vs_joy2 = Joystick.new()
	vs_ui.add_child(vs_joy2)
	_place(vs_joy2, Control.PRESET_BOTTOM_RIGHT, Vector2(-220, -220), Vector2(190, 190))
	vs_up2 = _tb(vs_ui, "UP", "up", Color("2f6fd6"), Control.PRESET_BOTTOM_RIGHT, Vector2(-360, -200), Vector2(120, 82))
	vs_dn2 = _tb(vs_ui, "DOWN", "down", Color("2f6fd6"), Control.PRESET_BOTTOM_RIGHT, Vector2(-360, -108), Vector2(120, 82))

func update_versus(_delta: float) -> void:
	toast_t -= _delta
	var tl := maxf(0.0, game.time_left)
	vs_time.text = "%d:%02d" % [int(tl) / 60, int(tl) % 60]
	vs_s1.text = "P1  %d" % game.vs_score[0]
	vs_s2.text = "%d  P2" % game.vs_score[1]
	var f1: Forklift = game.vs_forks[0]
	var f2: Forklift = game.vs_forks[1]
	f1.move_input = vs_joy1.value
	f2.move_input = vs_joy2.value
	f1.lift_input = (1.0 if vs_up1.held else 0.0) - (1.0 if vs_dn1.held else 0.0)
	f2.lift_input = (1.0 if vs_up2.held else 0.0) - (1.0 if vs_dn2.held else 0.0)
	if not DisplayServer.is_touchscreen_available():
		var k1 := Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
		if k1 != Vector2.ZERO:
			f1.move_input = k1.normalized()
		var k2 := Vector2(float(Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_LEFT)), float(Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_UP)))
		if k2 != Vector2.ZERO:
			f2.move_input = k2.normalized()
		if Input.is_key_pressed(KEY_R):
			f1.lift_input = 1.0
		if Input.is_key_pressed(KEY_F):
			f1.lift_input = -1.0
		if Input.is_key_pressed(KEY_PAGEUP):
			f2.lift_input = 1.0
		if Input.is_key_pressed(KEY_PAGEDOWN):
			f2.lift_input = -1.0

func _build_v24() -> void:
	# Location pill (top center-left under coin bar)
	loc_pill = _label(play_ui, "FABRICA", 16, Color("7fe8ff"), HORIZONTAL_ALIGNMENT_LEFT)
	_place(loc_pill, Control.PRESET_TOP_LEFT, Vector2(226, 86), Vector2(260, 26))

	# NEXT order preview under pick list
	pick_next = _label(play_ui, "", 15, Color("9fc5ff"), HORIZONTAL_ALIGNMENT_LEFT)
	_place(pick_next, Control.PRESET_TOP_LEFT, Vector2(18, 258), Vector2(320, 22))

	# Glowing Fever screen border
	fever_border = ReferenceRect.new()
	fever_border.set_anchors_preset(Control.PRESET_FULL_RECT)
	fever_border.border_color = Color("ff3df0")
	fever_border.border_width = 10.0
	fever_border.editor_only = false
	fever_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fever_border.visible = false
	play_ui.add_child(fever_border)

	# Fever bar (left side, right beside Rush meter)
	fever_panel = Panel.new()
	fever_panel.add_theme_stylebox_override("panel", _style(Color("26113b"), 10))
	fever_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_ui.add_child(fever_panel)
	_place(fever_panel, Control.PRESET_TOP_LEFT, Vector2(82, 286), Vector2(58, 170))
	fever_fill = ColorRect.new()
	fever_fill.color = Color("ff44d6")
	fever_fill.position = Vector2(8, 148)
	fever_fill.size = Vector2(42, 0)
	fever_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fever_panel.add_child(fever_fill)
	fever_lbl = _label(fever_panel, "FEVER\n0%", 13, Color("ffe8ff"))
	fever_lbl.position = Vector2(0, 4)
	fever_lbl.size = Vector2(58, 42)

	# Rewarded Ad: +10s FEVER button
	fever_ad_btn = UI.button(play_ui, "AD: +10s FEVER", Color("d63384"), func() -> void: game.on_fever_ad_extend(), 18, Vector2(205, 48))
	_place(fever_ad_btn, Control.PRESET_CENTER_TOP, Vector2(-102, 188), Vector2(205, 48))
	fever_ad_btn.visible = false

	# Side-job button while camion is on the way (finishing makes truck arrive immediately!)
	side_job_btn = UI.button(play_ui, "SIDE JOB -> TRUCK!", Color("0ea5e9"), func() -> void: game.start_camion_side_job(), 18, Vector2(270, 56))
	_place(side_job_btn, Control.PRESET_CENTER_BOTTOM, Vector2(-135, -158), Vector2(270, 56))
	finish_shift_btn = Button.new()
	finish_shift_btn.text = "QUOTA HIT! FINISH SHIFT"
	finish_shift_btn.add_theme_font_size_override("font_size", 20)
	finish_shift_btn.add_theme_color_override("font_color", Color("ffffff"))
	finish_shift_btn.add_theme_stylebox_override("normal", _style(Color("16a34a"), 14))
	finish_shift_btn.visible = false
	finish_shift_btn.pressed.connect(func() -> void: game.early_finish_shift())
	play_ui.add_child(finish_shift_btn)
	_place(finish_shift_btn, Control.PRESET_CENTER_TOP, Vector2(-150, 126), Vector2(300, 48))
	side_job_btn.visible = false


	# Energy / Fatigue meter (top-left next to Rush/Fever)
	energy_panel = Panel.new()
	energy_panel.add_theme_stylebox_override("panel", _style(Color("1f1a14"), 10))
	energy_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_ui.add_child(energy_panel)
	_place(energy_panel, Control.PRESET_TOP_LEFT, Vector2(146, 286), Vector2(54, 170))
	energy_fill = ColorRect.new()
	energy_fill.color = Color("22c55e")
	energy_fill.position = Vector2(7, 148)
	energy_fill.size = Vector2(40, 114)
	energy_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	energy_panel.add_child(energy_fill)
	energy_lbl = _label(energy_panel, "CAFE\n100%", 12, Color("fff7ed"))
	energy_lbl.position = Vector2(0, 4)
	energy_lbl.size = Vector2(54, 42)

	# Quick CAFE drive-up button
	cafe_btn = UI.button(play_ui, "CAFE ($25)", Color("b45309"), func() -> void: game.take_coffee_break(false), 18, Vector2(175, 52))
	_place(cafe_btn, Control.PRESET_BOTTOM_LEFT, Vector2(548, -86), Vector2(175, 52))
	cafe_btn.visible = false

	# Coffee Break + Mill Gossip + Raise/Promotion card (2-3s snappy break, never dead wait!)
	coffee_card = Panel.new()
	coffee_card.add_theme_stylebox_override("panel", _style(Color("2b1b12"), 20))
	play_ui.add_child(coffee_card)
	_place(coffee_card, Control.PRESET_CENTER, Vector2(-340, -170), Vector2(680, 320))
	coffee_card.visible = false
	var cv := VBoxContainer.new()
	cv.set_anchors_preset(Control.PRESET_FULL_RECT)
	cv.offset_left = 22; cv.offset_right = -22; cv.offset_top = 16; cv.offset_bottom = -16
	cv.add_theme_constant_override("separation", 10)
	coffee_card.add_child(cv)
	coffee_title = UI.label(cv, "COFFEE BREAK · BICA", 26, Color("ffd21a"), HORIZONTAL_ALIGNMENT_CENTER)
	coffee_gossip_lbl = UI.label(cv, "", 20, Color("fff7ed"), HORIZONTAL_ALIGNMENT_CENTER)
	coffee_gossip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coffee_gossip_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var ch := HBoxContainer.new()
	ch.alignment = BoxContainer.ALIGNMENT_CENTER
	ch.add_theme_constant_override("separation", 12)
	cv.add_child(ch)
	coffee_raise_btn = UI.button(ch, "ASK FOR RAISE (+5%)", Color("2563eb"), func() -> void: game.on_coffee_ask_raise(), 17, Vector2(215, 50))
	coffee_ad_btn = UI.button(ch, "AD: FREE 2x CAFE", Color("7c3aed"), func() -> void: game.on_coffee_ad_double(), 17, Vector2(205, 50))
	coffee_go_btn = UI.button(ch, "SIP & GO!", Color("16a34a"), func() -> void: game.close_coffee_break(), 18, Vector2(150, 50))


	# v2.5: Live Bales/Hour (BPH) Production Target bar (top-right below shift header)
	bph_panel = Panel.new()
	bph_panel.add_theme_stylebox_override("panel", _style(Color("122645"), 10))
	bph_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_ui.add_child(bph_panel)
	_place(bph_panel, Control.PRESET_TOP_RIGHT, Vector2(-318, 86), Vector2(220, 38))
	bph_fill = ColorRect.new()
	bph_fill.color = Color("38bdf8")
	bph_fill.position = Vector2(6, 26)
	bph_fill.size = Vector2(0, 7)
	bph_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bph_panel.add_child(bph_fill)
	bph_lbl = _label(bph_panel, "BPH: 0 / 40 (0%)", 14, Color("e0f2fe"))
	bph_lbl.position = Vector2(4, 3)
	bph_lbl.size = Vector2(212, 22)

	# v2.5: Perfect Feed streak badge (right above Flow meter)
	feed_streak_lbl = _label(play_ui, "", 16, Color("8dffb0"))
	_place(feed_streak_lbl, Control.PRESET_TOP_RIGHT, Vector2(-190, 130), Vector2(180, 26))

	# v2.5: Bale Grade Stamp popup (A+, A, B, C)
	grade_lbl = _label(play_ui, "", 44, Color("ffd21a"))
	_place(grade_lbl, Control.PRESET_CENTER_TOP, Vector2(-140, 240), Vector2(280, 56))
	grade_lbl.visible = false

	# v2.5: 1-Gem Instant Skip Truck button (next to AD Rush Camion)
	gem_skip_btn = UI.button(play_ui, "1 GEM: INSTANT", Color("f59e0b"), func() -> void: game.gem_rush_camion(), 17, Vector2(165, 52))
	_place(gem_skip_btn, Control.PRESET_CENTER_BOTTOM, Vector2(-82, -218), Vector2(165, 48))
	gem_skip_btn.visible = false

	# Rewarded Ad: 2x Emergency Reward button
	emerg_ad_btn = UI.button(play_ui, "AD: 2x EMERGENCY!", Color("f59e0b"), func() -> void: game.on_emergency_ad_double(), 18, Vector2(240, 50))
	_place(emerg_ad_btn, Control.PRESET_CENTER_TOP, Vector2(118, 188), Vector2(240, 50))
	emerg_ad_btn.visible = false

func _update_v24(_delta: float) -> void:
	if loc_pill != null:
		var stg: Dictionary = game.active_stage()
		var rk: Dictionary = Econ.CAREER_RANKS[game.save.career_rank_index()]
		loc_pill.text = "%s · %s" % [String(stg["name"]).to_upper(), String(rk["name"]).to_upper()]
	if finish_shift_btn != null:
		var q_hit: bool = game.state == "play" and game.kg >= float(game.cfg.get("quota", 999999.0))
		finish_shift_btn.visible = q_hit
	if pick_next != null:
		var nx: String = game.next_order_preview()
		pick_next.text = ("NEXT: " + nx) if nx != "" else ""
	# Fever bar + glowing border
	var fp := clampf(float(game.fever_pct) / 100.0, 0.0, 1.0)
	var ft := float(game.fever_t)
	if ft > 0.0:
		var frac := clampf(ft / 12.0, 0.0, 1.0)
		fever_fill.size.y = 114.0 * frac
		fever_fill.position.y = 158.0 - fever_fill.size.y
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.015)
		fever_fill.color = Color("ffd21a").lerp(Color("ff3df0"), pulse)
		fever_lbl.text = "FEVER\nx3 %ds" % int(ceil(ft))
		fever_border.visible = true
		fever_border.border_color = Color("ffd21a").lerp(Color("ff3df0"), pulse)
		fever_ad_btn.visible = not game.fever_extended
	else:
		fever_fill.size.y = 114.0 * fp
		fever_fill.position.y = 158.0 - fever_fill.size.y
		fever_fill.color = Color("ff44d6")
		fever_lbl.text = "FEVER\n%d%%" % int(game.fever_pct)
		fever_border.visible = false
		fever_ad_btn.visible = false
	# Side job button while truck is ordered
	if side_job_btn != null:
		var sj: Dictionary = game.camion_side_job
		var show_sj: bool = (not sj.is_empty()) and game.world != null and game.world.warehouse != null and game.world.warehouse.camion_state == "ordered"
		side_job_btn.visible = show_sj
		if show_sj:
			side_job_btn.text = String(sj.get("btn", "SIDE JOB -> TRUCK!"))

	# Energy meter + CAFE button
	if energy_fill != null:
		var ef := clampf(float(game.energy) / 100.0, 0.0, 1.0)
		energy_fill.size.y = 114.0 * ef
		energy_fill.position.y = 158.0 - energy_fill.size.y
		energy_fill.color = Color("22c55e") if ef > 0.45 else (Color("f59e0b") if ef > 0.25 else Color("ef4444"))
		energy_lbl.text = "BUFF\n%ds" % int(ceil(game.coffee_buff_t)) if game.coffee_buff_t > 0.0 else "CAFE\n%d%%" % int(game.energy)
	if cafe_btn != null:
		var near_c: bool = game.world != null and game.forklift != null and game.world.near_coffee(game.forklift.position)
		var show_c: bool = (near_c or game.energy < 40.0) and not coffee_card.visible
		cafe_btn.visible = show_c
		if show_c:
			var cd := Econ.coffee_def(game.save.upg("coffee_tier"))
			cafe_btn.text = "%s ($%d)" % [String(cd["name"]).to_upper(), int(cd["cost"])]


	# v2.5: Live BPH bar + Feed Streak + Grade Stamp + 1-Gem Truck Skip
	if bph_panel != null:
		var bph: float = game.current_bph()
		var tgt: float = game.bph_target()
		var pct := int(round(bph / maxf(tgt, 1.0) * 100.0))
		bph_fill.size.x = 208.0 * clampf(bph / maxf(tgt * 1.2, 1.0), 0.0, 1.0)
		bph_fill.color = Color("ffd21a") if pct >= 120 else (Color("4cd964") if pct >= 100 else Color("38bdf8"))
		bph_lbl.text = "BPH: %d/%d (%d%%)" % [int(round(bph)), int(round(tgt)), pct]
	if feed_streak_lbl != null:
		if game.feed_streak_t >= 2.0:
			var fm := 2.0 if game.feed_streak_t >= 8.0 else 1.5
			feed_streak_lbl.text = "FEED STREAK x%.1f!" % fm
			feed_streak_lbl.visible = true
		else:
			feed_streak_lbl.visible = false
	if grade_lbl != null:
		if game.grade_pop_t > 0.0:
			grade_lbl.visible = true
			grade_lbl.text = "GRADE " + String(game.grade_pop_txt)
			grade_lbl.modulate.a = clampf(game.grade_pop_t / 0.35, 0.0, 1.0)
		else:
			grade_lbl.visible = false
	if gem_skip_btn != null:
		var truck_ord: bool = game.world != null and game.world.warehouse != null and game.world.warehouse.camion_state == "ordered"
		gem_skip_btn.visible = truck_ord

	# 2x Emergency Reward ad button
	if emerg_ad_btn != null:
		emerg_ad_btn.visible = game.emerg_bonus_t > 0.0 and game.emerg_last_pay > 0
