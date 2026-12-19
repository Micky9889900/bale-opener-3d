class_name Meta
extends CanvasLayer
## All menu / meta-game screens: home, level map, shop (upgrades, staff, style),
## daily calendar, lucky spin, missions & achievements, mill pass, ranks, settings,
## results, offline earnings, bonus offers.

var game: Node
var save: Save
var root: Control
var topbar: Control
var coin_lbl: Label
var gem_lbl: Label
var idle_lbl: Label
var coin_pill: Control
var gem_pill: Control
var home: Control
var map: Control
var shop: Control
var modal: Control
var toast_lbl: Label
var toast_t := 0.0
var play_btn: Button
var special_btn: Button
var side_btns: Dictionary = {}
var map_scroll: ScrollContainer
var map_inner: Control
var shop_tab := "upgrades"
var style_tab := "fork"
var shop_list: VBoxContainer
var shop_tabs: Dictionary = {}
var screen := "home"
var shown_coins := 0.0
var shown_gems := 0.0
var _t := 0.0
var free_gem_time := -1000.0
var results_data: Dictionary = {}
var coop := false

const NAMES := ["CottonQueen", "SpinMaster", "Rui_Fios", "YarnBaron", "LoomLegend", "Ana.Tex", "BlowroomBoss", "Mehmet_K", "FiberFox", "CardingKing", "Sofia_Spin", "DrawFrameDan", "RotorRita", "AirJetAli", "Bobbin_Bea", "NeedleNuno", "WoolWizard", "Priya_Mills", "KnotKai", "TwistTom"]

func build(g: Node) -> void:
	game = g
	save = game.save
	layer = 20
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var th := Theme.new()
	th.default_font = load("res://fonts/LilitaOne-Regular.ttf") as Font
	th.default_font_size = 22
	root.theme = th
	UI.click_cb = func() -> void:
		game.sfx.play("click")
		game.haptic(10)
	_build_home()
	_build_map()
	_build_shop()
	_build_topbar()
	modal = Control.new()
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(modal)
	toast_lbl = UI.label(root, "", 28, Color("fff6c8"), HORIZONTAL_ALIGNMENT_CENTER, 10)
	UI.place(toast_lbl, Control.PRESET_CENTER_TOP, Vector2(0, 84), Vector2(1000, 44))
	shown_coins = save.coins()
	shown_gems = save.gems()

func _process(delta: float) -> void:
	_t += delta
	toast_t -= delta
	toast_lbl.modulate.a = clampf(toast_t / 0.4, 0.0, 1.0)
	shown_coins = lerpf(shown_coins, float(save.coins()), 1.0 - exp(-delta * 8.0))
	if absf(shown_coins - save.coins()) < 1.0:
		shown_coins = save.coins()
	shown_gems = lerpf(shown_gems, float(save.gems()), 1.0 - exp(-delta * 8.0))
	if absf(shown_gems - save.gems()) < 1.0:
		shown_gems = save.gems()
	if coin_lbl:
		coin_lbl.text = UI.fmt(shown_coins)
		gem_lbl.text = UI.fmt(shown_gems)
		idle_lbl.text = "+%s/min" % UI.fmt(save.idle_rate())
	if play_btn and home.visible:
		play_btn.pivot_offset = play_btn.size * 0.5
		play_btn.scale = Vector2.ONE * (1.0 + 0.035 * sin(_t * 4.0))

func toast(msg: String, dur := 2.4) -> void:
	toast_lbl.text = msg
	toast_t = dur

func any_modal() -> bool:
	return modal.get_child_count() > 0

# =============================================================== top bar
func _pill(parent: Control, icon: String, col: Color, pos: Vector2, w: float) -> Label:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UI.style(Color(0.05, 0.1, 0.22, 0.82), 28, 3, Color(1, 1, 1, 0.2), 4))
	parent.add_child(p)
	UI.place(p, Control.PRESET_TOP_LEFT, pos, Vector2(w, 54))
	var ic := UI.Icon.new(icon, 44)
	ic.position = Vector2(4, 5)
	p.add_child(ic)
	var l := UI.label(p, "0", 28, col, HORIZONTAL_ALIGNMENT_LEFT)
	l.position = Vector2(56, 4)
	l.size = Vector2(w - 60, 46)
	p.set_meta("lbl", l)
	return l

func _build_topbar() -> void:
	topbar = Control.new()
	topbar.set_anchors_preset(Control.PRESET_FULL_RECT)
	topbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(topbar)
	coin_lbl = _pill(topbar, "coin", Color("ffe14a"), Vector2(16, 12), 210)
	coin_pill = coin_lbl.get_parent()
	gem_lbl = _pill(topbar, "gem", Color("9fe0ff"), Vector2(238, 12), 170)
	gem_pill = gem_lbl.get_parent()
	idle_lbl = _pill(topbar, "bolt", Color("c8ffb0"), Vector2(420, 12), 200)
	var gear := UI.button(topbar, "SET", Color("5b6b85"), func() -> void: open_settings(), 20, Vector2(84, 54))
	UI.place(gear, Control.PRESET_TOP_RIGHT, Vector2(16, 12), Vector2(84, 54))

func coin_target() -> Vector2:
	return coin_pill.get_global_rect().position + Vector2(28, 27)

func gem_target() -> Vector2:
	return gem_pill.get_global_rect().position + Vector2(28, 27)

# =============================================================== home
func _side_button(parent: Control, key: String, text: String, icon: String, col: Color, cb: Callable, pos: Vector2, anchor: int) -> void:
	var b := UI.icon_button(parent, icon, text, col, cb, 22, Vector2(196, 70))
	UI.place(b, anchor, pos, Vector2(196, 70))
	side_btns[key] = b

func _build_home() -> void:
	home = Control.new()
	home.set_anchors_preset(Control.PRESET_FULL_RECT)
	home.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(home)
	var shade := TextureRect.new()
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(0.02, 0.05, 0.15, 0.55), Color(0.02, 0.05, 0.15, 0.0), Color(0.02, 0.05, 0.15, 0.0), Color(0.02, 0.05, 0.15, 0.5)])
	gr.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	gt.gradient = gr
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	shade.texture = gt
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home.add_child(shade)
	var logo := VBoxContainer.new()
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.add_theme_constant_override("separation", -18)
	home.add_child(logo)
	UI.place(logo, Control.PRESET_CENTER_TOP, Vector2(0, 76), Vector2(760, 170))
	var t1 := UI.label(logo, GameConfig.LOGO_TOP, 112, Color("ffffff"), HORIZONTAL_ALIGNMENT_CENTER, 26)
	t1.add_theme_color_override("font_outline_color", Color("e0457b"))
	t1.add_theme_constant_override("shadow_offset_y", 8)
	t1.add_theme_constant_override("shadow_offset_x", 0)
	t1.add_theme_color_override("font_shadow_color", Color(0.25, 0.05, 0.2, 0.6))
	t1.add_theme_constant_override("shadow_outline_size", 26)
	var t2 := UI.label(logo, GameConfig.LOGO_SUB, 40, Color("ffd21a"), HORIZONTAL_ALIGNMENT_CENTER, 12)
	t2.add_theme_color_override("font_outline_color", Color("1d3f86"))
	logo.set_meta("t1", t1)
	_side_button(home, "daily", "REWARDS", "star", Color("f08a24"), func() -> void: open_daily(), Vector2(16, 120), Control.PRESET_TOP_LEFT)
	_side_button(home, "spin", "SPIN", "coin", Color("d63d8e"), func() -> void: open_spin(), Vector2(16, 202), Control.PRESET_TOP_LEFT)
	_side_button(home, "missions", "MISSIONS", "star", Color("2f9e6a"), func() -> void: open_missions(), Vector2(16, 284), Control.PRESET_TOP_LEFT)
	_side_button(home, "pass", "MILL PASS", "gem", Color("7d4cff"), func() -> void: open_pass(), Vector2(16, 366), Control.PRESET_TOP_LEFT)
	_side_button(home, "story", "STORY", "star", Color("8a3fd1"), func() -> void: open_crew(), Vector2(16, 448), Control.PRESET_TOP_LEFT)
	_side_button(home, "shop", "UPGRADES", "bolt", Color("2f6fd6"), func() -> void: open_shop("upgrades"), Vector2(16, 120), Control.PRESET_TOP_RIGHT)
	_side_button(home, "staff", "STAFF", "coin", Color("1f8fb0"), func() -> void: open_shop("staff"), Vector2(16, 202), Control.PRESET_TOP_RIGHT)
	_side_button(home, "style", "GARAGE", "gem", Color("c0486e"), func() -> void: open_garage("fork"), Vector2(16, 284), Control.PRESET_TOP_RIGHT)
	_side_button(home, "ranks", "RANKS", "star", Color("b8860b"), func() -> void: open_ranks(), Vector2(16, 366), Control.PRESET_TOP_RIGHT)
	_side_button(home, "locs", "LOCATIONS", "bolt", Color("0099b8"), func() -> void: open_locations(), Vector2(16, 448), Control.PRESET_TOP_RIGHT)
	var career_lbl := UI.label(home, "", 22, Color("8dffb0"), HORIZONTAL_ALIGNMENT_CENTER, 8)
	career_lbl.name = "CareerLbl"
	UI.place(career_lbl, Control.PRESET_CENTER_TOP, Vector2(0, 246), Vector2(760, 34))
	play_btn = UI.button(home, "PLAY", Color("33b249"), func() -> void: game.goto_map(), 50, Vector2(420, 104))
	UI.place(play_btn, Control.PRESET_CENTER_TOP, Vector2(0, 420), Vector2(420, 104))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	home.add_child(row)
	UI.place(row, Control.PRESET_CENTER_TOP, Vector2(0, 540), Vector2(700, 64))
	UI.button(row, "2P VERSUS", Color("8a3fd1"), func() -> void: game.start_versus(), 26, Vector2(250, 64))
	special_btn = UI.button(row, "DAILY SPECIAL", Color("e0a20e"), func() -> void: open_preshift(int(save.d["unlocked"]), true), 26, Vector2(270, 64))
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 10)
	home.add_child(row2)
	UI.place(row2, Control.PRESET_CENTER_TOP, Vector2(0, 590), Vector2(1060, 50))
	UI.button(row2, "MILL CHAIN", Color("0284c7"), func() -> void: open_mill_chain(), 17, Vector2(158, 50))
	UI.button(row2, "YARN BOOK", Color("7c3aed"), func() -> void: open_yarn_book(0), 17, Vector2(158, 50))
	UI.button(row2, "EVENT", Color("dc2626"), func() -> void: open_weekly_event(), 17, Vector2(138, 50))
	UI.button(row2, "BPH RACE", Color("d97706"), func() -> void: open_bph_leaderboard(), 17, Vector2(148, 50))
	UI.button(row2, "CHAPTERS", Color("2563eb"), func() -> void: open_cliffhangers(), 17, Vector2(148, 50))
	UI.button(row2, "PRESTIGE", Color("eab308"), func() -> void: open_prestige(), 17, Vector2(148, 50))

func refresh_home() -> void:
	var lv := int(save.d["unlocked"])
	play_btn.text = "PLAY  SHIFT %d" % lv
	var cl := home.get_node_or_null("CareerLbl") as Label
	if cl != null:
		var rk: Dictionary = Econ.CAREER_RANKS[save.career_rank_index()]
		var ld := Econ.location_def(save.location())
		cl.text = "RANK: %s  ·  SITE: %s (%s)" % [String(rk["name"]).to_upper(), String(ld["name"]), String(ld["bonus"])]
	special_btn.visible = save.special_available()
	UI.badge(side_btns["daily"], 1 if daily_badge() else 0)
	UI.badge(side_btns["spin"], 1 if save.free_spin_available() else 0)
	UI.badge(side_btns["missions"], save.missions_ready() + save.ach_ready())
	UI.badge(side_btns["pass"], save.pass_ready())
	var cheap := 0
	for u in Econ.UPGRADES:
		var l := save.upg(u["id"])
		if l < int(u["max"]) and Econ.upgrade_cost(u["id"], l) <= save.coins():
			cheap += 1
	UI.badge(side_btns["shop"], cheap)

func show_screen(s: String) -> void:
	screen = s
	home.visible = s == "home"
	map.visible = s == "map"
	shop.visible = s == "shop"
	topbar.visible = s in ["home", "map", "shop", "results"]
	if s == "home":
		refresh_home()
		var t1: Label = (home.get_child(1) as Control).get_meta("t1")
		UI.pop_in(t1)
	if s == "map":
		refresh_map()
	if s == "shop":
		refresh_shop()
	game.ads.show_banner(true)
	game.ads.show_native(s == "shop")
	game.juice.coin_target = coin_target()
	game.juice.gem_target = gem_target()

func hide_all() -> void:
	screen = "none"
	home.visible = false
	map.visible = false
	shop.visible = false
	topbar.visible = false
	clear_modal()
	game.ads.show_banner(true)
	game.ads.show_native(false)

# =============================================================== modal helpers
func clear_modal() -> void:
	for c in modal.get_children():
		c.queue_free()

func _modal(title: String, sz: Vector2, closable := true, offset := Vector2.ZERO) -> VBoxContainer:
	clear_modal()
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.05, 0.14, 0.6)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(bg)
	var p := UI.panel(modal, Color("1b2c52"))
	UI.place(p, Control.PRESET_CENTER, offset, sz)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var hdr := UI.label(v, title, 46, Color("ffd21a"), HORIZONTAL_ALIGNMENT_CENTER, 12)
	hdr.custom_minimum_size = Vector2(0, 56)
	UI.pop_in(p)
	if closable:
		var x := UI.button(modal, "X", Color("d83a2e"), func() -> void: close_modal(), 26, Vector2(58, 58))
		UI.place(x, Control.PRESET_CENTER, offset + Vector2(sz.x * 0.5 - 18, -sz.y * 0.5 + 18), Vector2(58, 58))
	return v

