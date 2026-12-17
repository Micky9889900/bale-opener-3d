class_name TButton
extends Control

signal pressed
signal released

var text := ""
var icon := ""
var color := Color("2f6fd6")
var held := false
var enabled := true
var pulse := false
var font_size := 20
var progress := -1.0
var _idx := -1
var _t := 0.0
var _sb := StyleBoxFlat.new()
var touch_mode := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_mode = DisplayServer.is_touchscreen_available()
	_sb.set_corner_radius_all(18)
	_sb.set_border_width_all(3)
	_sb.shadow_size = 6
	_sb.shadow_offset = Vector2(0, 4)
	_sb.shadow_color = Color(0, 0, 0, 0.35)
	_sb.anti_aliasing = true

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _hit(p: Vector2) -> bool:
	return get_global_rect().grow(6).has_point(p)

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		if held or _idx != -1:
			_up()
		return
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed and _idx == -1 and _hit(t.position):
			_idx = t.index
			_down()
		elif not t.pressed and t.index == _idx:
			_up()
	elif not touch_mode and e is InputEventMouseButton:
		var m := e as InputEventMouseButton
		if m.button_index == MOUSE_BUTTON_LEFT:
			if m.pressed and _idx == -1 and _hit(m.position):
				_idx = 99
				_down()
			elif not m.pressed and _idx == 99:
				_up()

func _down() -> void:
	held = true
	if enabled:
		pressed.emit()

func _up() -> void:
	var was := held
	held = false
	_idx = -1
	if was:
		released.emit()

func _draw() -> void:
	var c := color if enabled else Color("6b7380")
	if held and enabled:
		c = c.darkened(0.25)
	var off := Vector2(0, 3) if held else Vector2.ZERO
	_sb.bg_color = c
	_sb.border_color = Color(1, 1, 1, 0.95) if enabled else Color(1, 1, 1, 0.45)
	if pulse and enabled and fmod(_t, 0.6) < 0.3:
		_sb.border_color = Color("ffe14a")
		_sb.bg_color = c.lightened(0.15)
	draw_style_box(_sb, Rect2(off, size))
	var gl := StyleBoxFlat.new()
	gl.bg_color = Color(1, 1, 1, 0.13)
	gl.set_corner_radius_all(14)
	draw_style_box(gl, Rect2(off + Vector2(6, 5), Vector2(size.x - 12, size.y * 0.38)))
	var f := get_theme_font("font", "Label")
	var has_text := text != ""
	var ic := off + Vector2(size.x * 0.5, size.y * (0.4 if has_text else 0.5))
	var s := minf(size.x, size.y) * (0.22 if has_text else 0.3)
	if icon != "":
		_icon(icon, ic, s, Color.WHITE)
	if progress >= 0.0:
		draw_arc(ic, s * 1.6, -PI / 2, -PI / 2 + TAU * clampf(progress, 0.0, 1.0), 32, Color("ffe14a"), 5.0, true)
	if has_text:
		var lines := text.split("\n")
		var y0 := size.y - 12.0 - (lines.size() - 1) * (font_size + 2)
		if icon == "":
			y0 = size.y * 0.5 + font_size * 0.35 - (lines.size() - 1) * (font_size + 2) * 0.5
		for i in lines.size():
			var pos := off + Vector2(0, y0 + i * (font_size + 2))
			draw_string_outline(f, pos, lines[i], HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, 5, Color(0, 0, 0, 0.45))
			draw_string(f, pos, lines[i], HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color.WHITE)

func _icon(kind: String, c: Vector2, s: float, col: Color) -> void:
	match kind:
		"up":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(-s, 0)]), col)
			draw_rect(Rect2(c + Vector2(-s * 0.35, -0.05 * s), Vector2(s * 0.7, s * 0.95)), col)
		"down":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, s), c + Vector2(-s, 0), c + Vector2(s, 0)]), col)
			draw_rect(Rect2(c + Vector2(-s * 0.35, -s * 0.9), Vector2(s * 0.7, s * 0.95)), col)
		"scissors":
			draw_arc(c + Vector2(-s * 0.5, s * 0.6), s * 0.38, 0, TAU, 20, col, 4.0, true)
			draw_arc(c + Vector2(s * 0.5, s * 0.6), s * 0.38, 0, TAU, 20, col, 4.0, true)
			draw_line(c + Vector2(-s * 0.3, s * 0.3), c + Vector2(s * 0.55, -s * 1.0), col, 5.0, true)
			draw_line(c + Vector2(s * 0.3, s * 0.3), c + Vector2(-s * 0.55, -s * 1.0), col, 5.0, true)
			draw_circle(c + Vector2(0, -s * 0.05), 3.0, Color(0.2, 0.2, 0.3))
		"play":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.7, -s), c + Vector2(s, 0), c + Vector2(-s * 0.7, s)]), col)
		"stop":
			draw_rect(Rect2(c - Vector2(s, s) * 0.8, Vector2(s, s) * 1.6), col)
		"reset":
			draw_arc(c, s * 0.85, -PI * 0.3, PI * 1.4, 24, col, 5.0, true)
			var tip := c + Vector2(cos(-PI * 0.3), sin(-PI * 0.3)) * s * 0.85
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-s * 0.45, -s * 0.2), tip + Vector2(s * 0.3, -s * 0.45), tip + Vector2(s * 0.1, s * 0.4)]), col)
		"gauge":
			draw_arc(c + Vector2(0, s * 0.3), s, PI * 1.05, PI * 1.95, 24, col, 5.0, true)
			var a := PI * 1.2 + fmod(_t * 0.6, 1.0) * 0.0 + 0.9
			draw_line(c + Vector2(0, s * 0.3), c + Vector2(0, s * 0.3) + Vector2(cos(a), sin(a)) * s * 0.85, col, 4.0, true)
			draw_circle(c + Vector2(0, s * 0.3), 4.0, col)
		"pause":
			draw_rect(Rect2(c + Vector2(-s * 0.7, -s * 0.8), Vector2(s * 0.45, s * 1.6)), col)
			draw_rect(Rect2(c + Vector2(s * 0.25, -s * 0.8), Vector2(s * 0.45, s * 1.6)), col)
		"warn":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 1.05), c + Vector2(s * 1.1, s * 0.85), c + Vector2(-s * 1.1, s * 0.85)]), Color("ffe14a"))
			draw_rect(Rect2(c + Vector2(-3, -s * 0.5), Vector2(6, s * 0.75)), Color(0.15, 0.1, 0.1))
			draw_circle(c + Vector2(0, s * 0.55), 3.5, Color(0.15, 0.1, 0.1))
		"horn":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.9, -s * 0.3), c + Vector2(-s * 0.4, -s * 0.3), c + Vector2(s * 0.7, -s * 0.9), c + Vector2(s * 0.7, s * 0.9), c + Vector2(-s * 0.4, s * 0.3), c + Vector2(-s * 0.9, s * 0.3)]), col)
			for k in 3:
				draw_arc(c + Vector2(s * 0.7, 0), s * (0.35 + k * 0.28), -0.7, 0.7, 10, col, 3.0, true)
		"swap":
			draw_line(c + Vector2(-s, -s * 0.35), c + Vector2(s, -s * 0.35), col, 4.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(s * 1.1, -s * 0.35), c + Vector2(s * 0.5, -s * 0.8), c + Vector2(s * 0.5, s * 0.1)]), col)
			draw_line(c + Vector2(s, s * 0.45), c + Vector2(-s, s * 0.45), col, 4.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 1.1, s * 0.45), c + Vector2(-s * 0.5, 0.0), c + Vector2(-s * 0.5, s * 0.9)]), col)
