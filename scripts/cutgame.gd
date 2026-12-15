class_name CutGame
extends Control

signal done(bale: Bale)
signal closed

var bale: Bale
var sfx: Sfx
var cut := [false, false, false]
var wrap := 0.0
var phase := "straps"
var _idx := -1
var _last := Vector2.ZERO
var _t := 0.0
var _whoosh := 0.0
var _arcs: Array = []
var touch_mode := false
var _sb := StyleBoxFlat.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_mode = DisplayServer.is_touchscreen_available()
	_sb.bg_color = Color(0.09, 0.2, 0.42, 0.94)
	_sb.border_color = Color(1, 1, 1, 0.95)
	_sb.set_border_width_all(3)
	_sb.set_corner_radius_all(20)
	_sb.shadow_size = 8
	_sb.shadow_color = Color(0, 0, 0, 0.4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 40:
		_arcs.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(4.0, 10.0)))

func open_for(b: Bale) -> void:
	bale = b
	cut = [false, false, false]
	wrap = 0.0
	phase = "straps"
	_idx = -1
	visible = true

func _bale_rect() -> Rect2:
	return Rect2(70, 78, size.x - 140, size.y - 120)

func _close_rect() -> Rect2:
	return Rect2(size.x - 52, 8, 44, 44)

func _strap_x(i: int) -> float:
	var r := _bale_rect()
	return r.position.x + r.size.x * (0.25 + i * 0.25)

func _process(delta: float) -> void:
	_t += delta
	_whoosh = maxf(0.0, _whoosh - delta)
	if visible:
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
			_idx = id
			_last = lp
	elif kind == "up":
		if id == _idx:
			_idx = -1
	elif kind == "drag" and id == _idx:
		swipe(_last, lp)
		_last = lp

func swipe(a: Vector2, b: Vector2) -> void:
	var r := _bale_rect().grow(16)
	if phase == "straps":
		for i in 3:
			if cut[i]:
				continue
			var xs := _strap_x(i)
			if (a.x - xs) * (b.x - xs) <= 0.0 and absf(b.x - a.x) > 1.0:
				var yy := lerpf(a.y, b.y, clampf((xs - a.x) / (b.x - a.x), 0.0, 1.0))
				if yy > r.position.y and yy < r.end.y:
					cut[i] = true
					if sfx:
						sfx.play("snip", randf_range(0.9, 1.15))
		if cut[0] and cut[1] and cut[2]:
			phase = "wrap"
	elif phase == "wrap":
		if b.y < a.y and r.has_point(b):
			wrap += (a.y - b.y) / (r.size.y * 1.5)
			if _whoosh <= 0.0 and sfx:
				sfx.play("whoosh", randf_range(0.9, 1.2))
				_whoosh = 0.45
			if wrap >= 1.0:
				wrap = 1.0
				phase = "done"
				visible = false
				done.emit(bale)

func auto_complete() -> void:
	cut = [true, true, true]
	wrap = 1.0
	phase = "done"
	visible = false
	done.emit(bale)

func _draw() -> void:
	draw_style_box(_sb, Rect2(Vector2.ZERO, size))
	var f := get_theme_font("font", "Label")
	var title := "SWIPE ACROSS TO CUT THE STRAPS" if phase == "straps" else "SWIPE UP TO PULL OFF THE WRAP"
	draw_string_outline(f, Vector2(16, 42), title, HORIZONTAL_ALIGNMENT_CENTER, size.x - 80, 21, 6, Color(0, 0, 0, 0.5))
	draw_string(f, Vector2(16, 42), title, HORIZONTAL_ALIGNMENT_CENTER, size.x - 80, 21, Color("ffe14a"))
	var cr := _close_rect()
	draw_circle(cr.get_center(), 20, Color("e0453a"))
	draw_arc(cr.get_center(), 20, 0, TAU, 24, Color.WHITE, 2.5, true)
	draw_line(cr.get_center() + Vector2(-8, -8), cr.get_center() + Vector2(8, 8), Color.WHITE, 4.0)
	draw_line(cr.get_center() + Vector2(8, -8), cr.get_center() + Vector2(-8, 8), Color.WHITE, 4.0)
	var r := _bale_rect()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("f4f0e6")
	sb.set_corner_radius_all(18)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 5)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	draw_style_box(sb, r)
	for a in _arcs:
		var v: Vector3 = a
		var p := r.position + Vector2(v.x * r.size.x, v.y * r.size.y)
		draw_arc(p, v.z, PI * 0.1, PI * 0.9, 8, Color(0.75, 0.72, 0.66, 0.6), 2.0, true)
	if wrap < 1.0:
		var wr := Rect2(r.position + Vector2(-6, -6 - wrap * r.size.y), r.size + Vector2(12, 12))
		var ws := StyleBoxFlat.new()
		ws.bg_color = Color(0.8, 0.9, 1.0, 0.5 * (1.0 - wrap * 0.6))
		ws.border_color = Color(1, 1, 1, 0.7)
		ws.set_border_width_all(2)
		ws.set_corner_radius_all(20)
		draw_style_box(ws, wr)
		for i in 4:
			var x0 := wr.position.x + 20 + i * wr.size.x * 0.25
			draw_line(Vector2(x0, wr.position.y + 10), Vector2(x0 + 30, wr.position.y + 50), Color(1, 1, 1, 0.55), 3.0, true)
	for i in 3:
		var xs := _strap_x(i)
		var sc := Color("2a62d6")
		if not cut[i]:
			draw_rect(Rect2(xs - 8, r.position.y - 8, 16, r.size.y + 16), sc)
			draw_rect(Rect2(xs - 8, r.position.y - 8, 5, r.size.y + 16), sc.lightened(0.25))
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(xs - 8, r.position.y - 8), Vector2(xs + 8, r.position.y - 8), Vector2(xs + 26, r.position.y + 30), Vector2(xs + 12, r.position.y + 34)]), sc.darkened(0.2))
			draw_colored_polygon(PackedVector2Array([Vector2(xs - 8, r.end.y + 8), Vector2(xs + 8, r.end.y + 8), Vector2(xs - 10, r.end.y - 30), Vector2(xs - 24, r.end.y - 26)]), sc.darkened(0.2))
	# hint
	var k := fmod(_t, 1.2) / 1.2
	if phase == "straps":
		var nxt := 0
		while nxt < 3 and cut[nxt]:
			nxt += 1
		if nxt < 3:
			var xs := _strap_x(nxt)
			var hp := Vector2(xs - 60 + 120 * k, r.get_center().y)
			_hand(hp)
	elif phase == "wrap":
		var hp2 := Vector2(r.get_center().x, r.end.y - 20 - (r.size.y - 40) * k)
		_hand(hp2)
		draw_colored_polygon(PackedVector2Array([Vector2(r.get_center().x, r.position.y - 4), Vector2(r.get_center().x - 22, r.position.y + 26), Vector2(r.get_center().x + 22, r.position.y + 26)]), Color(1, 0.85, 0.2, 0.9))
	var bar := Rect2(r.position.x, size.y - 30, r.size.x, 12)
	draw_rect(bar, Color(0, 0, 0, 0.35))
	var prog := (float(int(cut[0]) + int(cut[1]) + int(cut[2])) / 3.0) * 0.5 + wrap * 0.5
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * prog, bar.size.y)), Color("4cd964"))

func _hand(p: Vector2) -> void:
	draw_circle(p + Vector2(3, 4), 16, Color(0, 0, 0, 0.3))
	draw_circle(p, 16, Color(1, 1, 1, 0.9))
	draw_circle(p, 9, Color("ffb13b"))