func close_modal() -> void:
	clear_modal()
	if screen == "home":
		refresh_home()
	elif screen == "map":
		refresh_map()

func reward_popup(r: Dictionary, title := "REWARD!", from := Vector2(640, 360)) -> void:
	var parts: Array[String] = []
	if r.has("coins"):
		parts.append("+%s coins" % UI.fmt(float(r["coins"])))
		game.juice.burst("coin", from, 12, game.juice._tick)
	if r.has("gems"):
		parts.append("+%d gems" % int(r["gems"]))
		game.juice.burst("gem", from, 8, game.juice._tick)
	if r.has("boost"):
		parts.append("+%d speed boost" % int(r["boost"]))
	if r.has("skin"):
		parts.append("NEW SKIN: %s" % String(Econ.find_item(Econ.FORK_SKINS, String(r["skin"]))["name"]))
	game.juice.banner(title, "   ".join(parts), Color("ffd21a"), 1.3)
	game.sfx.play("cash")
	game.haptic(40)

# =============================================================== level map
class MapView extends Control:
	var meta: Meta
	var scroll := 0.0
	var vel := 0.0
	var dragging := false
	var press_pos := Vector2.ZERO
	var moved := 0.0
	var last_x := 0.0
	var touch_mode := false
	var font: Font
	var t := 0.0
	const STEP := 150.0
	func node_pos(i: int) -> Vector2:
		return Vector2(140.0 + i * STEP - scroll, size.y * 0.5 + sin(i * 0.75) * size.y * 0.27)
	func max_scroll() -> float:
		return maxf(0.0, 140.0 + (GameConfig.MAX_LEVEL - 1) * STEP + 160.0 - size.x)
	func _process(d: float) -> void:
		t += d
		if not dragging and absf(vel) > 1.0:
			scroll = clampf(scroll - vel * d, 0.0, max_scroll())
			vel *= exp(-d * 4.0)
		queue_redraw()
	func focus(level: int) -> void:
		scroll = clampf(140.0 + (level - 1) * STEP - size.x * 0.5, 0.0, max_scroll())
	func _press(p: Vector2) -> void:
		dragging = true
		press_pos = p
		last_x = p.x
		moved = 0.0
		vel = 0.0
	func _drag(p: Vector2, rel: Vector2) -> void:
		if not dragging:
			return
		scroll = clampf(scroll - rel.x, 0.0, max_scroll())
		moved += absf(rel.x) + absf(rel.y)
		vel = rel.x * 60.0
	func _release(p: Vector2) -> void:
		dragging = false
		if moved < 14.0:
			for i in GameConfig.MAX_LEVEL:
				if node_pos(i).distance_to(p) < 56.0:
					meta.map_tapped(i + 1)
					return
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventScreenTouch:
			touch_mode = true
			var st := e as InputEventScreenTouch
			if st.index != 0:
				return
			if st.pressed:
				_press(st.position)
			else:
				_release(st.position)
			accept_event()
		elif e is InputEventScreenDrag:
			var sd := e as InputEventScreenDrag
			if sd.index == 0:
				_drag(sd.position, sd.relative)
			accept_event()
		elif e is InputEventMouseButton and not touch_mode:
			var mb := e as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_press(mb.position)
				else:
					_release(mb.position)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				scroll = clampf(scroll + 60.0, 0.0, max_scroll())
			elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				scroll = clampf(scroll - 60.0, 0.0, max_scroll())
		elif e is InputEventMouseMotion and not touch_mode:
			var mm := e as InputEventMouseMotion
			if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
				_drag(mm.position, mm.relative)
	func _star(c: Vector2, r: float, on: bool) -> void:
		var sp := PackedVector2Array()
		for k in 10:
			var a := -PI / 2 + k * PI / 5.0
			var rr := r if k % 2 == 0 else r * 0.45
			sp.append(c + Vector2(cos(a), sin(a)) * rr)
		draw_colored_polygon(sp, Color("ffd21a") if on else Color(0.2, 0.22, 0.28, 0.9))
	func _text(p: Vector2, s: String, fs: int, col: Color, w := 200.0) -> void:
		draw_string_outline(font, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_CENTER, w, fs, 8, Color(0.05, 0.08, 0.18))
		draw_string(font, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_CENTER, w, fs, col)
	func _draw() -> void:
		var unlocked := int(meta.save.d["unlocked"])
		var pts := PackedVector2Array()
		for i in GameConfig.MAX_LEVEL:
			pts.append(node_pos(i))
		draw_polyline(pts, Color("5a3d22"), 40.0, true)
		draw_polyline(pts, Color("f1e2bd"), 30.0, true)
		var prog := PackedVector2Array()
		for i in mini(unlocked, GameConfig.MAX_LEVEL):
			prog.append(node_pos(i))
		if prog.size() > 1:
			draw_polyline(prog, Color("8de06a"), 14.0, true)
		for i in GameConfig.MAX_LEVEL:
			var lv := i + 1
			var p := node_pos(i)
			if p.x < -100 or p.x > size.x + 100:
				continue
			var boss := Econ.is_boss(lv)
			var r := 54.0 if boss else 42.0
			var col := Color("6b7280")
			if lv < unlocked or meta.save.stars_of(lv) > 0:
				col = Color("2fa84f")
			if lv == unlocked:
				col = Color("ffb21a")
				draw_circle(p, r + 12.0 + 5.0 * sin(t * 5.0), Color(1, 0.85, 0.2, 0.35))
			if boss and lv >= unlocked:
				col = Color("d83a2e") if lv == unlocked else Color("7a3a3a")
			draw_circle(p + Vector2(0, 6), r, Color(0, 0, 0, 0.35))
			draw_circle(p, r, col.darkened(0.25))
			draw_circle(p, r - 6.0, col)
			draw_circle(p + Vector2(-r * 0.3, -r * 0.35), r * 0.18, Color(1, 1, 1, 0.35))
			if lv > unlocked:
				_text(p + Vector2(0, 12), str(lv), 30, Color(0.85, 0.87, 0.9))
			else:
				_text(p + Vector2(0, 14), str(lv), 38, Color.WHITE)
			if boss:
				_text(p + Vector2(0, -r - 14), "BOSS", 26, Color("ff6a5a"))
			var si := Econ.station_unlocked_at(lv)
			if si >= 0:
				_text(p + Vector2(0, -r - (40 if boss else 14)), "NEW: " + String(Econ.STATIONS[si]["name"]), 20, Color("7fe8ff"), 240)
			var sc := meta.save.stars_of(lv)
			for k in 3:
				_star(p + Vector2(-26 + k * 26, r + 18), 12.0, k < sc)
			if lv % 10 == 1:
				var ch := (lv - 1) / 10 + 1
				var names := ["THE BALE YARD", "THE CARD ROOM", "SPINNING STARTS", "ROTOR RUSH", "AIR-JET AGE", "TEXTILE TYCOON"]
				_text(Vector2(p.x + 40, 40), "CHAPTER %d: %s" % [ch, names[(ch - 1) % names.size()]], 28, Color("ffd21a"), 520)

var mapview: MapView

func _build_map() -> void:
	map = Control.new()
	map.set_anchors_preset(Control.PRESET_FULL_RECT)
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.visible = false
	root.add_child(map)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.08, 0.2, 0.45)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(bg)
	mapview = MapView.new()
	mapview.meta = self
	mapview.font = load("res://fonts/LilitaOne-Regular.ttf") as Font
	mapview.mouse_filter = Control.MOUSE_FILTER_STOP
	map.add_child(mapview)
	mapview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mapview.offset_top = 74
	mapview.offset_bottom = -104
	var back := UI.button(map, "BACK", Color("5b6b85"), func() -> void: game.goto_menu(), 24, Vector2(130, 54))
	UI.place(back, Control.PRESET_TOP_RIGHT, Vector2(112, 12), Vector2(130, 54))

func refresh_map() -> void:
	await get_tree().process_frame
	mapview.focus(int(save.d["unlocked"]))

func map_tapped(lv: int) -> void:
	if lv > int(save.d["unlocked"]):
		toast("Finish shift %d to unlock!" % (lv - 1))
		game.sfx.play("fail", 1.3, -6.0)
		return
	open_preshift(lv)

func open_preshift(lv: int, special := false) -> void:
	var c := Econ.level_config(lv)
	var title := ("BOSS SHIFT %d" if c["boss"] else "SHIFT %d") % lv
	if special:
		title = "DAILY SPECIAL SHIFT"
	var v := _modal(title, Vector2(720, 560))
	var nm := UI.label(v, String(c["name"]) + ("   x3 COINS + 10 GEMS" if special else ""), 32, Color("ffffff"))
	nm.custom_minimum_size = Vector2(0, 40)
	var info := "Goal:  %s kg of fibre\nTime:  %s      Bale slots:  %d\nMill stations running:  %d / 7" % [UI.fmt(float(c["quota"])), "Training" if c["tutorial"] else "%d:%02d" % [int(c["time"]) / 60, int(c["time"]) % 60], int(c["slots"]), int(c["stations"])]
	if c["boss"]:
		info += "\nBOSS: double chaos events, big rewards!"
	var si := Econ.station_unlocked_at(lv)
	if si >= 0:
		info += "\nNEW STATION: " + String(Econ.STATIONS[si]["name"]) + "!"
	var il := UI.label(v, info, 24, Color("cfe0ff"))
	il.custom_minimum_size = Vector2(0, 150)
	var modes := HBoxContainer.new()
	modes.alignment = BoxContainer.ALIGNMENT_CENTER
	modes.add_theme_constant_override("separation", 12)
	v.add_child(modes)
	var solo_b: Button
	var coop_b: Button
	solo_b = UI.button(modes, "SOLO", Color("2f6fd6") if not coop else Color("4a5568"), func() -> void:
		coop = false
		open_preshift(lv, special), 24, Vector2(200, 56))
	coop_b = UI.button(modes, "2P CO-OP", Color("2f6fd6") if coop else Color("4a5568"), func() -> void:
		coop = true
		open_preshift(lv, special), 24, Vector2(200, 56))
	var boost_row := HBoxContainer.new()
	boost_row.alignment = BoxContainer.ALIGNMENT_CENTER
	boost_row.add_theme_constant_override("separation", 12)
	v.add_child(boost_row)
	var nb := int(save.d["boosts"])
	if game.pending_boost:
		UI.label(boost_row, "SPEED BOOST ACTIVE  +40%", 26, Color("8dffb0"))
	elif nb > 0:
		UI.icon_button(boost_row, "bolt", "USE BOOST (%d)" % nb, Color("8a5cff"), func() -> void:
			save.d["boosts"] = nb - 1
			game.pending_boost = true
			open_preshift(lv, special), 22, Vector2(320, 60))
	else:
		UI.icon_button(boost_row, "ad", "SPEED BOOST +40%", Color("8a5cff"), func() -> void:
			_rewarded("boost:%d:%d" % [lv, 1 if special else 0]), 22, Vector2(340, 60))
	var nr := int(save.d["rush_boosts"])
	if nr > 0 and not c["tutorial"]:
		if game.pending_rush:
			UI.label(v, "MILL RUSH BOOST READY - the shift starts in RUSH!", 22, Color("ffd21a"))
		else:
			UI.icon_button(v, "bolt", "START IN MILL RUSH (%d left)" % nr, Color("e0892a"), func() -> void:
				game.pending_rush = true
				open_preshift(lv, special), 22, Vector2(460, 56)).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if c.get("showdown", false) and not special:
		UI.label(v, "RIVAL SHOWDOWN vs %s - beat them for a trophy!" % Econ.showdown_rival(lv), 22, Color("ff8aa0"))
	if Story.rui_active(lv) and not special and not c["tutorial"]:
		if game.spy_shield:
			UI.label(v, "BIA IS WATCHING RUI - his first trick will be blocked!", 22, Color("ff8fc8"))
		else:
			UI.icon_button(v, "ad", "SPY ON RUI: block his first trick", Color("8a3fd1"), func() -> void:
				_rewarded("spy:%d:%d" % [lv, 1 if special else 0]), 22, Vector2(460, 58)).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var go := UI.button(v, "START!", Color("33b249"), func() -> void:
		clear_modal()
		game.start_level(lv, {"coop": coop, "special": special}), 40, Vector2(300, 80))
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	solo_b = solo_b
	coop_b = coop_b

# =============================================================== shop
func _build_shop() -> void:
	shop = Control.new()
	shop.set_anchors_preset(Control.PRESET_FULL_RECT)
	shop.visible = false
	root.add_child(shop)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.07, 0.17, 0.82)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	shop.add_child(bg)
	var back := UI.button(shop, "BACK", Color("5b6b85"), func() -> void: game.goto_menu(), 24, Vector2(130, 54))
	UI.place(back, Control.PRESET_TOP_RIGHT, Vector2(112, 12), Vector2(130, 54))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	shop.add_child(tabs)
	UI.place(tabs, Control.PRESET_TOP_LEFT, Vector2(24, 80), Vector2(800, 60))
	for k in [["upgrades", "UPGRADES"], ["staff", "STAFF"], ["style", "STYLE"]]:
		var key: String = k[0]
		var b := UI.button(tabs, String(k[1]), Color("2f6fd6"), func() -> void:
			shop_tab = key
			refresh_shop(), 24, Vector2(200, 56))
		shop_tabs[key] = b
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shop.add_child(sc)
	UI.place(sc, Control.PRESET_TOP_LEFT, Vector2(24, 150), Vector2(810, 560))
	shop_list = VBoxContainer.new()
	shop_list.add_theme_constant_override("separation", 10)
	shop_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(shop_list)
	var side := UI.panel(shop, Color("22386a"))
	UI.place(side, Control.PRESET_TOP_LEFT, Vector2(852, 150), Vector2(404, 300))
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 10)
	side.add_child(sv)
	UI.label(sv, "FREE GEMS!", 36, Color("9fe0ff"))
	UI.label(sv, "Watch a short video\nand get 5 gems", 22, Color("ffffff"))
	UI.icon_button(sv, "ad", "WATCH  +5", Color("33b249"), func() -> void:
		if game.ads.now_s() - free_gem_time < 120.0:
			toast("Next free gems in %d s" % int(120.0 - (game.ads.now_s() - free_gem_time)))
			return
		_rewarded("freegems"), 26, Vector2(300, 70))

