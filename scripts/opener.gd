class_name Opener
extends Node3D

const SP := 1.35
const LZ := -3.0
const RAIL_Z := -4.35
const X0 := 2.0
const RATE := 1050.0
const KGH_TO_KGS := 1.0 / 120.0

var game: Node
var n := 4
var slot_bales: Array = []
var marks: Array[MeshInstance3D] = []
var mark_mats: Array[StandardMaterial3D] = []
var slot_lbls: Array[Label3D] = []
var slot_pattern: Array[String] = []
var tower: Node3D
var head: Node3D
var roller: MeshInstance3D
var pluck_fx: CPUParticles3D
var exit_fx: CPUParticles3D
var spark_fx: CPUParticles3D
var beacon_mat: StandardMaterial3D
var running := false
var jammed := false
var speed_level := 1.0
var tx := 2.0
var tdir := 1.0
var flow := 0.0
var inst := 0.0
var head_y := 1.3
var hot_slot := -1
var rate_mult := 1.0
var _t := 0.0

func setup(count: int) -> void:
	n = count
	slot_bales.resize(n)
	slot_bales.fill(null)
	tx = X0
	_build()

func slot_pos(i: int) -> Vector3:
	return Vector3(X0 + i * SP, 0.0, LZ)

func x_max() -> float:
	return X0 + (n - 1) * SP

func free_slots() -> int:
	var c := 0
	for b in slot_bales:
		if b == null:
			c += 1
	return c

