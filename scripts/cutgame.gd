class_name CutGame
extends Control
# v2.3 Manual Giant Scissors ("TESOURA") bale-opening minigame with tensioned steel wire bands.

signal done(bale: Bale)
signal closed
signal request_auto_cut

var bale: Bale
var sfx: Sfx
var strap_n := 3
var cut: Array[bool] = [false, false, false]
var recoil: Array[float] = [0.0, 0.0, 0.0]
var phase := "straps"
var scissor_lvl := 0
var rush_mode := false
var last_clean_cut := false
var _open_t := 0.0
var _misses := 0
var _idx := -1
var _last := Vector2.ZERO
var _scissor_pos := Vector2(180, 180)
var _scissor_angle := -0.35
var _chomp := 0.0
var _t := 0.0
var _sparks: Array = []
var _puffs: Array = []
var _arcs: Array = []
var touch_mode := false
var _sb := StyleBoxFlat.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_mode = DisplayServer.is_touchscreen_available()
	_sb.bg_color = Color(0.08, 0.16, 0.34, 0.95)
	_sb.border_color = Color(1, 1, 1, 0.95)
	_sb.set_border_width_all(3)
	_sb.set_corner_radius_all(20)
	_sb.shadow_size = 10
	_sb.shadow_color = Color(0, 0, 0, 0.45)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 42:
		_arcs.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(4.0, 10.0)))

func open_for(b: Bale, upg_lvl := 0, in_rush := false) -> void:
	bale = b
	scissor_lvl = upg_lvl
	rush_mode = in_rush
	strap_n = b.strap_count() if b != null else 3
	cut.clear()
	recoil.clear()
	for i in strap_n:
		cut.append(false)
		recoil.append(0.0)
	phase = "straps"
	last_clean_cut = false
	_open_t = 0.0
	_misses = 0
	_idx = -1
	_chomp = 0.0
	_sparks.clear()
	_puffs.clear()
	_scissor_pos = Vector2(size.x * 0.22, size.y * 0.52)
	visible = true

func _bale_rect() -> Rect2:
	return Rect2(64, 78, size.x - 128, size.y - 134)

func _close_rect() -> Rect2:
	return Rect2(size.x - 50, 8, 42, 42)

func _ad_rect() -> Rect2:
	return Rect2(size.x * 0.5 - 105, size.y - 44, 210, 34)

func _strap_x(i: int) -> float:
	var r := _bale_rect()
	return r.position.x + r.size.x * float(i + 1) / float(strap_n + 1)

func _process(delta: float) -> void:
	_t += delta
	_chomp = maxf(0.0, _chomp - delta * 6.0)
	for i in recoil.size():
		if cut[i]:
			recoil[i] = minf(1.0, recoil[i] + delta * 5.2)
	for s in _sparks.duplicate():
		s["p"] = (s["p"] as Vector2) + (s["v"] as Vector2) * delta
		s["v"] = (s["v"] as Vector2) + Vector2(0, 380) * delta
		s["life"] = float(s["life"]) - delta
		if float(s["life"]) <= 0.0:
			_sparks.erase(s)
	for pf in _puffs.duplicate():
		pf["p"] = (pf["p"] as Vector2) + (pf["v"] as Vector2) * delta
		pf["r"] = float(pf["r"]) + delta * 26.0
		pf["life"] = float(pf["life"]) - delta
		if float(pf["life"]) <= 0.0:
			_puffs.erase(pf)
	if visible:
		_open_t += delta
		if bale == null or not is_instance_valid(bale) or bale.carried or bale.slot < 0:
			visible = false
			closed.emit()
		queue_redraw()

