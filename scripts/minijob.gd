class_name MiniJob
extends Control
## Small station mini-games: "tap" (rapid taps), "timing" (stop needle in green), "hold" (hold to fill).
## Works with multi-touch (only touches inside its rect) so the forklift driver keeps control.

signal finished(id: int, ok: bool)

var kind := "tap"
var title := ""
var job_id := -1
var progress := 0.0
var needle := 0.0
var needle_dir := 1.0
var green := Vector2(0.4, 0.6)
var hits := 0
var holding := false
var _idx := -1
var _t := 0.0
var _flash := 0.0
var touch_mode := false
var sfx: Sfx
var font: Font
var accent := Color("ff8a00")

func _ready() -> void:
	touch_mode = DisplayServer.is_touchscreen_available()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = load("res://fonts/LilitaOne-Regular.ttf") as Font

func open(k: String, t: String, id: int) -> void:
	kind = k
	title = t
	job_id = id
	progress = 0.0
	hits = 0
	holding = false
	_idx = -1
	needle = 0.0
	var w := randf_range(0.16, 0.22)
	var c := randf_range(0.3, 0.7)
	green = Vector2(c - w * 0.5, c + w * 0.5)
	visible = true
	pivot_offset = size * 0.5
	scale = Vector2(0.7, 0.7)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func close(ok: bool) -> void:
	visible = false
	finished.emit(job_id, ok)

func _close_rect() -> Rect2:
	return Rect2(Vector2(size.x - 56, 8), Vector2(48, 48))

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_flash = maxf(0.0, _flash - delta * 3.0)
	match kind:
		"tap":
			progress = maxf(0.0, progress - delta * 0.08)
		"timing":
			needle += needle_dir * delta * (0.9 + hits * 0.25)
			if needle > 1.0:
				needle = 1.0
				needle_dir = -1.0
			elif needle < 0.0:
				needle = 0.0
				needle_dir = 1.0
		"hold":
			if holding:
				progress += delta / 0.55
				if sfx and fmod(_t, 0.12) < delta:
					sfx.play("tick", 0.8 + progress)
			else:
				progress = maxf(0.0, progress - delta * 0.6)
	if progress >= 1.0:
		progress = 1.0
		if sfx:
			sfx.play("fix")
		close(true)
	queue_redraw()

func _press(p: Vector2) -> void:
	if _close_rect().has_point(p):
		visible = false
		finished.emit(job_id, false)
		return
	match kind:
		"tap":
			progress += 0.11
			_flash = 1.0
			if sfx:
				sfx.play("pop", 0.9 + progress * 0.6, -3.0)
		"timing":
			if needle >= green.x and needle <= green.y:
				hits += 1
				progress = hits / 2.0
				_flash = 1.0
				if sfx:
					sfx.play("chime", 1.0 + hits * 0.1)
				var w := (green.y - green.x) * 0.85
				var c := randf_range(0.25, 0.75)
				green = Vector2(c - w * 0.5, c + w * 0.5)
			else:
				if sfx:
					sfx.play("fail", 1.4, -6.0)
		"hold":
			holding = true

func _release() -> void:
	holding = false

func _input(e: InputEvent) -> void:
	if not visible or not is_visible_in_tree():
		return
	var r := get_global_rect()
	if e is InputEventScreenTouch:
		touch_mode = true
		var st := e as InputEventScreenTouch
		var lp := get_global_transform_with_canvas().affine_inverse() * st.position
		if st.pressed and _idx == -1 and Rect2(Vector2.ZERO, size).has_point(lp):
			_idx = st.index
			_press(lp)
			get_viewport().set_input_as_handled()
		elif not st.pressed and st.index == _idx:
			_idx = -1
			_release()
	elif e is InputEventMouseButton and not touch_mode:
		var mb := e as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		var lp2 := get_global_transform_with_canvas().affine_inverse() * mb.position
		if mb.pressed and Rect2(Vector2.ZERO, size).has_point(lp2):
			_press(lp2)
			get_viewport().set_input_as_handled()
		elif not mb.pressed:
			_release()
	r = r

func _draw() -> void:
	var sz := size
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("16264a").lerp(Color("2a4a8a"), _flash * 0.5)
	sb.set_corner_radius_all(24)
	sb.set_border_width_all(4)
	sb.border_color = accent
	sb.shadow_size = 10
	sb.shadow_color = Color(0, 0, 0, 0.4)
	draw_style_box(sb, Rect2(Vector2.ZERO, sz))
	draw_string_outline(font, Vector2(20, 46), title, HORIZONTAL_ALIGNMENT_LEFT, sz.x - 80, 28, 8, Color(0, 0, 0, 0.6))
	draw_string(font, Vector2(20, 46), title, HORIZONTAL_ALIGNMENT_LEFT, sz.x - 80, 28, Color("ffe14a"))
	var cr := _close_rect()
	draw_circle(cr.get_center(), 22, Color("5b6b85"))
	draw_line(cr.get_center() + Vector2(-9, -9), cr.get_center() + Vector2(9, 9), Color.WHITE, 4)
	draw_line(cr.get_center() + Vector2(9, -9), cr.get_center() + Vector2(-9, 9), Color.WHITE, 4)
	var hint := ""
	match kind:
		"tap":
			hint = "TAP TAP TAP!"
			var c := Vector2(sz.x * 0.5, sz.y * 0.55)
			var r := 70.0 + 8.0 * sin(_t * 12.0) + _flash * 10.0
			draw_circle(c, r + 6, Color(0, 0, 0, 0.3))
			draw_circle(c, r, accent.lerp(Color.WHITE, _flash * 0.4))
			draw_string(font, c + Vector2(-60, 14), "TAP!", HORIZONTAL_ALIGNMENT_CENTER, 120, 40, Color.WHITE)
		"timing":
			hint = "TAP WHEN THE NEEDLE IS IN THE GREEN (%d/2)" % hits
			var bar := Rect2(30, sz.y * 0.48, sz.x - 60, 46)
			draw_rect(bar, Color("0d1730"))
			draw_rect(Rect2(bar.position.x + bar.size.x * green.x, bar.position.y, bar.size.x * (green.y - green.x), bar.size.y), Color("33d96a"))
			var nx := bar.position.x + bar.size.x * needle
			draw_rect(Rect2(nx - 5, bar.position.y - 14, 10, bar.size.y + 28), Color.WHITE)
		"hold":
			hint = "HOLD TO FIX"
			var c2 := Vector2(sz.x * 0.5, sz.y * 0.55)
			draw_circle(c2, 74, Color(0, 0, 0, 0.3))
			draw_arc(c2, 66, -PI / 2, -PI / 2 + TAU * progress, 48, Color("33d96a"), 14)
			draw_circle(c2, 52, accent if not holding else accent.lightened(0.3))
			draw_string(font, c2 + Vector2(-60, 12), "HOLD", HORIZONTAL_ALIGNMENT_CENTER, 120, 34, Color.WHITE)
	draw_string(font, Vector2(20, sz.y - 54), hint, HORIZONTAL_ALIGNMENT_LEFT, sz.x - 40, 20, Color("cfe0ff"))
	var pb := Rect2(20, sz.y - 40, sz.x - 40, 22)
	draw_rect(pb, Color("0d1730"))
	draw_rect(Rect2(pb.position, Vector2(pb.size.x * progress, pb.size.y)), Color("ffd21a"))