func _build() -> void:
	var cx := (X0 + x_max()) * 0.5
	var ln := x_max() - X0 + 1.6
	var orange := U.mat(Color("e8620c"), 0.4, 0.1)
	var dark := U.mat(Color("2f343b"), 0.55, 0.4)
	var steel := U.mat(Color("a7adb5"), 0.28, 0.85)
	var yellow := U.mat(Color("f6c21c"), 0.45)
	# lane floor
	U.flat(self, Vector2(ln, 1.4), Vector3(cx, 0.004, LZ), U.mat(Color("6c7178"), 0.85))
	var lm := U.mat(Color("f6c21c"), 0.5, 0.0, 0.25)
	U.flat(self, Vector2(ln, 0.09), Vector3(cx, 0.011, LZ + 0.72), lm)
	U.flat(self, Vector2(ln, 0.09), Vector3(cx, 0.011, LZ - 0.72), lm)
	for i in n:
		var mm := U.mat(Color(0.25, 1.0, 0.45, 0.5), 0.5, 0.0, 1.6).duplicate() as StandardMaterial3D
		var mk := U.add_box(self, Vector3(1.2, 0.025, 0.9), slot_pos(i) + Vector3(0, 0.02, 0), mm, 0.01)
		mk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marks.append(mk)
		mark_mats.append(mm)
		var lb := Label3D.new()
		lb.text = str(i + 1)
		lb.font_size = 64
		lb.outline_size = 12
		lb.modulate = Color(1, 1, 1, 0.9)
		lb.rotation = Vector3(-PI / 2, 0, 0)
		slot_lbls.append(lb)
		lb.position = slot_pos(i) + Vector3(0, 0.03, 0.62)
		add_child(lb)
	# rails
	for dz in [-0.28, 0.28]:
		U.add_box(self, Vector3(ln + 0.6, 0.1, 0.09), Vector3(cx, 0.06, RAIL_Z + dz), steel, 0.02)
	var k := X0 - 0.9
	while k < x_max() + 1.0:
		U.add_box(self, Vector3(0.16, 0.05, 0.85), Vector3(k, 0.025, RAIL_Z), dark, 0.01)
		k += 0.55
	# kerbs at the ends
	U.add_box(self, Vector3(0.35, 0.22, 2.6), Vector3(X0 - 1.25, 0.11, (LZ + RAIL_Z) * 0.5 - 0.2), U.stripe_mat(), 0.05)
	U.add_box(self, Vector3(0.35, 0.22, 2.6), Vector3(x_max() + 1.25, 0.11, (LZ + RAIL_Z) * 0.5 - 0.2), U.stripe_mat(), 0.05)
	# back railing
	var rz := RAIL_Z - 0.75
	var px := X0 - 1.2
	while px <= x_max() + 1.3:
		U.add_cyl(self, 0.045, 1.0, Vector3(px, 0.5, rz), yellow, Vector3.ZERO, -1.0, 10)
		px += 1.25
	U.add_box(self, Vector3(ln + 0.9, 0.07, 0.07), Vector3(cx, 0.98, rz), yellow, 0.02)
	U.add_box(self, Vector3(ln + 0.9, 0.06, 0.06), Vector3(cx, 0.55, rz), yellow, 0.02)
	U.solid(self, Vector3(ln + 1.2, 2.0, 1.75), Vector3(cx, 1.0, RAIL_Z - 0.05))
	# overhead duct along the line
	var duct := U.mat(Color("c3c8cf"), 0.3, 0.75)
	U.add_cyl(self, 0.24, ln + 1.4, Vector3(cx + 0.7, 3.25, RAIL_Z - 0.35), duct, Vector3(0, 0, PI / 2))
	var ex := x_max() + 1.65
	for rx in range(0, int(ln + 1.4), 1):
		U.add_cyl(self, 0.27, 0.06, Vector3(X0 - 0.7 + rx, 3.25, RAIL_Z - 0.35), steel, Vector3(0, 0, PI / 2))
	# condenser / end tower
	U.add_box(self, Vector3(1.3, 0.3, 1.3), Vector3(ex, 0.15, RAIL_Z - 0.2), dark, 0.06)
	for lx in [-0.5, 0.5]:
		for lz in [-0.5, 0.5]:
			U.add_box(self, Vector3(0.1, 2.4, 0.1), Vector3(ex + lx, 1.4, RAIL_Z - 0.2 + lz), yellow, 0.02)
	U.add_box(self, Vector3(1.25, 1.0, 1.25), Vector3(ex, 2.9, RAIL_Z - 0.2), orange, 0.14)
	U.add_box(self, Vector3(1.32, 0.12, 1.32), Vector3(ex, 2.35, RAIL_Z - 0.2), dark, 0.04)
	U.add_cyl(self, 0.3, 1.3, Vector3(ex, 4.0, RAIL_Z - 0.2), duct)
	U.add_cyl(self, 0.34, 0.2, Vector3(ex, 4.7, RAIL_Z - 0.2), steel)
	U.add_cyl(self, 0.26, 2.2, Vector3(ex, 4.6, RAIL_Z - 1.3), duct, Vector3(PI / 2, 0, 0))
	U.solid(self, Vector3(1.6, 3.0, 1.6), Vector3(ex, 1.5, RAIL_Z - 0.2))
	exit_fx = _fx(self, Vector3(ex, 4.85, RAIL_Z - 0.2), 26, 1.4, Vector3.UP, 30.0, 0.09, 1.4)
	exit_fx.gravity = Vector3(0.3, 0.6, 0)
	# tower
	tower = Node3D.new()
	add_child(tower)
	U.add_box(tower, Vector3(1.15, 0.42, 1.1), Vector3(0, 0.33, RAIL_Z), dark, 0.1)
	for wx in [-0.4, 0.4]:
		for wz in [-0.28, 0.28]:
			U.add_cyl(tower, 0.12, 0.08, Vector3(wx, 0.14, RAIL_Z + wz), U.mat(Color("1b1c1f"), 0.8), Vector3(0, 0, PI / 2))
	U.add_box(tower, Vector3(0.82, 2.7, 0.8), Vector3(0, 1.85, RAIL_Z - 0.05), orange, 0.14)
	U.add_box(tower, Vector3(0.6, 1.4, 0.06), Vector3(0, 1.7, RAIL_Z - 0.47), dark, 0.03)
	U.add_box(tower, Vector3(0.95, 0.35, 0.95), Vector3(0, 3.3, RAIL_Z - 0.05), dark, 0.1)
	U.add_box(tower, Vector3(0.45, 0.55, 0.5), Vector3(0.62, 2.3, RAIL_Z), U.mat(Color("d9dde2"), 0.4, 0.2), 0.08)
	U.add_cyl(tower, 0.16, 0.5, Vector3(0, 3.55, RAIL_Z - 0.35), duct)
	beacon_mat = U.mat(Color("ffb300"), 0.3, 0.0, 3.0).duplicate()
	U.add_cyl(tower, 0.09, 0.16, Vector3(0.3, 3.56, RAIL_Z + 0.2), beacon_mat)
	var panel_m := U.mat(Color("2a8cff"), 0.3, 0.0, 1.2)
	U.add_box(tower, Vector3(0.3, 0.2, 0.03), Vector3(0, 2.6, RAIL_Z + 0.36), panel_m, 0.02)
	head = Node3D.new()
	tower.add_child(head)
	U.add_box(head, Vector3(0.55, 0.32, 1.55), Vector3(0, 0.45, RAIL_Z + 0.75), orange, 0.1)
	U.add_box(head, Vector3(1.4, 0.42, 0.72), Vector3(0, 0.3, LZ), orange, 0.12)
	U.add_box(head, Vector3(1.45, 0.08, 0.76), Vector3(0, 0.52, LZ), dark, 0.03)
	U.add_box(head, Vector3(0.08, 0.36, 0.74), Vector3(-0.72, 0.18, LZ), dark, 0.02)
	U.add_box(head, Vector3(0.08, 0.36, 0.74), Vector3(0.72, 0.18, LZ), dark, 0.02)
	var rm := StandardMaterial3D.new()
	rm.albedo_texture = U.stripe_tex()
	rm.albedo_color = Color(0.55, 0.55, 0.6)
	rm.roughness = 0.4
	rm.metallic = 0.6
	rm.uv1_scale = Vector3(6, 1, 1)
	roller = U.add_cyl(head, 0.17, 1.32, Vector3(0, 0.05, LZ), rm, Vector3(0, 0, PI / 2), -1.0, 14)
	pluck_fx = _fx(head, Vector3(0, 0.1, LZ), 36, 1.6, Vector3(0, 1, -0.6), 45.0, 0.07, 0.7)
	pluck_fx.emission_box_extents = Vector3(0.6, 0.05, 0.2)
	spark_fx = _fx(head, Vector3(0, 0.05, LZ), 40, 4.0, Vector3.UP, 80.0, 0.035, 0.6, Color("ffb020"), 4.0)
	spark_fx.one_shot = true
	spark_fx.explosiveness = 1.0
	spark_fx.gravity = Vector3(0, -9, 0)
	tower.position.x = tx

