class_name Joystick
extends Control

var value := Vector2.ZERO
var radius := 80.0
var _idx := -1
var _knob := Vector2.ZERO
var touch_mode := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_mode = DisplayServer.is_touchscreen_available()

func _center() -> Vector2:
	return get_global_rect().get_center()

func _hit(p: Vector2) -> bool:
	return get_global_rect().grow(70).has_point(p)

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		if _idx != -1:
			release()
		return
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed and _idx == -1 and _hit(t.position):
			_idx = t.index
			_update(t.position)
		elif not t.pressed and t.index == _idx:
			release()
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		if d.index == _idx:
			_update(d.position)
	elif not touch_mode:
		if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var m := e as InputEventMouseButton
			if m.pressed and _idx == -1 and _hit(m.position):
				_idx = 99
				_update(m.position)
			elif not m.pressed and _idx == 99:
				release()
		elif e is InputEventMouseMotion and _idx == 99:
			_update((e as InputEventMouseMotion).position)

func _update(p: Vector2) -> void:
	var d := p - _center()
	if d.length() > radius:
		d = d.normalized() * radius
	_knob = d
	value = d / radius
	queue_redraw()

func release() -> void:
	_idx = -1
	_knob = Vector2.ZERO
	value = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	draw_circle(c + Vector2(0, 5), radius + 14, Color(0, 0, 0, 0.25))
	draw_circle(c, radius + 14, Color(0.12, 0.22, 0.42, 0.55))
	draw_arc(c, radius + 14, 0, TAU, 48, Color(1, 1, 1, 0.85), 4.0, true)
	draw_arc(c, radius * 0.55, 0, TAU, 32, Color(1, 1, 1, 0.18), 2.0, true)
	for i in 4:
		var a := i * PI / 2
		var p := c + Vector2(cos(a), sin(a)) * (radius - 4)
		var q := Vector2(cos(a), sin(a))
		var w := Vector2(-q.y, q.x)
		draw_colored_polygon(PackedVector2Array([p + q * 8, p - q * 4 + w * 8, p - q * 4 - w * 8]), Color(1, 1, 1, 0.5))
	var k := c + _knob
	draw_circle(k + Vector2(0, 4), 40, Color(0, 0, 0, 0.3))
	draw_circle(k, 40, Color("9fc2ff"))
	draw_circle(k, 34, Color("c8dbff"))
	draw_circle(k + Vector2(-10, -12), 12, Color(1, 1, 1, 0.55))
	draw_arc(k, 40, 0, TAU, 32, Color(1, 1, 1, 0.9), 3.0, true)