func open_shop(tab: String) -> void:
	shop_tab = tab
	game.show_meta_screen("shop")

func _card(parent: Control, title: String, sub: String, col: Color, icon := "") -> HBoxContainer:
	var p := UI.panel(parent, Color("1f335f"), 18)
	p.custom_minimum_size = Vector2(780, 96)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	var sw := UI.TileIcon.new(icon, col, 64.0)
	h.add_child(sw)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	UI.label(v, title, 28, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	UI.label(v, sub, 19, Color("b8c8e8"), HORIZONTAL_ALIGNMENT_LEFT, 4)
	return h

func refresh_shop() -> void:
	for k in shop_tabs.keys():
		var b: Button = shop_tabs[k]
		b.modulate = Color.WHITE if k == shop_tab else Color(0.6, 0.65, 0.75)
	for c in shop_list.get_children():
		c.queue_free()
	match shop_tab:
		"upgrades":
			var ucols := [Color("f8b814"), Color("2f9ee0"), Color("8a5cff"), Color("e8620c"), Color("33b249"), Color("d4322a"), Color("ff6fb5"), Color("ffd21a")]
			var i := 0
			for u in Econ.UPGRADES:
				var id: String = u["id"]
				var l := save.upg(id)
				var mx := int(u["max"])
				var h := _card(shop_list, "%s   Lv %d/%d" % [u["name"], l, mx], String(u["desc"]), ucols[i % ucols.size()], String(u["id"]))
				i += 1
				if l >= mx:
					UI.label(h, "MAX", 30, Color("8dffb0")).custom_minimum_size = Vector2(190, 60)
				else:
					var cost := Econ.upgrade_cost(id, l)
					var b := UI.icon_button(h, "coin", UI.fmt(cost), Color("33b249"), func() -> void: buy_upgrade(id), 26, Vector2(190, 64))
					b.disabled = save.coins() < cost
		"staff":
			var built := save.stations_built()
			for w in Econ.WORKERS:
				var id2: String = w["id"]
				var l2 := save.worker(id2)
				var si := Econ.station_index(id2)
				var locked := si >= 0 and si >= built
				var sub := String(w["desc"]) + "   +%d coins/min each level" % int(w["value"])
				if locked:
					sub = "Station opens at shift %d" % int(Econ.STATIONS[si]["unlock"])
				var h2 := _card(shop_list, "%s   %s" % [w["name"], ("Lv %d" % l2) if l2 > 0 else "NOT HIRED"], sub, Color("ff7a1a") if l2 > 0 else Color("566070"), "worker")
				if locked:
					UI.label(h2, "LOCKED", 26, Color("a0a8b8")).custom_minimum_size = Vector2(190, 60)
				else:
					var cost2 := Econ.worker_cost(id2, l2)
					var b2 := UI.icon_button(h2, "coin", ("HIRE " if l2 == 0 else "") + UI.fmt(cost2), Color("33b249"), func() -> void: hire(id2), 24, Vector2(190, 64))
					b2.disabled = save.coins() < cost2
		"style":
			var sub_tabs := HBoxContainer.new()
			sub_tabs.add_theme_constant_override("separation", 10)
			shop_list.add_child(sub_tabs)
			for k in [["fork", "FORKLIFTS"], ["outfit", "OUTFITS"], ["theme", "MILL THEMES"]]:
				var key: String = k[0]
				var sb := UI.button(sub_tabs, String(k[1]), Color("c0486e") if key == style_tab else Color("4a5568"), func() -> void:
					style_tab = key
					refresh_shop(), 22, Vector2(220, 52))
				sb = sb
			var list: Array = Econ.FORK_SKINS
			if style_tab == "outfit":
				list = Econ.OUTFITS
			elif style_tab == "theme":
				list = Econ.THEMES
			var gb := UI.button(shop_list, "OPEN THE GARAGE  -  skins, horns & mill themes with live preview", Color("c0486e"), func() -> void: open_garage(style_tab if style_tab != "outfit" else "fork"), 22, Vector2(780, 64))
			gb = gb
			for it in list:
				_style_card(style_tab, it)

func _style_card(kind: String, it: Dictionary) -> void:
	var id: String = it["id"]
	var col := Color("888888")
	if it.has("body"):
		col = Color(String(it["body"]))
	elif it.has("vest"):
		col = Color(String(it["vest"]))
	else:
		col = [Color("6fb8ff"), Color("ffb070"), Color("2a3d72"), Color("e8f4ff"), Color("ffb3d1")][int(it["sky"])]
	var cost: Dictionary = it["cost"]
	var owned := save.owns(kind, id)
	var sub := "Owned" if owned else ""
	if not owned:
		if cost.has("gems"):
			sub = "%d gems" % int(cost["gems"])
		elif cost.has("ads"):
			sub = "Watch %d videos  (%d/%d)" % [int(cost["ads"]), int((save.d["ad_progress"] as Dictionary).get(id, 0)), int(cost["ads"])]
		elif cost.has("level"):
			sub = "Reach shift %d" % int(cost["level"])
	var h := _card(shop_list, String(it["name"]), sub, col, kind)
	var equipped: bool = String(save.d["equip"][kind]) == id
	if equipped:
		UI.label(h, "EQUIPPED", 24, Color("8dffb0")).custom_minimum_size = Vector2(190, 60)
	elif owned:
		UI.button(h, "EQUIP", Color("2f6fd6"), func() -> void:
			save.d["equip"][kind] = id
			save.save_game()
			game.on_style_changed()
			refresh_shop(), 24, Vector2(190, 64))
	elif cost.has("gems"):
		var b := UI.icon_button(h, "gem", str(int(cost["gems"])), Color("33b249"), func() -> void:
			if save.spend(0, int(cost["gems"])):
				save.give_skin(kind, id)
				save.d["equip"][kind] = id
				save.save_game()
				game.sfx.play("unlock")
				game.juice.confetti(Vector2(640, 300), 60)
				game.on_style_changed()
				refresh_shop(), 24, Vector2(190, 64))
		b.disabled = save.gems() < int(cost["gems"])
	elif cost.has("ads"):
		UI.icon_button(h, "ad", "WATCH", Color("8a5cff"), func() -> void: _rewarded("skin:%s:%s" % [kind, id]), 24, Vector2(190, 64))
	elif cost.has("level"):
		if int(save.d["unlocked"]) >= int(cost["level"]):
			UI.button(h, "CLAIM", Color("33b249"), func() -> void:
				save.give_skin(kind, id)
				save.save_game()
				game.sfx.play("unlock")
				refresh_shop(), 24, Vector2(190, 64))
		else:
			UI.label(h, "LOCKED", 24, Color("a0a8b8")).custom_minimum_size = Vector2(190, 60)

func buy_upgrade(id: String) -> void:
	var l := save.upg(id)
	var d := Econ.upgrade_def(id)
	if l >= int(d["max"]):
		return
	var cost := Econ.upgrade_cost(id, l)
	if not save.spend(cost):
		toast("Not enough coins - play shifts or watch for free gems!")
		return
	save.set_upg(id, l + 1)
	save.save_game()
	game.sfx.play("levelup")
	game.haptic(25)
	game.juice.pop("LEVEL UP!", Vector2(420, 330), Color("8dffb0"), 54)
	if (l + 1) % 5 == 0:
		game.juice.banner("MILESTONE!", "%s level %d - big boost!" % [d["name"], l + 1], Color("ffd21a"), 1.2)
		game.juice.confetti(Vector2(420, 300), 70)
	refresh_shop()

func hire(id: String) -> void:
	var l := save.worker(id)
	var cost := Econ.worker_cost(id, l)
	if not save.spend(cost):
		toast("Not enough coins!")
		return
	save.set_worker(id, l + 1)
	save.save_game()
	game.sfx.play("cash")
	game.juice.pop("HIRED!" if l == 0 else "PROMOTED!", Vector2(420, 330), Color("ffd21a"), 54)
	game.juice.confetti(Vector2(420, 300), 50)
	refresh_shop()


# =============================================================== daily calendar
# v2.2 Daily Rewards: 7-day login streak + daily luck wheel on one screen
var daily_streak_row: GridContainer

func daily_badge() -> bool:
	return save.login_available() or save.free_spin_available()

func open_daily() -> void:
	var v := _modal("DAILY REWARDS", Vector2(1220, 650))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(body)
	# ---- left: streak calendar
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	body.add_child(left)
	var day := save.streak_index()
	var avail := save.login_available()
	var broken := avail and save.streak_broken() and int(save.d["login_day"]) > 0
	UI.label(left, "LOGIN STREAK  -  DAY %d / 7" % (day + 1 if avail else maxi(1, day)), 26, Color("ffe14a"))
	if broken:
		UI.label(left, "Streak reset - you missed a day!", 18, Color("ff9a8a"))
	else:
		UI.label(left, "Come back every day - Day 7 is HUGE!", 18, Color("b8c8e8"))
	daily_streak_row = GridContainer.new()
	daily_streak_row.columns = 4
	daily_streak_row.add_theme_constant_override("h_separation", 8)
	daily_streak_row.add_theme_constant_override("v_separation", 8)
	left.add_child(daily_streak_row)
	for i in 7:
		var r: Dictionary = Econ.LOGIN[i]
		var col := Color("2a4478")
		if i < day or (i == day and not avail):
			col = Color("2f7a4a")
		elif i == day and avail:
			col = Color("e09a14")
		if i == 6 and not (i < day):
			col = col.lerp(Color("b8860b"), 0.5)
		var pnl := UI.panel(daily_streak_row, col, 16)
		pnl.custom_minimum_size = Vector2(132, 150) if i < 6 else Vector2(132, 150)
		var pv := VBoxContainer.new()
		pv.alignment = BoxContainer.ALIGNMENT_CENTER
		pv.add_theme_constant_override("separation", 0)
		pnl.add_child(pv)
		UI.label(pv, "DAY %d" % (i + 1), 20, Color.WHITE)
		var ic := UI.Icon.new("coin" if r.has("coins") and not r.has("skin") else ("gem" if not r.has("skin") else "star"), 42)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pv.add_child(ic)
		var amount := ""
		if r.has("coins") and not r.has("skin"):
			amount = UI.fmt(float(r["coins"]))
		elif r.has("gems") and not r.has("skin"):
			amount = "%d gems" % int(r["gems"])
		else:
			amount = "MEGA PRIZE"
		UI.label(pv, amount, 20, Color("ffe14a"))
		if r.has("rush"):
			UI.label(pv, "+%d RUSH" % int(r["rush"]), 15, Color("ff9ad8"))
		if r.has("skin"):
			UI.label(pv, "GOLD SKIN", 15, Color("ffd21a"))
		if i < day or (i == day and not avail):
			UI.label(pv, "CLAIMED", 14, Color("b8ffcc"))
		if i == day and avail:
			UI.pop_in(pnl, 0.1)
	var b := UI.button(left, "CLAIM DAY %d!" % (day + 1) if avail else "COME BACK TOMORROW", Color("33b249") if avail else Color("4a5568"), func() -> void:
		if not save.login_available():
			return
		var r2 := save.claim_login()
		save.save_game()
		game.sfx.play("unlock")
		game.juice.confetti(Vector2(380, 360), 70)
		reward_popup(r2, "DAY %d BONUS!" % ((int(save.d["login_day"]) - 1) % 7 + 1))
		open_daily(), 28, Vector2(420, 66))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if int(save.d["rush_boosts"]) > 0:
		UI.label(left, "Mill Rush boosts: %d  (use one before a shift)" % int(save.d["rush_boosts"]), 18, Color("ff9ad8"))
	# ---- right: luck wheel
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	body.add_child(right)
	UI.label(right, "DAILY LUCK WHEEL", 26, Color("ffe14a"))
	spinning = false
	wheel = SpinWheel.new()
	wheel.font = load("res://fonts/LilitaOne-Regular.ttf") as Font
	wheel.sfx = game.sfx
	wheel.custom_minimum_size = Vector2(380, 380)
	wheel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	right.add_child(wheel)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_child(row)
	if save.free_spin_available():
		UI.button(row, "FREE SPIN!", Color("33b249"), func() -> void: do_spin(true), 30, Vector2(300, 70))
	elif save.ad_spins_left() > 0:
		UI.icon_button(row, "ad", "WATCH AD: EXTRA SPIN (%d/3)" % save.ad_spins_left(), Color("8a5cff"), func() -> void: _rewarded("spin"), 22, Vector2(420, 70))
	else:
		UI.label(row, "All spins used - back tomorrow!", 24, Color("cfe0ff"))

# =============================================================== lucky spin
class SpinWheel extends Control:
	var angle := 0.0
	var font: Font
	var last_seg := -1
	var sfx: Sfx
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 12.0
		draw_circle(c + Vector2(0, 8), r + 12, Color(0, 0, 0, 0.35))
		draw_circle(c, r + 12, Color("ffd21a"))
		var n := Econ.SPIN.size()
		for i in n:
			var a0 := angle + i * TAU / n
			var a1 := a0 + TAU / n
			var pts := PackedVector2Array([c])
			for k in 13:
				var a := lerpf(a0, a1, k / 12.0)
				pts.append(c + Vector2(cos(a), sin(a)) * r)
			draw_colored_polygon(pts, Color(String(Econ.SPIN[i]["col"])))
			var am := (a0 + a1) * 0.5
			draw_set_transform(c + Vector2(cos(am), sin(am)) * r * 0.62, am + PI / 2, Vector2.ONE)
			var lab := String(Econ.SPIN[i]["label"])
			draw_string_outline(font, Vector2(-70, 10), lab, HORIZONTAL_ALIGNMENT_CENTER, 140, 26, 7, Color(0.1, 0.1, 0.2))
			draw_string(font, Vector2(-70, 10), lab, HORIZONTAL_ALIGNMENT_CENTER, 140, 26, Color.WHITE)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for i in 16:
			var a2 := angle + i * TAU / 16.0
			draw_circle(c + Vector2(cos(a2), sin(a2)) * (r + 6), 4.0, Color.WHITE)
		draw_circle(c, 36, Color("ffffff"))
		draw_circle(c, 28, Color("e8392c"))
		var tip := c + Vector2(0, -r + 18)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-22, -44), tip + Vector2(22, -44)]), Color("ffffff"))
		draw_colored_polygon(PackedVector2Array([tip + Vector2(0, -6), tip + Vector2(-15, -38), tip + Vector2(15, -38)]), Color("e8392c"))
	func set_angle(a: float) -> void:
		angle = a
		var seg := int(floor(fposmod(-PI / 2 - angle, TAU) / (TAU / Econ.SPIN.size())))
		if seg != last_seg:
			last_seg = seg
			if sfx:
				sfx.play("tick", 1.0, -4.0)
		queue_redraw()

