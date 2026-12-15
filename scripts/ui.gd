class_name UI
extends RefCounted
## Shared UI building helpers (styles, labels, chunky buttons, currency icons).

static var font: Font
static var click_cb: Callable

class Icon extends Control:
	var kind := "coin"
	func _init(k := "coin", s := 36.0) -> void:
		kind = k
		custom_minimum_size = Vector2(s, s)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		match kind:
			"coin":
				draw_circle(c + Vector2(0, r * 0.08), r, Color("b9770e"))
				draw_circle(c, r, Color("ffc928"))
				draw_circle(c, r * 0.72, Color("ffdd55"))
				draw_arc(c, r * 0.72, 0, TAU, 24, Color("e0a312"), r * 0.1)
				draw_rect(Rect2(c - Vector2(r * 0.12, r * 0.38), Vector2(r * 0.24, r * 0.76)), Color("e0a312"))
				draw_circle(c + Vector2(-r * 0.35, -r * 0.4), r * 0.14, Color(1, 1, 1, 0.8))
			"gem":
				var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.9, -r * 0.25), c + Vector2(0, r), c + Vector2(-r * 0.9, -r * 0.25)])
				draw_colored_polygon(pts, Color("2fa8ff"))
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.9, -r * 0.25), c + Vector2(0, -r * 0.05), c + Vector2(-r * 0.9, -r * 0.25)]), Color("8fdcff"))
				draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.2, -r * 0.75), c + Vector2(r * 0.2, -r * 0.55), c + Vector2(-r * 0.4, -r * 0.3)]), Color(1, 1, 1, 0.85))
				draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color("1662b0"), 2.0, true)
			"star":
				var sp := PackedVector2Array()
				for i in 10:
					var a := -PI / 2 + i * PI / 5.0
					var rr := r if i % 2 == 0 else r * 0.45
					sp.append(c + Vector2(cos(a), sin(a)) * rr)
				draw_colored_polygon(sp, Color("ffd21a"))
				sp.append(sp[0])
				draw_polyline(sp, Color("c98a00"), 2.0, true)
			"bolt":
				var bp := PackedVector2Array([c + Vector2(r * 0.15, -r), c + Vector2(-r * 0.55, r * 0.15), c + Vector2(-r * 0.05, r * 0.15), c + Vector2(-r * 0.2, r), c + Vector2(r * 0.6, -r * 0.2), c + Vector2(r * 0.08, -r * 0.2)])
				draw_colored_polygon(bp, Color("ffd21a"))
			"ad":
				draw_rect(Rect2(c - Vector2(r, r * 0.7), Vector2(r * 2, r * 1.4)), Color("ffffff"), true)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.3, -r * 0.4), c + Vector2(r * 0.45, 0), c + Vector2(-r * 0.3, r * 0.4)]), Color("e8392c"))
			"lock":
				draw_arc(c + Vector2(0, -r * 0.2), r * 0.45, PI, TAU, 16, Color("e9eef5"), r * 0.18)
				draw_rect(Rect2(c + Vector2(-r * 0.65, -r * 0.2), Vector2(r * 1.3, r * 1.1)), Color("e9eef5"))
				draw_circle(c + Vector2(0, r * 0.3), r * 0.15, Color("39414f"))

static func style(col: Color, radius := 18, border := 3, border_col := Color(0, 0, 0, 0.35), shadow := 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border)
	sb.border_color = border_col
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = shadow
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

static func label(parent: Node, text: String, fsize: int, col := Color.WHITE, align := HORIZONTAL_ALIGNMENT_CENTER, outline := 8) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.09, 0.16, 0.9))
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent:
		parent.add_child(l)
	return l