func _fx(parent: Node3D, pos: Vector3, amount: int, vel: float, dirv: Vector3, spread: float, size: float, life: float, col := Color("fbfaf4"), emis := 0.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	var sm := SphereMesh.new()
	sm.radius = size
	sm.height = size * 2.0
	sm.radial_segments = 6
	sm.rings = 3
	sm.material = U.mat(col, 1.0, 0.0, emis)
	p.mesh = sm
	p.direction = dirv
	p.spread = spread
	p.initial_velocity_min = vel * 0.5
	p.initial_velocity_max = vel
	p.gravity = Vector3(0, -1.2, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0.1))
	p.scale_amount_curve = c
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.25, 0.05, 0.25)
	p.position = pos
	parent.add_child(p)
	return p

func bale_under() -> Bale:
	var i := roundi((tx - X0) / SP)
	if i >= 0 and i < n and absf(tx - slot_pos(i).x) < 0.62:
		return slot_bales[i] as Bale
	return null

func index_under() -> int:
	var i := roundi((tx - X0) / SP)
	if i >= 0 and i < n and absf(tx - slot_pos(i).x) < 0.62:
		return i
	return -1

func sparks() -> void:
	spark_fx.restart()
	spark_fx.emitting = true

func update(delta: float) -> void:
	_t += delta
	var moving := running and not jammed
	if moving:
		tx += tdir * 1.65 * speed_level * delta
		if tx > x_max() + 0.25:
			tx = x_max() + 0.25
			tdir = -1.0
		elif tx < X0 - 0.25:
			tx = X0 - 0.25
			tdir = 1.0
	tower.position.x = tx
	inst = 0.0
	var b := bale_under()
	var target_h := 1.3
	if b != null and not b.carried:
		if b.state == Bale.OPEN:
			target_h = b.top_y() - 0.02
		else:
			target_h = b.top_y() + 0.3
		if moving and b.state == Bale.OPEN and b.kg > 0.0:
			if b.has_metal:
				game.metal_hit(b)
			else:
				var amt := minf(b.kg, RATE * rate_mult * speed_level * KGH_TO_KGS * delta)
				b.kg -= amt
				b.update_height()
				game.add_kg(amt)
				inst = RATE * rate_mult * speed_level
				if b.kg <= 0.5:
					_finish(b)
	head_y = lerpf(head_y, target_h, 1.0 - exp(-6.0 * delta))
	head.position.y = head_y
	if moving:
		roller.rotate_object_local(Vector3.UP, -14.0 * delta * speed_level)
	flow = lerpf(flow, inst, 1.0 - exp(-delta / 2.2))
	pluck_fx.emitting = inst > 0.0
	exit_fx.emitting = flow > 100.0
	if jammed:
		beacon_mat.albedo_color = Color("ff2a2a")
		beacon_mat.emission = Color("ff2a2a")
		beacon_mat.emission_energy_multiplier = 6.0 if fmod(_t, 0.4) < 0.2 else 0.3
	elif running:
		beacon_mat.albedo_color = Color("40ff6a")
		beacon_mat.emission = Color("40ff6a")
		beacon_mat.emission_energy_multiplier = 3.0
	else:
		beacon_mat.albedo_color = Color("ffb300")
		beacon_mat.emission = Color("ffb300")
		beacon_mat.emission_energy_multiplier = 1.2
	var pulse := 0.35 + 0.25 * sin(_t * 5.0)
	for i in n:
		marks[i].visible = slot_bales[i] == null
		var hot := i == hot_slot
		var base_c := Color(0.25, 1.0, 0.45)
		if i < slot_pattern.size() and slot_pattern[i] != "":
			base_c = Color(String(Econ.material_def(slot_pattern[i])["col"]))
		var col := Color(1.0, 0.85, 0.2) if hot else base_c
		mark_mats[i].albedo_color = Color(col.r, col.g, col.b, (0.85 if hot else pulse))
		mark_mats[i].emission = col
	if game and game.sfx:
		var sfx: Sfx = game.sfx
		sfx.set_loop(sfx.hum, moving and game.playing(), 0.8 + speed_level * 0.2)

func _finish(b: Bale) -> void:
	if b.slot >= 0 and b.slot < n:
		slot_bales[b.slot] = null
	game.bale_finished(b)


func set_pattern(recipe: Array) -> void:
	slot_pattern.clear()
	for i in n:
		var mid := String(recipe[i]) if i < recipe.size() else ""
		slot_pattern.append(mid)
		if i < slot_lbls.size() and is_instance_valid(slot_lbls[i]):
			if mid != "":
				var md := Econ.material_def(mid)
				slot_lbls[i].text = "%d·%s" % [i + 1, String(md["code"])]
				slot_lbls[i].modulate = Color(String(md["col"])).lightened(0.35)
			else:
				slot_lbls[i].text = str(i + 1)
				slot_lbls[i].modulate = Color(1, 1, 1, 0.9)