var wheel: SpinWheel
var spinning := false

func open_spin() -> void:
	open_daily()

func _open_spin_old() -> void:
	var v := _modal("LUCKY SPIN", Vector2(640, 640))
	wheel = SpinWheel.new()
	wheel.font = load("res://fonts/LilitaOne-Regular.ttf") as Font
	wheel.sfx = game.sfx
	wheel.custom_minimum_size = Vector2(420, 420)
	wheel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(wheel)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	if save.free_spin_available():
		UI.button(row, "FREE SPIN!", Color("33b249"), func() -> void: do_spin(true), 32, Vector2(300, 76))
	elif save.ad_spins_left() > 0:
		UI.icon_button(row, "ad", "SPIN AGAIN (%d left)" % save.ad_spins_left(), Color("8a5cff"), func() -> void: _rewarded("spin"), 26, Vector2(380, 76))
	else:
		UI.label(row, "Come back tomorrow for more spins!", 26, Color("cfe0ff"))

func do_spin(free: bool) -> void:
	if spinning or wheel == null or not is_instance_valid(wheel):
		return
	spinning = true
	save.use_spin(free)
	save.mission_event("spin", 1)
	var idx := Econ.spin_pick(randf())
	var n := Econ.SPIN.size()
	var target := -PI / 2 - (idx + 0.5) * TAU / n + randf_range(-0.3, 0.3) * TAU / n
	while target < wheel.angle + TAU * 5.0:
		target += TAU
	var tw := wheel.create_tween()
	tw.tween_method(wheel.set_angle, wheel.angle, target, 1.4).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		spinning = false
		var r: Dictionary = Econ.SPIN[idx]
		var g := {}
		for k in ["coins", "gems", "boost", "rush"]:
			if r.has(k):
				g[k] = r[k]
		save.grant(g)
		save.save_game()
		game.sfx.play("spin_win")
		if idx == 7:
			game.juice.confetti(Vector2(640, 260), 140)
		reward_popup(g, "JACKPOT!" if idx == 7 else "YOU WON!")
		open_daily())

# =============================================================== missions + achievements
func open_missions(tab := "missions") -> void:
	var v := _modal("MISSIONS" if tab == "missions" else "ACHIEVEMENTS", Vector2(900, 600))
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 12)
	v.add_child(tabs)
	var bm := UI.button(tabs, "DAILY", Color("2f9e6a") if tab == "missions" else Color("4a5568"), func() -> void: open_missions("missions"), 20, Vector2(180, 50))
	UI.badge(bm, save.missions_ready())
	var bw := UI.button(tabs, "WEEKLY", Color("2f9e6a") if tab == "weekly" else Color("4a5568"), func() -> void: open_missions("weekly"), 20, Vector2(180, 50))
	var ba := UI.button(tabs, "ACHIEVEMENTS", Color("2f9e6a") if tab == "ach" else Color("4a5568"), func() -> void: open_missions("ach"), 20, Vector2(200, 50))
	UI.badge(ba, save.ach_ready())
	var bc := UI.button(tabs, "COLLECTION", Color("2f9e6a") if tab == "coll" else Color("4a5568"), func() -> void: open_missions("coll"), 20, Vector2(190, 50))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(840, 420)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	sc.add_child(list)
	if tab == "weekly":
		save.ensure_weekly_goals()
		var warr: Array = save.d["weekly_goals"]
		for i in warr.size():
			var wg: Dictionary = warr[i]
			var row := UI.panel(list, Color("203258"), 16)
			row.custom_minimum_size = Vector2(0, 82)
			var hb := HBoxContainer.new()
			hb.set_anchors_preset(Control.PRESET_FULL_RECT)
			hb.offset_left = 18; hb.offset_right = -18
			row.add_child(hb)
			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_child(vb)
			UI.label(vb, String(wg["text"]), 22, Color("ffffff"), HORIZONTAL_ALIGNMENT_LEFT)
			UI.label(vb, "%d / %d" % [int(wg["got"]), int(wg["need"])], 18, Color("8dffb0"), HORIZONTAL_ALIGNMENT_LEFT)
			var idx := i
			if bool(wg["done"]):
				UI.label(hb, "DONE", 22, Color("8dffb0"))
			elif int(wg["got"]) >= int(wg["need"]):
				UI.button(hb, "CLAIM", Color("33b249"), func() -> void:
					save.claim_weekly(idx); save.save_game(); open_missions("weekly"), 20, Vector2(140, 54))
			else:
				var rw: Dictionary = wg["reward"]
				UI.label(hb, "$%d + %dG" % [int(rw.get("coins", 0)), int(rw.get("gems", 0))], 18, Color("ffd21a"))
	elif tab == "coll":
		var rk_i := save.career_rank_index()
		var rk: Dictionary = Econ.CAREER_RANKS[rk_i]
		UI.label(list, "CAREER RANK: %s (+%d%% wage)" % [String(rk["name"]).to_upper(), int(round(float(rk["wage_bonus"]) * 100.0))], 22, Color("ffd21a"), HORIZONTAL_ALIGNMENT_LEFT)
		UI.label(list, "LOCATION BADGES (%d / %d)" % [(save.d.get("loc_badges", []) as Array).size(), Econ.LOCATIONS.size()], 20, Color("7fe8ff"), HORIZONTAL_ALIGNMENT_LEFT)
		for ld in Econ.LOCATIONS:
			var lid := String(ld["id"])
			var got := (save.d.get("loc_badges", []) as Array).has(lid)
			var claimed := (save.d.get("loc_badges_claimed", []) as Array).has(lid)
			var row := UI.panel(list, Color("203a52") if got else Color("1c2640"), 14)
			row.custom_minimum_size = Vector2(0, 60)
			var hb := HBoxContainer.new()
			hb.set_anchors_preset(Control.PRESET_FULL_RECT)
			hb.offset_left = 16; hb.offset_right = -16
			row.add_child(hb)
			var lb := UI.label(hb, "%s  —  %s" % [String(ld["name"]), "EARNED" if got else "Complete a shift here"], 19, Color("ffffff") if got else Color("94a3b8"), HORIZONTAL_ALIGNMENT_LEFT)
			lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if got and not claimed:
				UI.button(hb, "+10 GEMS", Color("33b249"), func() -> void:
					(save.d["loc_badges_claimed"] as Array).append(lid); save.add_gems(10); save.save_game(); open_missions("coll"), 18, Vector2(140, 44))
			elif claimed:
				UI.label(hb, "CLAIMED", 18, Color("8dffb0"))
		UI.label(list, "YARN COLLECTION (%d / %d)" % [(save.d.get("yarns_collected", []) as Array).size(), Econ.YARN_COLLECTION.size()], 20, Color("ffd21a"), HORIZONTAL_ALIGNMENT_LEFT)
		for yc in Econ.YARN_COLLECTION:
			var yid := String(yc["id"])
			var got := (save.d.get("yarns_collected", []) as Array).has(yid)
			var claimed := (save.d.get("yarns_claimed", []) as Array).has(yid)
			var row := UI.panel(list, Color("203a52") if got else Color("1c2640"), 14)
			row.custom_minimum_size = Vector2(0, 56)
			var hb := HBoxContainer.new()
			hb.set_anchors_preset(Control.PRESET_FULL_RECT)
			hb.offset_left = 16; hb.offset_right = -16
			row.add_child(hb)
			var lb := UI.label(hb, "%s  (€%.2f/kg)" % [String(yc["name"]), float(yc["eur_kg"])], 18, Color("ffffff") if got else Color("94a3b8"), HORIZONTAL_ALIGNMENT_LEFT)
			lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if got and not claimed:
				var g_amt := int(yc["gems"])
				UI.button(hb, "+%d GEMS" % g_amt, Color("33b249"), func() -> void:
					(save.d["yarns_claimed"] as Array).append(yid); save.add_gems(g_amt); save.save_game(); open_missions("coll"), 18, Vector2(130, 42))
			elif claimed:
				UI.label(hb, "CLAIMED", 17, Color("8dffb0"))
	elif tab == "missions":
		save.ensure_missions()
		var ms: Array = save.d["missions"]
		for i in ms.size():
			var m: Dictionary = ms[i]
			var rw: Dictionary = m["reward"]
			var rtxt := ("+%d coins" % int(rw["coins"])) if rw.has("coins") else ("+%d gems" % int(rw["gems"]))
			var h := _card(list, String(m["text"]), "%d / %d      Reward: %s" % [int(m["p"]), int(m["n"]), rtxt], Color("2f9e6a") if m["done"] else Color("3a4a6a"), "check")
			(h.get_parent() as Control).mouse_filter = Control.MOUSE_FILTER_PASS
			if m["claimed"]:
				UI.label(h, "DONE", 26, Color("8dffb0")).custom_minimum_size = Vector2(170, 60)
			elif m["done"]:
				var mi := i
				UI.button(h, "CLAIM", Color("33b249"), func() -> void:
					var mm: Dictionary = save.d["missions"][mi]
					mm["claimed"] = true
					save.grant(mm["reward"])
					save.d["pass_xp"] = int(save.d["pass_xp"]) + 40
					save.save_game()
					reward_popup(mm["reward"], "MISSION COMPLETE!")
					open_missions("missions"), 24, Vector2(170, 60))
			else:
				var pb := ProgressBar.new()
				pb.custom_minimum_size = Vector2(170, 26)
				pb.max_value = float(m["n"])
				pb.value = float(m["p"])
				pb.show_percentage = false
				h.add_child(pb)
		UI.label(list, "New missions every day!  Each mission also gives +40 Mill Pass XP.", 20, Color("b8c8e8"))
	else:
		for a in Econ.ACHIEVEMENTS:
			var id: String = a["id"]
			var claimed := int((save.d["ach"] as Dictionary).get(id, 0))
			var tier := mini(claimed, 2)
			var goal := float(a["steps"][tier])
			var val := save.ach_value(id)
			var h2 := _card(list, "%s  %s" % [a["name"], ["I", "II", "III"][tier]], "%s / %s      Reward: %d gems" % [UI.fmt(minf(val, goal)), UI.fmt(goal), int(a["gems"][tier])], [Color("cd7f32"), Color("c0c0c0"), Color("ffd700")][tier], "trophy")
			(h2.get_parent() as Control).mouse_filter = Control.MOUSE_FILTER_PASS
			if claimed >= 3:
				UI.label(h2, "COMPLETE", 24, Color("8dffb0")).custom_minimum_size = Vector2(170, 60)
			elif val >= goal:
				UI.button(h2, "CLAIM", Color("33b249"), func() -> void:
					var g := save.claim_ach(id)
					save.save_game()
					reward_popup({"gems": g}, "ACHIEVEMENT!")
					open_missions("ach"), 24, Vector2(170, 60))
			else:
				var pb2 := ProgressBar.new()
				pb2.custom_minimum_size = Vector2(170, 26)
				pb2.max_value = goal
				pb2.value = val
				pb2.show_percentage = false
				h2.add_child(pb2)

# =============================================================== mill pass
func open_pass() -> void:
	var v := _modal("MILL PASS  -  FREE REWARD TRACK", Vector2(1100, 560))
	var tier := save.pass_tier()
	UI.label(v, "Tier %d   (%d%% to next)   Earn XP by finishing shifts, stars and missions" % [tier, int(save.pass_progress() * 100.0)], 22, Color("cfe0ff"))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1040, 380)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	sc.add_child(row)
	for i in 30:
		var r := Econ.pass_reward(i)
		var reached := i < tier
		var p := UI.panel(row, Color("2f7a4a") if reached else Color("2a3a5e"), 16)
		p.mouse_filter = Control.MOUSE_FILTER_PASS
		p.custom_minimum_size = Vector2(150, 360)
		var pv := VBoxContainer.new()
		pv.alignment = BoxContainer.ALIGNMENT_CENTER
		pv.add_theme_constant_override("separation", 6)
		p.add_child(pv)
		UI.label(pv, "TIER %d" % (i + 1), 24, Color.WHITE)
		var ic := UI.Icon.new("gem" if r.has("gems") else "coin", 56)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pv.add_child(ic)
		UI.label(pv, UI.fmt(float(r.get("coins", r.get("gems", 0)))), 28, Color("ffe14a"))
		var ti := i
		if (save.d["pass_claimed"] as Array).has(i):
			UI.label(pv, "CLAIMED", 20, Color("b8ffcc"))
		elif reached:
			UI.button(pv, "CLAIM", Color("33b249"), func() -> void:
				(save.d["pass_claimed"] as Array).append(ti)
				var rr := Econ.pass_reward(ti)
				var g := {}
				for k in ["coins", "gems"]:
					if rr.has(k):
						g[k] = rr[k]
				save.grant(g)
				save.save_game()
				reward_popup(g, "TIER %d!" % (ti + 1))
				open_pass(), 22, Vector2(130, 52))
		else:
			var lk := UI.Icon.new("lock", 40)
			lk.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			pv.add_child(lk)
		if r.has("ad_bonus"):
			var ab: Dictionary = r["ad_bonus"]
			UI.label(pv, "BONUS +%d gems" % int(ab["gems"]), 18, Color("d0b8ff"))
			if (save.d["pass_ad_claimed"] as Array).has(i):
				UI.label(pv, "GOT IT", 18, Color("b8ffcc"))
			elif reached:
				UI.icon_button(pv, "ad", "GET", Color("8a5cff"), func() -> void: _rewarded("pass:%d" % ti), 20, Vector2(130, 50))

