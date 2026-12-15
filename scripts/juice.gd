class_name Juice
extends CanvasLayer
## Screen-space feedback: number pops, coin bursts that fly to the counter, banners, confetti.

var game: Node
var coin_target := Vector2(150, 40)
var gem_target := Vector2(330, 40)
var _confetti: Array = []

class Confetto:
	var p := Vector2.ZERO
	var v := Vector2.ZERO
	var c := Color.WHITE
	var r := 0.0
	var vr := 0.0
	var life := 0.0
	var s := 8.0

class ConfettiDraw extends Control:
	var j: Juice
	func _draw() -> void:
		for f in j._confetti:
			var cf: Confetto = f
			draw_set_transform(cf.p, cf.r, Vector2.ONE)
			draw_rect(Rect2(Vector2(-cf.s * 0.5, -cf.s * 0.3), Vector2(cf.s, cf.s * 0.6)), cf.c)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

var cdraw: ConfettiDraw

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	cdraw = ConfettiDraw.new()
	cdraw.j = self
	cdraw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cdraw)
	cdraw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
	if _confetti.is_empty():
		return
	var keep: Array = []
	for f in _confetti:
		var cf: Confetto = f
		cf.life -= delta
		cf.v.y += 900.0 * delta
		cf.v *= 0.985
		cf.p += cf.v * delta
		cf.r += cf.vr * delta
		if cf.life > 0.0:
			keep.append(cf)
	_confetti = keep
	cdraw.queue_redraw()

func pop(text: String, pos: Vector2, col := Color("ffd21a"), fsize := 38, rise := 90.0, dur := 0.9) -> void:
	var l := UI.label(null, text, fsize, col, HORIZONTAL_ALIGNMENT_CENTER, 10)
	add_child(l)
	l.size = Vector2(400, 60)
	l.position = pos - Vector2(200, 30)
	l.pivot_offset = Vector2(200, 30)
	l.scale = Vector2(0.4, 0.4)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "scale", Vector2(1.15, 1.15), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - rise, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.35).set_delay(dur - 0.3)
	tw.chain().tween_callback(l.queue_free)

func world_pop(text: String, wpos: Vector3, col := Color("ffd21a"), fsize := 38) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(wpos):
		return
	pop(text, _to_canvas(cam.unproject_position(wpos)), col, fsize)

func _to_canvas(vp: Vector2) -> Vector2:
	# viewport pixels -> canvas coordinates (stretch mode canvas_items)
	var xf := get_viewport().get_final_transform()
	return xf.affine_inverse() * vp

func burst(kind: String, from: Vector2, count: int, on_each := Callable()) -> void:
	var to := coin_target if kind == "coin" else gem_target
	count = clampi(count, 1, 18)
	for i in count:
		var ic := UI.Icon.new(kind, 34.0)
		add_child(ic)
		ic.size = Vector2(34, 34)
		ic.position = from - Vector2(17, 17)
		var mid := from + Vector2(randf_range(-110, 110), randf_range(-120, 40))
		var tw := ic.create_tween()
		tw.tween_property(ic, "position", mid - Vector2(17, 17), 0.22 + randf() * 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.04 * i)
		tw.tween_property(ic, "position", to - Vector2(17, 17), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			if on_each.is_valid():
				on_each.call()
			ic.queue_free())

func world_burst(kind: String, wpos: Vector3, count: int) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(wpos):
		burst(kind, Vector2(640, 360), count, _tick)
		return
	burst(kind, _to_canvas(cam.unproject_position(wpos)), count, _tick)

func _tick() -> void:
	if game and game.sfx:
		game.sfx.play("coin", randf_range(0.95, 1.15), -4.0)
	if game and game.hud:
		game.hud.bump_currency()

func banner(text: String, sub := "", col := Color("ffd21a"), dur := 1.6) -> void:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	box.size = Vector2(1000, 220)
	box.position = Vector2(140, 200)
	box.pivot_offset = Vector2(500, 110)
	var l := UI.label(box, text, 84, col, HORIZONTAL_ALIGNMENT_CENTER, 16)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if sub != "":
		UI.label(box, sub, 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 10)
	box.scale = Vector2(2.4, 2.4)
	box.modulate.a = 0.0
	var tw := box.create_tween()
	tw.set_parallel(true)
	tw.tween_property(box, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(box, "modulate:a", 1.0, 0.15)
	tw.chain().tween_interval(dur)
	tw.chain().tween_property(box, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(box.queue_free)

func confetti(at := Vector2(640, 300), n := 90) -> void:
	var cols := [Color("ff4d6d"), Color("ffd21a"), Color("3fb8ff"), Color("8de022"), Color("b48cff"), Color("ff8a3d")]
	for i in n:
		var c := Confetto.new()
		c.p = at
		var a := randf_range(-PI * 0.95, -PI * 0.05)
		var sp := randf_range(300, 900)
		c.v = Vector2(cos(a), sin(a)) * sp
		c.c = cols[i % cols.size()]
		c.r = randf() * TAU
		c.vr = randf_range(-12, 12)
		c.life = randf_range(1.2, 2.2)
		c.s = randf_range(8, 16)
		_confetti.append(c)