func _local(p: Vector2) -> Vector2:
	return p - get_global_rect().position

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		_idx = -1
		return
	var pos := Vector2.ZERO
	var kind := ""
	var id := -1
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		pos = t.position
		id = t.index
		kind = "down" if t.pressed else "up"
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		pos = d.position
		id = d.index
		kind = "drag"
	elif not touch_mode and e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := e as InputEventMouseButton
		pos = m.position
		id = 99
		kind = "down" if m.pressed else "up"
	elif not touch_mode and e is InputEventMouseMotion:
		pos = (e as InputEventMouseMotion).position
		id = 99
		kind = "drag"
	else:
		return
	var lp := _local(pos)
	if kind == "down":
		if _idx == -1 and Rect2(Vector2.ZERO, size).has_point(lp):
			if _close_rect().grow(6).has_point(lp):
				visible = false
				closed.emit()
				return
			if _ad_rect().grow(4).has_point(lp):
				request_auto_cut.emit()
				return
			_idx = id
			_last = lp
			_scissor_pos = lp
			_try_tap_cut(lp)
	elif kind == "up":
		if id == _idx:
			_idx = -1
	elif kind == "drag" and id == _idx:
		_scissor_pos = lp
		if (lp - _last).length() > 2.0:
			_scissor_angle = atan2(lp.y - _last.y, lp.x - _last.x)
		swipe(_last, lp)
		_last = lp

func _remaining_count() -> int:
	var c := 0
	for v in cut:
		if not v:
			c += 1
	return c

func _spawn_cut_sparks(at: Vector2, heavy: bool) -> void:
	var cnt := 18 if heavy else 10
	for k in cnt:
		var ang := randf_range(0.0, TAU)
		var spd := randf_range(90.0, 260.0 if heavy else 190.0)
		_sparks.append({
			"p": at,
			"v": Vector2(cos(ang), sin(ang)) * spd,
			"life": randf_range(0.22, 0.48),
			"col": Color("ffd84a") if (heavy or rush_mode or k % 2 == 0) else Color("d8e6ff"),
		})

func _cut_strap(i: int, hit_y: float) -> void:
	if i < 0 or i >= strap_n or cut[i]:
		return
	cut[i] = true
	recoil[i] = 0.01
	_chomp = 1.0
	var rem := _remaining_count()
	var is_last := rem == 0
	_spawn_cut_sparks(Vector2(_strap_x(i), hit_y), is_last)
	if sfx:
		if is_last:
			sfx.play("steel_snap_heavy", randf_range(0.95, 1.05), 1.0)
			sfx.play("bale_poof", randf_range(0.95, 1.06), 0.5)
		else:
			sfx.play("steel_snip", randf_range(0.88, 1.14), 0.0)

func _try_tap_cut(lp: Vector2) -> void:
	if phase != "straps":
		return
	var r := _bale_rect().grow(18)
	if not r.has_point(lp):
		return
	if rush_mode:
		# One-tap cut during Mill Rush!
		for i in strap_n:
			if not cut[i]:
				_cut_strap(i, lp.y)
		_finish_cut()
		return
	var best := -1
	var reach := 28.0 + scissor_lvl * 8.0
	var bd := reach
	for i in strap_n:
		if cut[i]:
			continue
		var d := absf(lp.x - _strap_x(i))
		if d < bd:
			bd = d
			best = i
	if best >= 0:
		_cut_strap(best, lp.y)
		# Heavy Tesoura Lv 3 cuts 2 steel bands in one snip!
		if scissor_lvl >= 3 and _remaining_count() > 0:
			for nb in [best + 1, best - 1]:
				if nb >= 0 and nb < strap_n and not cut[nb]:
					_cut_strap(nb, lp.y)
					break
		if _remaining_count() == 0:
			_finish_cut()
	else:
		_misses += 1

func swipe(a: Vector2, b: Vector2) -> void:
	if phase != "straps":
		return
	var r := _bale_rect().grow(18)
	if rush_mode and r.has_point(b):
		for i in strap_n:
			if not cut[i]:
				_cut_strap(i, b.y)
		_finish_cut()
		return
	var cut_this_swipe := 0
	for i in strap_n:
		if cut[i]:
			continue
		var xs := _strap_x(i)
		if (a.x - xs) * (b.x - xs) <= 0.0 and absf(b.x - a.x) > 1.0:
			var yy := lerpf(a.y, b.y, clampf((xs - a.x) / (b.x - a.x), 0.0, 1.0))
			if yy > r.position.y and yy < r.end.y:
				_cut_strap(i, yy)
				cut_this_swipe += 1
				if scissor_lvl >= 3 and cut_this_swipe == 1 and _remaining_count() > 0:
					for nb in [i + 1, i - 1]:
						if nb >= 0 and nb < strap_n and not cut[nb]:
							_cut_strap(nb, yy)
							break
	if _remaining_count() == 0:
		_finish_cut()