# =============================================================== ranks
func open_ranks(tab := "weekly") -> void:
	var v := _modal("LEADERBOARD", Vector2(900, 620))
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 12)
	v.add_child(tabs)
	UI.button(tabs, "THIS WEEK", Color("b8860b") if tab == "weekly" else Color("4a5568"), func() -> void: open_ranks("weekly"), 22, Vector2(220, 52))
	UI.button(tabs, "MY BESTS", Color("b8860b") if tab != "weekly" else Color("4a5568"), func() -> void: open_ranks("bests"), 22, Vector2(220, 52))
	UI.icon_button(tabs, "star", "PLAY GAMES", Color("2f9e6a"), func() -> void:
		if PlayGames.available():
			PlayGames.submit_score(save.total_score())
			PlayGames.show_leaderboard()
		else:
			toast("Google Play Games leaderboards are coming soon!"), 22, Vector2(250, 52))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(840, 440)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	sc.add_child(list)
	if tab == "weekly":
		var rows := leaderboard_rows()
		for i in rows.size():
			var r: Dictionary = rows[i]
			var me: bool = r["me"]
			var p := UI.panel(list, Color("e09a14") if me else Color("22386a"), 14)
			p.mouse_filter = Control.MOUSE_FILTER_PASS
			var h := HBoxContainer.new()
			p.add_child(h)
			var rk := UI.label(h, "#%d" % (i + 1), 28, [Color("ffd700"), Color("e0e0e0"), Color("e0a060")][i] if i < 3 else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
			rk.custom_minimum_size = Vector2(90, 40)
			var nm := UI.label(h, String(r["name"]), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UI.label(h, UI.fmt(float(r["score"])) + " kg", 26, Color("ffe14a"), HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		var best_lv := 0
		var best_kg := 0.0
		for i in (save.d["best"] as Array).size():
			if float(save.d["best"][i]) > best_kg:
				best_kg = float(save.d["best"][i])
				best_lv = i + 1
		var lines := [
			["Total fibre score", UI.fmt(save.total_score()) + " kg"],
			["Best single shift", "%s kg (shift %d)" % [UI.fmt(best_kg), best_lv]],
			["Stars collected", "%d / %d" % [save.total_stars(), GameConfig.MAX_LEVEL * 3]],
			["Highest combo", "x%d" % int(save.stat("combo_max"))],
			["Bales placed", UI.fmt(save.stat("bales"))],
			["Yarn bobbins shipped", UI.fmt(save.stat("bobbins"))],
			["Versus best (bales)", str(int(save.stat("versus_best")))],
			["Versus games won", str(int(save.d["versus_wins"]))],
		]
		for ln in lines:
			var p2 := UI.panel(list, Color("22386a"), 14)
			p2.mouse_filter = Control.MOUSE_FILTER_PASS
			var h2 := HBoxContainer.new()
			p2.add_child(h2)
			var a := UI.label(h2, String(ln[0]), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
			a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UI.label(h2, String(ln[1]), 26, Color("ffe14a"), HORIZONTAL_ALIGNMENT_RIGHT)

func leaderboard_rows() -> Array:
	var me := save.total_score()
	var week := Save.today() / 7
	var rng := RandomNumberGenerator.new()
	rng.seed = week * 92821 + 7
	var base := maxf(2500.0, float(me))
	var rows: Array = []
	var names := NAMES.duplicate()
	for i in 14:
		var k := rng.randi_range(0, names.size() - 1)
		var nm: String = names[k]
		names.remove_at(k)
		var f := rng.randf_range(0.25, 2.1)
		if i < 2:
			f = rng.randf_range(1.6, 2.6)
		rows.append({"name": nm, "score": int(base * f + rng.randi_range(0, 400)), "me": false})
	rows.append({"name": save.player_name().to_upper() + " (YOU)", "score": me, "me": true})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["score"]) > int(b["score"]))
	return rows

# =============================================================== settings
func open_settings() -> void:
	var v := _modal("SETTINGS", Vector2(560, 700))
	UI.button(v, "NAME:  %s   (CHANGE)" % save.player_name(), Color("2f9e6a"), func() -> void: open_name_entry(true), 24, Vector2(400, 60)).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for k in [["sound", "SOUND"], ["music", "MUSIC"], ["haptics", "VIBRATION"], ["story_on", "STORY SCENES"]]:
		var key: String = k[0]
		var on: bool = save.d[key]
		UI.button(v, "%s:  %s" % [k[1], "ON" if on else "OFF"], Color("33b249") if on else Color("5b6b85"), func() -> void:
			save.d[key] = not bool(save.d[key])
			save.save_game()
			game.apply_settings()
			open_settings(), 26, Vector2(400, 62)).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if game.ads.privacy_options_required():
		UI.button(v, "PRIVACY OPTIONS", Color("2f6fd6"), func() -> void: game.ads.show_privacy_options(), 24, Vector2(400, 60)).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UI.button(v, "PRIVACY POLICY", Color("334155"), func() -> void: OS.shell_open(GameConfig.PRIVACY_URL), 24, Vector2(400, 56)).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UI.button(v, "REPLAY TUTORIAL", Color("f27a12"), func() -> void:
		clear_modal()
		game.start_level(1, {}), 24, Vector2(400, 60)).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UI.label(v, "%s  v%s\n%s" % [GameConfig.GAME_NAME, GameConfig.VERSION, GameConfig.STUDIO], 20, Color("9fb0d0"))


# =============================================================== offline earnings
var offline_amount := 0

func show_offline(amount: int, minutes: int) -> void:
	offline_amount = amount
	var v := _modal("WELCOME BACK!", Vector2(680, 460), false)
	UI.label(v, "Your staff kept the mill running\nfor %s while you were away" % ("%dh %02dm" % [minutes / 60, minutes % 60]), 26, Color("cfe0ff"))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	h.add_child(UI.Icon.new("coin", 72))
	UI.label(h, UI.fmt(amount), 64, Color("ffe14a"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	UI.button(row, "COLLECT", Color("4a6aa8"), func() -> void:
		_collect_offline(1), 28, Vector2(220, 72))
	UI.icon_button(row, "ad", "COLLECT x2", Color("33b249"), func() -> void: _rewarded("offline2x"), 28, Vector2(300, 72))

func _collect_offline(mult: int) -> void:
	var amt := offline_amount * mult
	offline_amount = 0
	save.add_coins(amt)
	save.save_game()
	clear_modal()
	reward_popup({"coins": amt}, "OFFLINE EARNINGS x%d" % mult if mult > 1 else "OFFLINE EARNINGS")

# =============================================================== results
var res_coins_lbl: Label
var res_doubled := false

func show_results(r: Dictionary) -> void:
	results_data = r
	res_doubled = false
	clear_modal()
	topbar.visible = true
	game.juice.coin_target = coin_target()
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.05, 0.14, 0.55)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(bg)
	var p := UI.panel(modal, Color("1b2c52"))
	UI.place(p, Control.PRESET_TOP_LEFT, Vector2(70, 78), Vector2(760, 556))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var passed: bool = r["passed"]
	var t := UI.label(v, ("BOSS DEFEATED!" if r["boss"] else "SHIFT COMPLETE!") if passed else "QUOTA MISSED", 54, Color("ffd21a") if passed else Color("ff8a7a"), HORIZONTAL_ALIGNMENT_CENTER, 14)
	t.custom_minimum_size = Vector2(0, 64)
	var stars := HBoxContainer.new()
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	stars.add_theme_constant_override("separation", 18)
	v.add_child(stars)
	var st_icons: Array[Control] = []
	for i in 3:
		var s := UI.Icon.new("star", 86)
		s.modulate = Color(0.25, 0.28, 0.36)
		stars.add_child(s)
		st_icons.append(s)
	var n: int = r["stars"]
	for i in n:
		var ic: Control = st_icons[i]
		var tw := ic.create_tween()
		tw.tween_interval(0.4 + i * 0.35)
		tw.tween_callback(func() -> void:
			ic.modulate = Color.WHITE
			ic.pivot_offset = ic.size * 0.5
			ic.scale = Vector2(1.8, 1.8)
			var t2 := ic.create_tween()
			t2.tween_property(ic, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			game.sfx.play("star", 1.0 + i * 0.12)
			game.haptic(30)
			game.juice.confetti(ic.get_global_rect().get_center(), 25))
	var stats := "Fibre:  %s / %s kg  (%d%%)%s\nBales placed:  %d     Best combo:  x%d\nYarn bobbins shipped:  %d     Safety incidents:  %d" % [UI.fmt(float(r["kg"])), UI.fmt(float(r["quota"])), int(float(r["kg"]) / maxf(float(r["quota"]), 1.0) * 100.0), "   NEW BEST!" if r.get("new_best", false) else "", int(r["bales"]), int(r["combo"]), int(r["bobbins"]), int(r["safety"])]
	if int(r.get("sab_total", 0)) > 0:
		stats += "\nRui's tricks stopped:  %d / %d" % [int(r["sab_caught"]), int(r["sab_total"])]
	if int(r.get("rushes", 0)) > 0:
		stats += "     Mill Rushes:  %d" % int(r["rushes"])
	if r.has("showdown"):
		var sd: Dictionary = r["showdown"]
		if bool(sd["win"]):
			stats += "\nSHOWDOWN WON vs %s!  TROPHY  +%d coins +%d gems" % [String(sd["name"]), int(sd["prize"].get("coins", 0)), int(sd["prize"].get("gems", 0))]
		else:
			stats += "\nShowdown lost: %s made %d kg vs your %d kg" % [String(sd["name"]), int(sd["rival"]), int(sd["you"])]
	UI.label(v, stats, 24, Color("cfe0ff"))
	var ch := HBoxContainer.new()
	ch.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(ch)
	ch.add_child(UI.Icon.new("coin", 64))
	res_coins_lbl = UI.label(ch, "+0", 58, Color("ffe14a"))
	var coins: int = r["coins"]
	var lbl := res_coins_lbl
	var tw3 := lbl.create_tween()
	tw3.tween_method(func(x: float) -> void:
		if is_instance_valid(lbl) and not res_doubled:
			lbl.text = "+" + UI.fmt(x), 0.0, float(coins), 0.45).set_delay(0.05)
	if r.get("gems", 0) > 0:
		UI.label(v, "+%d gems" % int(r["gems"]), 28, Color("9fe0ff"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	if coins > 0:
		var x2 := UI.icon_button(row, "ad", "x2 COINS", Color("8a5cff"), func() -> void:
			if not res_doubled:
				_rewarded("x2coins"), 28, Vector2(250, 72))
		x2.name = "X2"
	if passed and int(r["level"]) < GameConfig.MAX_LEVEL and not r.get("special", false):
		UI.button(row, "NEXT SHIFT", Color("33b249"), func() -> void: game.after_results("next"), 30, Vector2(260, 72))
	else:
		UI.button(row, "RETRY", Color("33b249"), func() -> void: game.after_results("retry"), 30, Vector2(220, 72))
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 12)
	v.add_child(row2)
	UI.button(row2, "MAP", Color("5b6b85"), func() -> void: game.after_results("map"), 24, Vector2(160, 58))
	if passed:
		UI.button(row2, "RETRY", Color("2f6fd6"), func() -> void: game.after_results("retry"), 24, Vector2(160, 58))
	UI.button(row2, "UPGRADES", Color("f27a12"), func() -> void: game.after_results("shop"), 24, Vector2(200, 58))
	UI.pop_in(p)
	game.ads.show_native(true)
	if passed:
		game.juice.confetti(Vector2(450, 120), 120)

func _double_results() -> void:
	if res_doubled:
		return
	res_doubled = true
	var c: int = results_data["coins"]
	save.add_coins(c)
	save.save_game()
	if res_coins_lbl and is_instance_valid(res_coins_lbl):
		res_coins_lbl.text = "+" + UI.fmt(c * 2) + "  (x2!)"
		game.juice.burst("coin", res_coins_lbl.get_global_rect().get_center(), 14, game.juice._tick)
	var b := modal.find_child("X2", true, false) as Button
	if b:
		b.disabled = true

# =============================================================== revive
func show_revive() -> void:
	var v := _modal("SO CLOSE!", Vector2(640, 400), false)
	UI.label(v, "You reached %d%% of the quota.\nWatch a video for +30 SECONDS?" % int(game.kg / maxf(float(game.cfg["quota"]), 1.0) * 100.0), 28, Color("cfe0ff"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	UI.button(row, "NO THANKS", Color("5b6b85"), func() -> void:
		clear_modal()
		game.revive_result(false), 24, Vector2(220, 70))
	UI.icon_button(row, "ad", "+30 SECONDS", Color("33b249"), func() -> void: _rewarded("revive"), 28, Vector2(300, 74))

# =============================================================== rewarded interstitial bonus offer
var offer_t := 0.0
var offer_lbl: Label
var offer_active := false

func show_bonus_offer(then: Callable) -> void:
	var v := _modal("BONUS REWARD!", Vector2(640, 420), false)
	UI.label(v, "Watch a short ad and get\n+15 GEMS  +  500 COINS", 30, Color("ffffff"))
	offer_lbl = UI.label(v, "Ad starts in 5...", 34, Color("ffd21a"))
	var nt := UI.button(v, "NO THANKS", Color("5b6b85"), func() -> void:
		offer_active = false
		clear_modal()
		then.call(), 24, Vector2(240, 64))
	nt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	offer_active = true
	for i in 5:
		await get_tree().create_timer(1.0).timeout
		if not offer_active:
			return
		if offer_lbl and is_instance_valid(offer_lbl):
			offer_lbl.text = "Ad starts in %d..." % (4 - i)
	if not offer_active:
		return
	offer_active = false
	clear_modal()
	_pending_after_offer = then
	game.ads.show_bonus_offer("bonus")

var _pending_after_offer := Callable()

# =============================================================== rewarded dispatch
func _rewarded(tag: String) -> void:
	if not game.ads.rewarded_ready():
		toast("No video available right now - try again soon")
		return
	game.ads.show_rewarded(tag)

func on_reward(tag: String) -> void:
	save.add_stat("ads", 1)
	game.ads.note_rewarded_shown()
	var parts := tag.split(":")
	match parts[0]:
		"x2coins":
			_double_results()
		"offline2x":
			_collect_offline(2)
		"spin":
			do_spin(false)
		"vip_time":
			game.vip_add_time()
		"vip_double":
			game.vip_double()
		"rush_camion":
			game.rush_camion_now()
		"order_2x":
			game.double_active_order()
		"order_autopick":
			game.autopick_active_order()
		"auto_cut":
			game.enable_auto_cut(60.0)
		"fever_extend":
			game._apply_fever_extend()
		"emerg_2x":
			game._apply_emergency_double()
		"coffee_2x":
			game.take_coffee_break(true, 2.0)
			game.toast("FREE 2x COFFEE BUFF active!", 2.5)
		"yarn_pack":
			var y1 := Econ.pick_yarn_discovery("A+", save.mill_chain_level())
			var y2 := Econ.pick_yarn_discovery("A", save.mill_chain_level())
			save.discover_yarn(String(y1["id"]))
			save.discover_yarn(String(y2["id"]))
			save.save_game()
			open_yarn_book(0)
			toast("Discovered %s & %s!" % [String(y1["name"]), String(y2["name"])])
		"cliff_early":
			save.unlock_cliffhanger_early()
			save.save_game()
			open_cliffhangers()
			toast("Next story chapter unlocked early!")
		"event_tokens":
			save.add_event_tokens(25)
			save.save_game()
			open_weekly_event()
			toast("+25 Event Tokens!")
		"lb_2x":
			var lbr := save.claim_weekly_lb(2)
			save.save_game()
			open_bph_leaderboard()
			toast("2x Weekly Prize: +%d Gems & $%s!" % [int(lbr["gems"]), UI.fmt(int(lbr["coins"]))])
		"prestige_ad":
			var pr := save.do_prestige(1)
			save.save_game()
			close_modal()
			refresh_home()
			toast("PRESTIGE #%d! Permanent x%.2f coins!" % [int(pr.get("count", 1)), float(pr.get("mult", 1.25))])
		"loc_trial":
			var tlid := parts[1] if parts.size() > 1 else "outside"
			save.use_location_trial(tlid)
			save.save_game()
			close_modal()
			game.start_location_trial(tlid)
		"freegems":
			free_gem_time = game.ads.now_s()
			save.add_gems(5)
			save.save_game()
			reward_popup({"gems": 5}, "FREE GEMS!")
		"boost":
			game.pending_boost = true
			open_preshift(int(parts[1]), parts[2] == "1")
		"revive":
			clear_modal()
			game.revive_result(true)
		"skin":
			var kind := parts[1]
			var id := parts[2]
			var ap: Dictionary = save.d["ad_progress"]
			var akey := ad_key(kind, id)
			ap[akey] = int(ap.get(akey, 0)) + 1
			var it := Econ.find_item(garage_list_for(kind), id)
			if int(ap[akey]) >= int(it["cost"].get("ads", 1)):
				save.give_skin(kind, id)
				save.d["equip"][kind] = id
				game.sfx.play("unlock")
				game.juice.confetti(Vector2(640, 300), 70)
				game.on_style_changed()
				toast("Unlocked %s!" % String(it["name"]))
				if kind == "horn":
					game.honk(true)
			save.save_game()
			refresh_shop()
			if garage_items and is_instance_valid(garage_items):
				garage_sel = id
				_garage_preview_build()
				_garage_fill()
		"pass":
			var ti := int(parts[1])
			(save.d["pass_ad_claimed"] as Array).append(ti)
			var ab: Dictionary = Econ.pass_reward(ti)["ad_bonus"]
			save.grant(ab)
			save.save_game()
			reward_popup(ab, "BONUS!")
			open_pass()
		"bonus":
			save.grant({"gems": 15, "coins": 500})
			save.save_game()
			reward_popup({"gems": 15, "coins": 500}, "BONUS REWARD!")
			if _pending_after_offer.is_valid():
				var c := _pending_after_offer
				_pending_after_offer = Callable()
				c.call()
		"ingame_boost":
			game.apply_ingame_boost()
		"spy":
			game.spy_shield = true
			var plv := int(parts[1])
			var pool := Story.sabotage_pool(plv)
			var ty: String = pool[randi() % pool.size()]
			game.dialog.bark("bia_tip", 3.6, "Rui plans to %s! I'll stop his first trick." % Story.trick_name(ty))
			open_preshift(plv, parts[2] == "1")

func on_reward_failed(tag: String) -> void:
	if tag == "revive":
		clear_modal()
		game.revive_result(false)
		return
	if tag == "bonus" and _pending_after_offer.is_valid():
		var c := _pending_after_offer
		_pending_after_offer = Callable()
		c.call()
		return
	toast("Video not finished - no reward this time")


# =============================================================== story / crew
func open_crew() -> void:
	var v := _modal("THE CREW OF YARNTOWN", Vector2(1120, 600))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	for who in ["player", "chief", "rui", "boss", "bia"]:
		var c: Dictionary = StoryData.CAST[who]
		var col := Color(String(c["color"]))
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UI.style(col.darkened(0.35), 18, 4, col, 4))
		p.custom_minimum_size = Vector2(200, 330)
		row.add_child(p)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 4)
		p.add_child(cv)
		var tr := TextureRect.new()
		tr.texture = game.dialog.portrait(who)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.custom_minimum_size = Vector2(188, 188)
		cv.add_child(tr)
		UI.label(cv, String(c["name"]).replace("{name}", save.player_name()), 24, Color.WHITE)
		var rl := UI.label(cv, String(c["role"]), 17, Color("e8eefc"), HORIZONTAL_ALIGNMENT_CENTER, 4)
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rl.custom_minimum_size = Vector2(188, 0)
	var act := Story.act_of(int(save.d["unlocked"]))
	var acts := ["", "Act 1: The New Hire", "Act 2: Rivals", "Act 3: The Saboteur", "Act 4: Showdown"]
	UI.label(v, "Story so far: %s      Evidence on Rui: %d" % [acts[act], int(save.d.get("evidence", 0))], 22, Color("ffd21a"))
	var last := String(save.d.get("story_last", ""))
	if last != "":
		UI.button(v, "REPLAY LAST SCENE", Color("8a3fd1"), func() -> void: game.replay_scene(last), 24, Vector2(360, 60)).size_flags_horizontal = Control.SIZE_SHRINK_CENTER


# =============================================================== player name
const NAME_SUGGESTIONS := ["Turbo", "Bolt", "Cotton", "Spindle", "Ace", "Zippy", "Dash", "Nova", "Bobbin", "Rocket", "Speedy", "Chief Jr", "Sunny", "Flash", "Comet", "Tiger"]
var name_edit: LineEdit
var name_first := false

func open_name_entry(from_settings := false) -> void:
	name_first = not from_settings
	var v := _modal("WHAT'S YOUR NAME?" if not from_settings else "CHANGE YOUR NAME", Vector2(760, 560), false)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 18)
	v.add_child(top)
	var fr := PanelContainer.new()
	fr.add_theme_stylebox_override("panel", UI.style(Color("ffd21a"), 20, 5, Color("1d2a44"), 6))
	top.add_child(fr)
	var por := TextureRect.new()
	por.texture = game.dialog.portrait("player")
	por.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	por.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	por.custom_minimum_size = Vector2(130, 130)
	fr.add_child(por)
	var intro := UI.label(top, "Welcome to Yarntown!\nChief Fernanda wants to know\nwhat to call you.", 26, Color("cfe0ff"), HORIZONTAL_ALIGNMENT_LEFT)
	if from_settings:
		intro.text = "Pick a new name.\nEveryone in the mill\nwill call you that."
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	name_edit = LineEdit.new()
	name_edit.max_length = Save.NAME_MAX
	name_edit.placeholder_text = "Type your name"
	name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit.custom_minimum_size = Vector2(400, 76)
	name_edit.add_theme_font_size_override("font_size", 38)
	name_edit.add_theme_color_override("font_color", Color.WHITE)
	name_edit.add_theme_color_override("font_placeholder_color", Color(1, 1, 1, 0.4))
	name_edit.add_theme_color_override("caret_color", Color("ffd21a"))
	var sb := UI.style(Color("0f1a33"), 18, 4, Color("ffd21a"), 4)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	name_edit.add_theme_stylebox_override("normal", sb)
	name_edit.add_theme_stylebox_override("focus", UI.style(Color("14244a"), 18, 5, Color("7fe8ff"), 4))
	name_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	if bool(save.d.get("name_set", false)):
		name_edit.text = save.player_name()
	row.add_child(name_edit)
	UI.button(row, "RANDOM", Color("8a5cff"), func() -> void:
		var pick: String = NAME_SUGGESTIONS[randi() % NAME_SUGGESTIONS.size()]
		if name_edit.text == pick:
			pick = NAME_SUGGESTIONS[(NAME_SUGGESTIONS.find(pick) + 1) % NAME_SUGGESTIONS.size()]
		name_edit.text = pick
		game.sfx.play("pop"), 26, Vector2(190, 76))
	UI.label(v, "Up to 12 characters", 18, Color("9fb0d0"), HORIZONTAL_ALIGNMENT_CENTER, 4)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 16)
	v.add_child(btns)
	UI.button(btns, "LET'S GO!" if not from_settings else "SAVE", Color("33b249"), func() -> void: confirm_name(name_edit.text), 36, Vector2(300, 82))
	if not from_settings:
		UI.button(btns, "SKIP (ROOKIE)", Color("5b6b85"), func() -> void: confirm_name(Save.DEFAULT_NAME), 22, Vector2(220, 82))
	else:
		UI.button(btns, "BACK", Color("5b6b85"), func() -> void: open_settings(), 24, Vector2(180, 82))
	name_edit.text_submitted.connect(func(t: String) -> void: confirm_name(t))

func confirm_name(raw: String) -> void:
	var was_first := name_first
	save.set_player_name(raw)
	save.sync_name()
	clear_modal()
	game.sfx.play("unlock")
	if was_first:
		game.after_name_chosen()
	else:
		open_settings()
		toast("Your name is now %s!" % save.player_name())


# =============================================================== v2.2 GARAGE (skins / horns / mill themes)
var garage_tab := "fork"
var garage_sel := ""
var garage_preview: SubViewport
var garage_items: VBoxContainer
var _g_pivot: Node3D
var _g_env: Environment
var _g_sun: DirectionalLight3D
var _g_coins: Label

func garage_list_for(kind: String) -> Array:
	match kind:
		"fork":
			return Econ.FORK_SKINS
		"outfit":
			return Econ.OUTFITS
		"horn":
			return Econ.HORNS
	return Econ.THEMES

func ad_key(kind: String, id: String) -> String:
	return ("horn:" + id) if kind == "horn" else id

func open_garage(tab := "") -> void:
	if tab != "":
		if tab != garage_tab:
			garage_sel = ""
		garage_tab = tab
	if garage_sel == "":
		garage_sel = String((save.d["equip"] as Dictionary).get(garage_tab, "classic"))
	var v := _modal("GARAGE", Vector2(1220, 664))
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	for k in [["fork", "FORKLIFT SKINS"], ["horn", "HORNS"], ["theme", "MILL THEMES"]]:
		var key: String = k[0]
		UI.button(top, String(k[1]), Color("c0486e") if key == garage_tab else Color("4a5568"), func() -> void:
			garage_sel = ""
			open_garage(key), 22, Vector2(240, 52))
	var ci := UI.Icon.new("coin", 36)
	top.add_child(ci)
	_g_coins = UI.label(top, UI.fmt(float(save.coins())), 28, Color("ffe14a"))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	v.add_child(body)
	# live 3D preview
	var pc := SubViewportContainer.new()
	pc.custom_minimum_size = Vector2(450, 486)
	pc.stretch = true
	body.add_child(pc)
	garage_preview = SubViewport.new()
	garage_preview.own_world_3d = true
	garage_preview.size = Vector2i(450, 486)
	garage_preview.msaa_3d = Viewport.MSAA_2X
	pc.add_child(garage_preview)
	var we := WorldEnvironment.new()
	_g_env = Environment.new()
	_g_env.background_mode = Environment.BG_COLOR
	_g_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_g_env.ambient_light_color = Color("c4cbd6")
	_g_env.ambient_light_energy = 0.55
	_g_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_g_env.glow_enabled = true
	_g_env.glow_intensity = 0.6
	we.environment = _g_env
	garage_preview.add_child(we)
	_g_sun = DirectionalLight3D.new()
	_g_sun.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(-35.0), 0)
	_g_sun.shadow_enabled = true
	garage_preview.add_child(_g_sun)
	var cam3 := Camera3D.new()
	cam3.fov = 34.0
	garage_preview.add_child(cam3)
	cam3.position = Vector3(0, 3.2, 6.6)
	cam3.look_at_from_position(cam3.position, Vector3(0, 0.9, 0), Vector3.UP)
	var disc := U.add_cyl(garage_preview, 2.0, 0.16, Vector3(0, -0.08, 0), U.mat(Color("2a3550"), 0.5, 0.3), Vector3.ZERO, -1.0, 40)
	disc = disc
	U.add_cyl(garage_preview, 2.06, 0.06, Vector3(0, -0.05, 0), U.mat(Color("ffd21a"), 0.4, 0.0, 1.2), Vector3.ZERO, -1.0, 40)
	_g_pivot = Node3D.new()
	garage_preview.add_child(_g_pivot)
	var tw := _g_pivot.create_tween().set_loops()
	tw.tween_property(_g_pivot, "rotation:y", TAU, 9.0).from(0.0)
	_garage_preview_build()
	# item list
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(716, 486)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sc)
	garage_items = VBoxContainer.new()
	garage_items.add_theme_constant_override("separation", 8)
	sc.add_child(garage_items)
	_garage_fill()

func _garage_preview_build() -> void:
	if _g_pivot == null or not is_instance_valid(_g_pivot):
		return
	for c in _g_pivot.get_children():
		c.queue_free()
	var fork_id := String(save.d["equip"]["fork"])
	var theme_id := String(save.d["equip"]["theme"])
	if garage_tab == "fork":
		fork_id = garage_sel
	elif garage_tab == "theme":
		theme_id = garage_sel
	var th := Econ.find_item(Econ.THEMES, theme_id)
	var sky := int(th["sky"])
	var bgc: Color = Econ.THEME_COLS[clampi(sky, 0, Econ.THEME_COLS.size() - 1)]
	_g_env.background_color = bgc.darkened(0.35) if sky != 2 else Color("0b0f2a")
	_g_sun.light_color = [Color("fff3de"), Color("ffc890"), Color("a9c2ff"), Color("f4f8ff"), Color("fff0f0"), Color("ffffff")][clampi(sky, 0, 5)]
	_g_sun.light_energy = 0.55 if sky == 2 else 1.15
	var f := Forklift.new()
	f.game = null
	game._skin_forklift(f, fork_id)
	_g_pivot.add_child(f)
	f.set_physics_process(false)
	f.position = Vector3(0, 0, 0.1)
	if sky == 2:
		var o := OmniLight3D.new()
		o.light_color = Color("ff3fd0")
		o.light_energy = 2.0
		o.position = Vector3(-1.6, 1.6, 1.4)
		_g_pivot.add_child(o)
		var o2 := OmniLight3D.new()
		o2.light_color = Color("00e5ff")
		o2.light_energy = 2.0
		o2.position = Vector3(1.6, 1.6, -1.2)
		_g_pivot.add_child(o2)

func garage_preview_item(kind: String, id: String) -> void:
	garage_sel = id
	if kind == "horn":
		var h := Econ.find_item(Econ.HORNS, id)
		game.sfx.play(String(h["sound"]), 1.0, -2.0)
		if _g_pivot and is_instance_valid(_g_pivot):
			var tw := _g_pivot.create_tween()
			tw.tween_property(_g_pivot, "scale", Vector3(1.08, 0.94, 1.08), 0.08)
			tw.tween_property(_g_pivot, "scale", Vector3.ONE, 0.2)
	else:
		_garage_preview_build()
	if garage_items and is_instance_valid(garage_items):
		_garage_fill()

func garage_buy(kind: String, id: String) -> bool:
	var it := Econ.find_item(garage_list_for(kind), id)
	if String(it["id"]) != id or save.owns(kind, id):
		return false
	var cost: Dictionary = it["cost"]
	if not cost.has("coins"):
		return false
	if not save.spend(int(cost["coins"]), 0):
		game.sfx.play("fail", 1.2, -6.0)
		return false
	save.give_skin(kind, id)
	game.sfx.play("unlock")
	game.juice.confetti(Vector2(640, 300), 70)
	garage_equip(kind, id)
	return true

func garage_equip(kind: String, id: String) -> void:
	if not save.owns(kind, id):
		return
	save.d["equip"][kind] = id
	save.save_game()
	if kind == "horn":
		game.honk(true)
	else:
		game.on_style_changed()
	garage_sel = id
	if garage_items and is_instance_valid(garage_items):
		_garage_preview_build()
		_garage_fill()

func _garage_fill() -> void:
	if _g_coins and is_instance_valid(_g_coins):
		_g_coins.text = UI.fmt(float(save.coins()))
	for c in garage_items.get_children():
		c.queue_free()
	var kind := garage_tab
	for it in garage_list_for(kind):
		var id := String(it["id"])
		var col := Color("888888")
		if it.has("body"):
			col = Color(String(it["body"]))
		elif it.has("col"):
			col = Color(String(it["col"]))
		elif it.has("sky"):
			col = Econ.THEME_COLS[clampi(int(it["sky"]), 0, Econ.THEME_COLS.size() - 1)]
		var owned := save.owns(kind, id)
		var cost: Dictionary = it["cost"]
		var sub := "Owned"
		if not owned:
			var parts: Array[String] = []
			if cost.has("coins"):
				parts.append("%s coins" % UI.fmt(float(cost["coins"])))
			if cost.has("ads"):
				parts.append("%d videos (%d/%d)" % [int(cost["ads"]), int((save.d["ad_progress"] as Dictionary).get(ad_key(kind, id), 0)), int(cost["ads"])])
			if cost.has("gems"):
				parts.append("%d gems" % int(cost["gems"]))
			if cost.has("level"):
				parts.append("reach shift %d" % int(cost["level"]))
			sub = "  or  ".join(parts)
		var sel := id == garage_sel
		var p := UI.panel(garage_items, Color("2d4a86") if sel else Color("1f335f"), 16)
		p.custom_minimum_size = Vector2(700, 84)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		p.add_child(h)
		h.add_child(UI.TileIcon.new("fork" if kind == "fork" else ("horn" if kind == "horn" else "theme"), col, 56.0))
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 0)
		h.add_child(tv)
		UI.label(tv, String(it["name"]), 25, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		UI.label(tv, sub, 16, Color("b8c8e8"), HORIZONTAL_ALIGNMENT_LEFT, 4)
		var k2 := kind
		UI.button(h, "PLAY" if kind == "horn" else "VIEW", Color("3a5a9a"), func() -> void: garage_preview_item(k2, id), 18, Vector2(84, 56))
		var equipped := String(save.d["equip"].get(kind, "")) == id
		if equipped:
			UI.label(h, "EQUIPPED", 20, Color("8dffb0")).custom_minimum_size = Vector2(150, 56)
		elif owned:
			UI.button(h, "EQUIP", Color("2f6fd6"), func() -> void: garage_equip(k2, id), 20, Vector2(150, 56))
		else:
			if cost.has("coins"):
				var cb := UI.icon_button(h, "coin", UI.fmt(float(cost["coins"])), Color("33b249"), func() -> void:
					garage_buy(k2, id), 18, Vector2(130, 56))
				cb.disabled = save.coins() < int(cost["coins"])
			if cost.has("ads"):
				UI.icon_button(h, "ad", "WATCH", Color("8a5cff"), func() -> void: _rewarded("skin:%s:%s" % [k2, id]), 18, Vector2(110, 56))
			if cost.has("gems"):
				var gb := UI.icon_button(h, "gem", str(int(cost["gems"])), Color("33b249"), func() -> void:
					if save.spend(0, int(cost["gems"])):
						save.give_skin(k2, id)
						game.sfx.play("unlock")
						garage_equip(k2, id), 18, Vector2(120, 56))
				gb.disabled = save.gems() < int(cost["gems"])
			if cost.has("level") and not cost.has("coins"):
				if int(save.d["unlocked"]) >= int(cost["level"]):
					UI.button(h, "CLAIM", Color("33b249"), func() -> void:
						save.give_skin(k2, id)
						garage_equip(k2, id), 18, Vector2(120, 56))
				else:
					UI.label(h, "LOCKED", 18, Color("a0a8b8")).custom_minimum_size = Vector2(110, 56)


# =============================================================== v2.3 ORDER BOARD MODAL
func open_order_board() -> void:
	var v := _modal("YARN ORDER BOARD", Vector2(1060, 620))
	# Daily fibre market prices bar
	var mkt := Econ.market_prices(Save.today())
	var mrow := HBoxContainer.new()
	mrow.alignment = BoxContainer.ALIGNMENT_CENTER
	mrow.add_theme_constant_override("separation", 10)
	v.add_child(mrow)
	UI.label(mrow, "TODAY'S FIBRE MARKET:", 18, Color("b8c8e8"))
	for i in mini(4, Econ.MATERIALS.size()):
		var m: Dictionary = Econ.MATERIALS[i]
		var info: Dictionary = mkt[String(m["id"])]
		var tr := int(info["trend"])
		var arr := "▲" if tr > 0 else ("▼" if tr < 0 else "•")
		var col := Color("8dffb0") if tr > 0 else (Color("ff8a8a") if tr < 0 else Color("ffe14a"))
		UI.label(mrow, "%s $%d %s" % [String(m["name"]), int(info["price"]), arr], 18, col)
	# Orders list
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(980, 360)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	sc.add_child(list)
	var orders: Array = game.shift_orders
	for idx in orders.size():
		var o: Dictionary = orders[idx]
		var is_act: bool = idx == game.active_order_idx
		var pnl := UI.panel(list, Color("29487d") if is_act else Color("1d3058"), 16)
		pnl.custom_minimum_size = Vector2(960, 96)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		pnl.add_child(h)
		var rec: Array = o["recipe"]
		var first_m := Econ.material_def(String(rec[0]))
		h.add_child(UI.TileIcon.new("fork", Color(String(first_m["col"])), 58.0))
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(tv)
		var rec_codes: Array[String] = []
		for mat in rec:
			rec_codes.append(String(Econ.material_def(String(mat))["code"]))
		var pat := " - ".join(rec_codes)
		UI.label(tv, String(o["title"]) + ("   [ACTIVE]" if is_act else ""), 24, Color("ffd21a") if is_act else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		var sub := "Recipe (%d bales): %s   |   System: %s   |   Pay: $%d%s" % [rec.size(), pat, String(o["system"]), int(o["payout"]) * (2 if bool(o.get("x2", false)) else 1), "  (PERFECT MIX +50%!)" if bool(o.get("blend", false)) else ""]
		UI.label(tv, sub, 17, Color("cfe0ff"), HORIZONTAL_ALIGNMENT_LEFT, 4)
		var oi := idx
		if is_act:
			UI.label(h, "ACTIVE", 22, Color("8dffb0")).custom_minimum_size = Vector2(140, 56)
		else:
			UI.button(h, "SELECT", Color("2f6fd6"), func() -> void:
				game.select_order(oi)
				open_order_board(), 20, Vector2(140, 56))
	# Rewarded Ad actions bar
	var arow := HBoxContainer.new()
	arow.alignment = BoxContainer.ALIGNMENT_CENTER
	arow.add_theme_constant_override("separation", 14)
	v.add_child(arow)
	var act: Dictionary = game.active_order()
	if not act.is_empty() and not bool(act.get("x2", false)):
		UI.icon_button(arow, "ad", "2x ORDER PAYOUT", Color("8a5cff"), func() -> void:
			_rewarded("order_2x")
			open_order_board(), 20, Vector2(280, 60))
	if not act.is_empty():
		UI.icon_button(arow, "ad", "AUTO-PICK ORDER", Color("2f9e6a"), func() -> void:
			close_modal()
			_rewarded("order_autopick"), 20, Vector2(280, 60))
	if game.world and game.world.warehouse and game.world.warehouse.camion_state == "ordered":
		UI.icon_button(arow, "ad", "RUSH CAMION NOW", Color("e0892a"), func() -> void:
			close_modal()
			_rewarded("rush_camion"), 20, Vector2(280, 60))


# =============================================================== v2.4: Location Select Screen
func open_locations() -> void:
	var v := _modal("CHOOSE WORK LOCATION", Vector2(1060, 620))
	var rk: Dictionary = Econ.CAREER_RANKS[save.career_rank_index()]
	UI.label(v, "Each site has its own layout, weather, music & bonus!  Career Rank: %s" % String(rk["name"]), 20, Color("b8dcff"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 16)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(grid)
	var cur_loc := save.location()
	var ulv := int(save.d["unlocked"])
	for ld in Econ.LOCATIONS:
		var lid := String(ld["id"])
		var owned := true
		var is_cur := cur_loc == lid
		var card := UI.panel(grid, Color(String(ld["col"])).darkened(0.55 if not is_cur else 0.35), 18)
		card.custom_minimum_size = Vector2(490, 210)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cv := VBoxContainer.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 18; cv.offset_right = -18; cv.offset_top = 14; cv.offset_bottom = -14
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)
		var hdr := HBoxContainer.new()
		cv.add_child(hdr)
		var nm := UI.label(hdr, String(ld["name"]).to_upper(), 25, Color("ffffff"), HORIZONTAL_ALIGNMENT_LEFT)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if is_cur:
			UI.label(hdr, "ACTIVE", 20, Color("8dffb0"))
		elif owned:
			UI.label(hdr, "UNLOCKED", 18, Color("7fe8ff"))
		else:
			UI.label(hdr, "SHIFT %d+" % int(ld["unlock_lvl"]), 18, Color("ffd21a"))
		var desc := UI.label(cv, String(ld["desc"]), 17, Color("dbeafe"), HORIZONTAL_ALIGNMENT_LEFT)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UI.label(cv, "BONUS: " + String(ld["bonus"]), 19, Color("ffd21a"), HORIZONTAL_ALIGNMENT_LEFT)
		var btns := HBoxContainer.new()
		btns.add_theme_constant_override("separation", 10)
		cv.add_child(btns)
		if is_cur:
			UI.button(btns, "PLAY HERE NOW", Color("33b249"), func() -> void:
				close_modal(); game.start_level(int(save.d["unlocked"])), 20, Vector2(230, 48))
		elif owned:
			UI.button(btns, "SELECT LOCATION", Color("2f80ed"), func() -> void:
				save.set_location(lid); game.manual_loc_override = lid; save.save_game(); refresh_home(); open_locations(); toast("Location: " + String(ld["name"])), 20, Vector2(230, 48))
		else:
			var cost := int(ld["cost"])
			var req_lv := int(ld["unlock_lvl"])
			var can_buy := ulv >= req_lv and save.coins() >= cost
			UI.button(btns, "UNLOCK $%s" % UI.fmt(cost), Color("f59e0b") if can_buy else Color("4a5568"), func() -> void:
				if ulv < req_lv:
					toast("Reach Shift %d first (or use AD Try!)" % req_lv)
					return
				if save.coins() < cost:
					toast("Need $%s coins!" % UI.fmt(cost))
					return
				save.add_coins(-cost)
				save.unlock_location(lid)
				save.set_location(lid)
				save.save_game()
				refresh_home()
				open_locations()
				toast("Unlocked " + String(ld["name"]) + "!"), 18, Vector2(210, 48))
			if save.can_trial_location(lid):
				UI.button(btns, "AD: TRY 1 SHIFT", Color("7d4cff"), func() -> void:
					game.ads.show_rewarded("loc_trial_" + lid, func(ok: bool) -> void:
						if ok:
							save.use_location_trial(lid)
							save.save_game()
							close_modal()
							game.start_location_trial(lid)), 18, Vector2(210, 48))
			else:
				UI.label(btns, "Trial used today", 16, Color("94a3b8"))


# =============================================================== v2.6: Full Mill Chain, 42-Yarn Book, Prestige, Cliffhangers, Weekly Event & BPH Race
func open_mill_chain() -> void:
	var v := _modal("SPINNING MILL CHAIN", Vector2(1020, 610))
	var clv := save.mill_chain_level()
	var ulv := int(save.d["unlocked"])
	UI.label(v, "Build your complete spinning mill from Bale Opener to Cone Shipping!  Current Bonus: x%.2f" % Econ.mill_chain_mult(clv), 20, Color("7fe8ff"))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	sc.add_child(list)
	for i in Econ.MILL_CHAIN.size():
		var m: Dictionary = Econ.MILL_CHAIN[i]
		var owned := i <= clv
		var is_next := i == clv + 1
		var row := UI.panel(list, Color("1f4b3a") if owned else (Color("1e3a5f") if is_next else Color("1c2438")), 14)
		row.custom_minimum_size = Vector2(0, 74)
		var hb := HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 18; hb.offset_right = -18
		row.add_child(hb)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(vb)
		UI.label(vb, "%d. %s  (%s)" % [i + 1, String(m["name"]).to_upper(), String(m["bonus"])], 21, Color("ffd21a") if owned else Color("ffffff"), HORIZONTAL_ALIGNMENT_LEFT)
		UI.label(vb, String(m["desc"]), 16, Color("cfe0ff"), HORIZONTAL_ALIGNMENT_LEFT)
		if owned:
			UI.label(hb, "RUNNING", 20, Color("8dffb0"))
		elif is_next:
			var req := int(m["unlock_lvl"])
			var cost := int(m["cost"])
			var can := ulv >= req and save.coins() >= cost
			UI.button(hb, "BUILD $%s (Lv %d)" % [UI.fmt(cost), req], Color("33b249") if can else Color("4a5568"), func() -> void:
				if save.buy_next_mill_chain():
					save.save_game()
					game.sfx.play("unlock")
					game.juice.confetti(Vector2(640, 260), 100)
					open_mill_chain()
					toast("BUILT " + String(m["name"]).to_upper() + "!")
				else:
					toast("Need Shift %d and $%s coins!" % [req, UI.fmt(cost)]), 17, Vector2(260, 50))
		else:
			UI.label(hb, "Shift %d · $%s" % [int(m["unlock_lvl"]), UI.fmt(int(m["cost"]))], 17, Color("94a3b8"))

func open_yarn_book(set_idx := 0) -> void:
	var v := _modal("YARN COLLECTION BOOK (%d / %d)" % [save.yarn_book_count(), Econ.YARN_BOOK.size()], Vector2(1060, 620))
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 8)
	v.add_child(tabs)
	for i in Econ.YARN_SETS.size():
		var st: Dictionary = Econ.YARN_SETS[i]
		var idx := i
		UI.button(tabs, String(st["name"]).split(" ")[0].to_upper(), Color("7c3aed") if i == set_idx else Color("334155"), func() -> void: open_yarn_book(idx), 16, Vector2(142, 42))
	var cur_set: Dictionary = Econ.YARN_SETS[clampi(set_idx, 0, Econ.YARN_SETS.size() - 1)]
	var sid := String(cur_set["id"])
	var got_n := save.yarn_set_progress(sid)
	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var sl := UI.label(hdr, "%s  (%d / 7 discovered)" % [String(cur_set["name"]), got_n], 20, Color("ffd21a"), HORIZONTAL_ALIGNMENT_LEFT)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var claimed := (save.d.get("yarn_sets_claimed", []) as Array).has(sid)
	if got_n >= 7 and not claimed:
		UI.button(hdr, "CLAIM +%dG +$%s" % [int(cur_set["gems"]), UI.fmt(int(cur_set["coins"]))], Color("33b249"), func() -> void:
			save.claim_yarn_set(sid); save.save_game(); open_yarn_book(set_idx), 16, Vector2(220, 42))
	UI.button(hdr, "AD: LUCKY YARN PACK", Color("8a5cff"), func() -> void: _rewarded("yarn_pack"), 16, Vector2(220, 42))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(grid)
	var bk: Dictionary = save.d.get("yarn_book", {})
	var rcols := {"common": Color("64748b"), "rare": Color("2563eb"), "epic": Color("9333ea"), "legendary": Color("d97706")}
	for y in Econ.YARN_BOOK:
		if String(y["set"]) != sid:
			continue
		var yid := String(y["id"])
		var cnt := int(bk.get(yid, 0))
		var rcol: Color = rcols.get(String(y["rarity"]), Color("64748b"))
		var card := UI.panel(grid, rcol.darkened(0.45) if cnt > 0 else Color("161d2e"), 12)
		card.custom_minimum_size = Vector2(485, 62)
		var hb := HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 14; hb.offset_right = -14
		card.add_child(hb)
		var lb := UI.label(hb, "%s  [%s]" % [String(y["name"]) if cnt > 0 else "??? (Undiscovered)", String(y["rarity"]).to_upper()], 18, Color("ffffff") if cnt > 0 else Color("64748b"), HORIZONTAL_ALIGNMENT_LEFT)
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UI.label(hb, "x%d" % cnt if cnt > 0 else "Chain %d+" % (int(y["min_chain"]) + 1), 17, Color("ffd21a") if cnt > 0 else Color("64748b"))

func open_prestige() -> void:
	var v := _modal("SELL MILL TO SR. ARMANDO (PRESTIGE)", Vector2(920, 560))
	var pc := int(save.d.get("prestige_count", 0))
	var pt := int(save.d.get("prestige_tokens", 0))
	var ulv := int(save.d["unlocked"])
	var clv := save.mill_chain_level()
	var can := Econ.can_prestige(ulv, clv)
	var gain_t := Econ.prestige_tokens_for(ulv, clv)
	UI.label(v, "Prestige #%d  ·  Current Multiplier: x%.2f  ·  Tokens: %d" % [pc, Econ.prestige_mult(pc), pt], 22, Color("ffd21a"))
	var info := UI.label(v, "Sr. Armando offers to buy out your mill and promote you to Equity Partner!

GAIN: +%d Prestige Token(s) & permanent +25%% Coin Multiplier (next: x%.2f)
KEEP: All Skins, Horns, Outfits, Themes, Location Badges, 42-Yarn Book & Gems!
RESET: Coins, Upgrades, Workers, Mill Chain & Shift (back to Shift 1)." % [gain_t, Econ.prestige_mult(pc + 1)], 19, Color("e2e8f0"))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	if can:
		UI.button(row, "CONFIRM SELL MILL (+%d TOKENS)" % gain_t, Color("eab308"), func() -> void:
			var res := save.do_prestige(0)
			save.save_game()
			close_modal()
			refresh_home()
			game.sfx.play("unlock")
			toast("SOLD MILL! Prestige #%d — Permanent x%.2f Coins!" % [int(res["count"]), float(res["mult"])]), 19, Vector2(360, 58))
		UI.button(row, "AD: SELL +1 BONUS TOKEN", Color("7c3aed"), func() -> void: _rewarded("prestige_ad"), 18, Vector2(300, 58))
	else:
		UI.label(row, "Reach Shift 20 (currently %d) or Mill Chain 5 to unlock Prestige!" % ulv, 20, Color("f87171"))

func open_cliffhangers() -> void:
	var v := _modal("MILL STORY CHAPTERS", Vector2(960, 560))
	var act := int(save.d.get("cliff_act", 0))
	var ready := save.can_read_next_cliffhanger()
	UI.label(v, "Chapters completed: %d / %d  —  New chapter unlocks every day!" % [act, Econ.CLIFFHANGERS.size()], 20, Color("7fe8ff"))
	if act < Econ.CLIFFHANGERS.size():
		var ch: Dictionary = Econ.CLIFFHANGERS[act]
		var box := UI.panel(v, Color("1e293b"), 16)
		box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var bv := VBoxContainer.new()
		bv.set_anchors_preset(Control.PRESET_FULL_RECT)
		bv.offset_left = 24; bv.offset_right = -24; bv.offset_top = 18; bv.offset_bottom = -18
		bv.add_theme_constant_override("separation", 12)
		box.add_child(bv)
		UI.label(bv, String(ch["title"]).to_upper(), 26, Color("ffd21a"))
		if ready:
			var t := UI.label(bv, "%s: \"%s\"" % [String(ch["who"]), String(ch["text"])], 21, Color("ffffff"))
			t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t.size_flags_vertical = Control.SIZE_EXPAND_FILL
			UI.button(bv, "COMPLETE CHAPTER (+3 GEMS)", Color("33b249"), func() -> void:
				save.complete_cliffhanger(); save.save_game(); open_cliffhangers(); toast("Chapter complete! Next chapter unlocks tomorrow!"), 20, Vector2(360, 54))
		else:
			var t2 := UI.label(bv, "CLIFFHANGER LOCKED UNTIL TOMORROW!
Come back tomorrow to see what happens next — or unlock it right now!", 21, Color("fbbf24"))
			t2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t2.size_flags_vertical = Control.SIZE_EXPAND_FILL
			UI.button(bv, "AD: UNLOCK CHAPTER EARLY", Color("7c3aed"), func() -> void: _rewarded("cliff_early"), 20, Vector2(340, 54))
	else:
		UI.label(v, "All 6 dramatic Mill Acts complete! You saved Fiacao Teixeira!", 24, Color("8dffb0"))

func open_weekly_event() -> void:
	var ev := save.ensure_event_week()
	var toks := int(save.d.get("event_tokens", 0))
	var v := _modal("WEEKLY EVENT: " + String(ev["name"]).to_upper(), Vector2(960, 560))
	var desc := UI.label(v, String(ev["desc"]), 20, Color("e2e8f0"))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.label(v, "YOUR %s: %d  /  120 needed for Limited Skin!" % [String(ev["currency"]).to_upper(), toks], 24, Color("ffd21a"))
	var sk_id := String(ev["skin"])
	var owned := save.owns("fork", sk_id)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	if owned:
		UI.label(row, "LIMITED SKIN UNLOCKED: " + String(ev["skin_name"]), 22, Color("8dffb0"))
	else:
		UI.button(row, "UNLOCK %s (120)" % String(ev["skin_name"]).to_upper(), Color("33b249") if toks >= 120 else Color("4a5568"), func() -> void:
			if int(save.d.get("event_tokens", 0)) >= 120:
				save.add_event_tokens(-120)
				save.give_skin("fork", sk_id)
				save.save_game()
				open_weekly_event()
				toast("Unlocked Event Skin: " + String(ev["skin_name"]) + "!")
			else:
				toast("Play shifts or watch AD to earn 120 %s!" % String(ev["currency"])), 18, Vector2(360, 58))
	UI.button(row, "AD: +25 %s" % String(ev["currency"]).to_upper(), Color("7c3aed"), func() -> void: _rewarded("event_tokens"), 18, Vector2(300, 58))

func open_bph_leaderboard() -> void:
	var wid := Save.today() / 7
	var my_bph := float(save.d.get("week_bph", 0.0))
	var rows := Econ.bph_leaderboard(my_bph, int(save.d["unlocked"]), wid)
	var v := _modal("WEEKLY BPH RACE vs FIONORTE", Vector2(960, 610))
	UI.label(v, "Your Weekly Best: %.1f BPH  —  Beat FioNorte workers for weekly Gems & Coins!" % my_bph, 20, Color("ffd21a"))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	sc.add_child(list)
	for i in rows.size():
		var r: Dictionary = rows[i]
		var is_you := bool(r["you"])
		var row := UI.panel(list, Color("1d4ed8") if is_you else Color("1e293b"), 10)
		row.custom_minimum_size = Vector2(0, 44)
		var hb := HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 16; hb.offset_right = -16
		row.add_child(hb)
		var lb := UI.label(hb, "#%d   %s" % [i + 1, String(r["name"])], 18, Color("ffd21a") if is_you else Color("ffffff"), HORIZONTAL_ALIGNMENT_LEFT)
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UI.label(hb, "%.1f BPH" % float(r["bph"]), 18, Color("8dffb0") if is_you else Color("94a3b8"))
	if save.can_claim_weekly_lb():
		var brow := HBoxContainer.new()
		brow.alignment = BoxContainer.ALIGNMENT_CENTER
		brow.add_theme_constant_override("separation", 14)
		v.add_child(brow)
		UI.button(brow, "CLAIM WEEKLY PRIZE", Color("33b249"), func() -> void:
			var rw := save.claim_weekly_lb(1); save.save_game(); open_bph_leaderboard(); toast("Weekly Prize: +%dG & $%s!" % [int(rw["gems"]), UI.fmt(int(rw["coins"]))]), 18, Vector2(280, 50))
		UI.button(brow, "AD: 2x WEEKLY PRIZE", Color("7c3aed"), func() -> void: _rewarded("lb_2x"), 18, Vector2(280, 50))