static func button(parent: Node, text: String, col: Color, cb: Callable, fsize := 26, minsize := Vector2(220, 64)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = minsize
	b.add_theme_font_size_override("font_size", fsize)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.5))
	b.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.15, 0.85))
	b.add_theme_constant_override("outline_size", 7)
	var sb := style(col, 20, 0, Color(0, 0, 0, 0), 5)
	sb.border_width_bottom = 6
	sb.border_color = col.darkened(0.35)
	b.add_theme_stylebox_override("normal", sb)
	var sh := sb.duplicate() as StyleBoxFlat
	sh.bg_color = col.lightened(0.12)
	b.add_theme_stylebox_override("hover", sh)
	var sp := sb.duplicate() as StyleBoxFlat
	sp.bg_color = col.darkened(0.1)
	sp.border_width_bottom = 2
	sp.content_margin_top = 12
	b.add_theme_stylebox_override("pressed", sp)
	var sd := sb.duplicate() as StyleBoxFlat
	sd.bg_color = Color(0.45, 0.48, 0.55)
	sd.border_color = Color(0.3, 0.32, 0.38)
	b.add_theme_stylebox_override("disabled", sd)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void:
		if click_cb.is_valid():
			click_cb.call()
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(0.92, 0.92), 0.05)
		tw.tween_property(b, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		cb.call())
	if parent:
		parent.add_child(b)
	return b

static func icon_button(parent: Node, icon: String, text: String, col: Color, cb: Callable, fsize := 22, minsize := Vector2(200, 60)) -> Button:
	var b := button(parent, "", col, cb, fsize, minsize)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 8)
	b.add_child(h)
	if icon != "":
		h.add_child(Icon.new(icon, fsize * 1.3))
	var l := label(h, text, fsize)
	l.name = "L"
	return b

static func set_icon_button_text(b: Button, text: String) -> void:
	var l := b.find_child("L", true, false) as Label
	if l:
		l.text = text

static func panel(parent: Node, col := Color("1d2a44"), radius := 26) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := style(col, radius, 4, Color(1, 1, 1, 0.14), 14)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	p.add_theme_stylebox_override("panel", sb)
	if parent:
		parent.add_child(p)
	return p

static func place(c: Control, anchor: int, pos: Vector2, sz: Vector2) -> void:
	c.set_anchors_preset(anchor)
	var ax := c.anchor_left
	var ay := c.anchor_top
	c.offset_left = pos.x - ax * 0.0
	c.offset_top = pos.y
	c.offset_right = pos.x + sz.x
	c.offset_bottom = pos.y + sz.y
	if ax >= 0.5 and ax < 1.0:
		c.offset_left = pos.x - sz.x * 0.5
		c.offset_right = pos.x + sz.x * 0.5
	elif ax >= 1.0:
		c.offset_left = -pos.x - sz.x
		c.offset_right = -pos.x
	if ay >= 0.5 and ay < 1.0:
		c.offset_top = pos.y - sz.y * 0.5
		c.offset_bottom = pos.y + sz.y * 0.5
	elif ay >= 1.0:
		c.offset_top = -pos.y - sz.y
		c.offset_bottom = -pos.y

static func fmt(n: float) -> String:
	var v := absf(n)
	var s := ""
	if v >= 1e9:
		s = "%.2fB" % (v / 1e9)
	elif v >= 1e6:
		s = "%.2fM" % (v / 1e6)
	elif v >= 1e4:
		s = "%.1fK" % (v / 1e3)
	else:
		s = str(int(v))
	return ("-" if n < 0 else "") + s

static func pop_in(c: Control, delay := 0.0) -> void:
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(0.6, 0.6)
	c.modulate.a = 0.0
	var tw := c.create_tween()
	tw.tween_interval(delay)
	tw.set_parallel(true)
	tw.tween_property(c, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.18)

static func badge(parent: Control, n: int) -> void:
	var old := parent.get_node_or_null("Badge")
	if old:
		old.queue_free()
	if n <= 0:
		return
	var p := Panel.new()
	p.name = "Badge"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := style(Color("ff3b30"), 16, 3, Color.WHITE, 2)
	p.add_theme_stylebox_override("panel", sb)
	p.size = Vector2(32, 32)
	p.position = Vector2(parent.size.x - 22, -10)
	parent.add_child(p)
	var l := label(p, str(n), 18)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