func _finish_cut() -> void:
	last_clean_cut = (_open_t <= 2.8 and _misses == 0)
	phase = "done"
	visible = false
	done.emit(bale)

func auto_complete() -> void:
	cut_all_for_test()

func cut_all_for_test() -> void:
	for i in strap_n:
		cut[i] = true
		recoil[i] = 1.0
	last_clean_cut = true
	phase = "done"
	visible = false
	done.emit(bale)

func _draw() -> void:
	draw_style_box(_sb, Rect2(Vector2.ZERO, size))
	var f := get_theme_font("font", "Label")
	var title := "MILL RUSH: 1-TAP TO SNAP ALL BANDS!" if rush_mode else ("TESOURA: SWIPE OR TAP STEEL BANDS" if scissor_lvl < 3 else "HEAVY TESOURA (2x CUT!): SNAP STEEL BANDS")
	draw_string_outline(f, Vector2(12, 40), title, HORIZONTAL_ALIGNMENT_CENTER, size.x - 68, 19, 6, Color(0, 0, 0, 0.55))
	draw_string(f, Vector2(12, 40), title, HORIZONTAL_ALIGNMENT_CENTER, size.x - 68, 19, Color("ffd21a"))
	# Close button
	var cr := _close_rect()
	draw_circle(cr.get_center(), 19, Color("e0453a"))
	draw_arc(cr.get_center(), 19, 0, TAU, 24, Color.WHITE, 2.5, true)
	draw_line(cr.get_center() + Vector2(-7, -7), cr.get_center() + Vector2(7, 7), Color.WHITE, 3.5)
	draw_line(cr.get_center() + Vector2(7, -7), cr.get_center() + Vector2(-7, 7), Color.WHITE, 3.5)

	# Bale body coloured by actual material
	var r := _bale_rect()
	var mat_col := Color("f4f0e6")
	var mat_name := "COTTON"
	if bale != null and is_instance_valid(bale):
		var md := Econ.material_def(bale.material_id)
		mat_col = Color(String(md["bale"]))
		mat_name = String(md["name"]).to_upper()
	var sb := StyleBoxFlat.new()
	sb.bg_color = mat_col
	sb.set_corner_radius_all(18)
	sb.shadow_size = 7
	sb.shadow_offset = Vector2(0, 5)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	draw_style_box(sb, r)
	for a in _arcs:
		var v: Vector3 = a
		var p := r.position + Vector2(v.x * r.size.x, v.y * r.size.y)
		draw_arc(p, v.z, PI * 0.1, PI * 0.9, 8, mat_col.darkened(0.18), 2.0, true)
	draw_string_outline(f, Vector2(r.position.x, r.position.y + 26), mat_name + " BALE", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, 4, Color(0, 0, 0, 0.45))
	draw_string(f, Vector2(r.position.x, r.position.y + 26), mat_name + " BALE", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, Color(1, 1, 1, 0.85))

	# Metallic grey tensioned STEEL wire/bands with shine + recoil whip-back when snapped
	for i in strap_n:
		var xs := _strap_x(i)
		var steel_dark := Color("58626e")
		var steel_mid := Color("9aa4b0")
		var steel_hi := Color("e6eef7")
		if not cut[i]:
			draw_rect(Rect2(xs - 7, r.position.y - 8, 14, r.size.y + 16), steel_dark)
			draw_rect(Rect2(xs - 5, r.position.y - 8, 10, r.size.y + 16), steel_mid)
			draw_rect(Rect2(xs - 3, r.position.y - 8, 3, r.size.y + 16), steel_hi)
			# Tension crimp seal in the middle
			draw_rect(Rect2(xs - 9, r.get_center().y - 10, 18, 20), Color("707b87"))
			draw_rect(Rect2(xs - 6, r.get_center().y - 7, 12, 14), steel_hi)
		else:
			# Whipping recoiled steel ends flying outward
			var rc := recoil[i]
			var whip := 24.0 + rc * 34.0
			var curl := sin(rc * PI * 3.0) * 14.0 * (1.0 - rc * 0.6)
			var top_pts := PackedVector2Array([
				Vector2(xs - 5, r.position.y - 8),
				Vector2(xs + 5, r.position.y - 8),
				Vector2(xs + whip + curl, r.position.y + 16 - rc * 24.0),
				Vector2(xs + whip - 8 + curl, r.position.y + 24 - rc * 24.0),
			])
			var bot_pts := PackedVector2Array([
				Vector2(xs - 5, r.end.y + 8),
				Vector2(xs + 5, r.end.y + 8),
				Vector2(xs - whip - curl, r.end.y - 16 + rc * 24.0),
				Vector2(xs - whip + 8 - curl, r.end.y - 24 + rc * 24.0),
			])
			draw_colored_polygon(top_pts, steel_mid)
			draw_colored_polygon(bot_pts, steel_mid)

	# Metallic sparks
	for s in _sparks:
		var sp: Vector2 = s["p"]
		var sc: Color = s["col"]
		sc.a = clampf(float(s["life"]) * 2.5, 0.0, 1.0)
		draw_circle(sp, 3.5, sc)
		draw_line(sp, sp - (s["v"] as Vector2) * 0.03, sc, 2.5)

	# Big chunky industrial scissors ("TESOURA")
	var spos := _scissor_pos
	if _idx == -1:
		# Animate hovering over next uncut steel band
		var nxt := 0
		while nxt < strap_n and cut[nxt]:
			nxt += 1
		if nxt < strap_n:
			var k := fmod(_t * 1.15, 1.0)
			spos = Vector2(_strap_x(nxt) - 46.0 + 92.0 * k, r.get_center().y + sin(k * PI) * 14.0)
			_scissor_angle = -0.15
	_draw_tesoura(spos, _scissor_angle, _chomp)

	# Auto-Cut Rewarded Ad button
	var ar := _ad_rect()
	var asb := StyleBoxFlat.new()
	asb.bg_color = Color("7d4cff")
	asb.set_corner_radius_all(10)
	draw_style_box(asb, ar)
	draw_string(f, Vector2(ar.position.x, ar.position.y + 24), "▶ AD: AUTO-CUT 60s", HORIZONTAL_ALIGNMENT_CENTER, ar.size.x, 16, Color.WHITE)

func _draw_tesoura(pos: Vector2, ang: float, chomp: float) -> void:
	draw_set_transform(pos, ang, Vector2.ONE)
	var spread := lerpf(0.38, 0.04, chomp)
	var blade_col := Color("dde6f0")
	var blade_edge := Color("6b7685")
	var handle_col := Color("e6392c") if scissor_lvl < 3 else Color("f6b81c")
	# Upper blade + handle
	var b1 := PackedVector2Array([
		Vector2(-8, -4), Vector2(56, -2 - spread * 24.0), Vector2(46, 5 - spread * 16.0), Vector2(-6, 4)
	])
	draw_colored_polygon(b1, blade_col)
	draw_polyline(b1, blade_edge, 2.0, true)
	draw_line(Vector2(-6, -2), Vector2(-36, -16 - spread * 12.0), handle_col, 7.0, true)
	draw_arc(Vector2(-46, -18 - spread * 14.0), 13.0, 0, TAU, 18, handle_col, 6.0, true)
	# Lower blade + handle
	var b2 := PackedVector2Array([
		Vector2(-8, 4), Vector2(56, 2 + spread * 24.0), Vector2(46, -5 + spread * 16.0), Vector2(-6, -4)
	])
	draw_colored_polygon(b2, blade_col.darkened(0.08))
	draw_polyline(b2, blade_edge, 2.0, true)
	draw_line(Vector2(-6, 2), Vector2(-36, 16 + spread * 12.0), handle_col, 7.0, true)
	draw_arc(Vector2(-46, 18 + spread * 14.0), 13.0, 0, TAU, 18, handle_col, 6.0, true)
	# Heavy steel pivot bolt
	draw_circle(Vector2(0, 0), 6.5, Color("3a424d"))
	draw_circle(Vector2(0, 0), 3.5, Color("f0f4f8"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
