class_name Mill
extends Node3D
## The spinning hall: downstream stations (opening/cleaning -> mixing -> carding ->
## draw frame -> ring / rotor / air-jet spinning) + yarn dock & yarn truck.

const POS := [Vector3(16.8, 0, -5.6), Vector3(21.6, 0, -5.6), Vector3(27.0, 0, -5.6), Vector3(27.0, 0, -0.6), Vector3(21.6, 0, -0.6), Vector3(16.8, 0, -0.6), Vector3(27.0, 0, 4.6)]
const SIZE := [Vector2(3.0, 2.2), Vector2(3.2, 2.2), Vector2(3.6, 2.4), Vector2(3.0, 1.8), Vector2(4.4, 1.6), Vector2(4.0, 1.6), Vector2(3.6, 1.8)]
const CAP := 18.0          # kg/s a healthy station can pass
const BROKEN_CAP := 1.2    # kg/s while a problem is open
const KG_PER_BOBBIN := 10.0
const DOCK := Vector3(21.0, 0, 4.6)
const TRUCK_PARK := Vector3(17.0, 0, 6.0)

class Station:
	var idx := 0
	var built := false
	var node: Node3D
	var spin: Array[Node3D] = []
	var light: StandardMaterial3D
	var bubble: Label3D
	var buf := 0.0
	var thru := 0.0
	var problem := false
	var problem_t := 0.0
	var worker: Node3D
	var worker_arm: Node3D
	var worker_lvl := 0
	var fix_t := 0.0

class Conveyor:
	var pts: PackedVector3Array
	var lens: PackedFloat32Array
	var total := 0.0
	var mm: MultiMesh
	var n := 0
	var off := 0.0
	var active := 0.0
	func setup(points: PackedVector3Array) -> void:
		pts = points
		lens = PackedFloat32Array()
		total = 0.0
		for i in pts.size() - 1:
			var l := pts[i].distance_to(pts[i + 1])
			lens.append(l)
			total += l
	func at(d: float) -> Vector3:
		d = fposmod(d, maxf(total, 0.01))
		for i in lens.size():
			if d <= lens[i]:
				return pts[i].lerp(pts[i + 1], d / maxf(lens[i], 0.001))
			d -= lens[i]
		return pts[pts.size() - 1]

var game: Node
var st: Array[Station] = []
var conveyors: Array[Conveyor] = []
var built_n := 0
var yarn_kg := 0.0
var bobbins := 0
var bobbin_mm: MultiMesh
var truck: Node3D
var truck_state := "away"
var truck_t := 0.0
var shipped := 0
var _t := 0.0
var vest_col := Color("ff7a1a")
var hat_col := Color("ffd21a")
var condenser_x := 10.0
var fabric_nodes: Array[Node3D] = []      # v2.2 fabric lines (denim / silk / cashmere)
var fabric_rolls: Array[Node3D] = []
var fabric_workers: Array[Node3D] = []
var _ft := 0.0

func setup(g: Node, built: int, workers: Dictionary, new_idx: int, outfit: Dictionary, cond_x: float) -> void:
	game = g
	built_n = built
	condenser_x = cond_x
	if outfit.has("vest"):
		vest_col = Color(String(outfit["vest"]))
		hat_col = Color(String(outfit["hat"]))
	_hall_floor()
	for i in Econ.STATIONS.size():
		var s := Station.new()
		s.idx = i
		s.built = i < built
		st.append(s)
		if s.built:
			_build_machine(s)
			var wid: String = Econ.STATIONS[i]["id"]
			s.worker_lvl = int(workers.get(wid, 0))
			if s.worker_lvl > 0:
				_build_worker(s)
			if i == new_idx:
				s.node.scale = Vector3(0.01, 0.01, 0.01)
		else:
			_build_plot(s)
	_build_conveyors()
	if built >= 5:
		_build_dock()

# v2.2: one extra machine lane per unlocked fabric line, each with a visible helper worker
const FABRIC_POS := [Vector3(30.05, 0, -4.6), Vector3(30.05, 0, -1.2), Vector3(30.05, 0, 2.2)]

func build_fabric_lines(upto: int) -> void:
	for i in range(1, mini(upto, 3) + 1):
		var f: Dictionary = Econ.FABRICS[i]
		var n := Node3D.new()
		n.position = FABRIC_POS[i - 1]
		add_child(n)
		fabric_nodes.append(n)
		var col := Color(String(f["spool"]))
		var frame := U.mat(Color("e9edf2"), 0.45)
		var dark := U.mat(Color("3a3f47"), 0.5, 0.4)
		var cloth := U.mat(col, 0.5 if String(f["id"]) != "silk" else 0.25, 0.0, 0.0)
		U.add_box(n, Vector3(1.3, 0.12, 2.3), Vector3(0, 0.06, 0), dark, 0.03)
		U.add_box(n, Vector3(1.2, 0.8, 0.3), Vector3(0, 0.52, -0.95), frame, 0.06)
		U.add_box(n, Vector3(1.2, 0.8, 0.3), Vector3(0, 0.52, 0.95), frame, 0.06)
		U.add_box(n, Vector3(0.12, 1.3, 2.0), Vector3(0.6, 0.75, 0), frame, 0.04)
		U.add_box(n, Vector3(0.12, 1.3, 2.0), Vector3(-0.6, 0.75, 0), frame, 0.04)
		# woven sheet running across + a big fabric roll that spins
		U.add_box(n, Vector3(1.05, 0.02, 1.7), Vector3(0, 0.95, 0), cloth, 0.0)
		var roll := Node3D.new()
		roll.position = Vector3(0, 1.15, 0.75)
		n.add_child(roll)
		U.add_cyl(roll, 0.26, 1.08, Vector3.ZERO, cloth, Vector3(0, 0, PI / 2), -1.0, 16)
		U.add_box(roll, Vector3(1.1, 0.06, 0.06), Vector3(0, 0.2, 0), U.mat(col.darkened(0.3), 0.6), 0.0)
		fabric_rolls.append(roll)
		var roll2 := Node3D.new()
		roll2.position = Vector3(0, 1.0, -0.8)
		n.add_child(roll2)
		U.add_cyl(roll2, 0.14, 1.08, Vector3.ZERO, U.mat(Color("cfd5dd"), 0.3, 0.6), Vector3(0, 0, PI / 2), -1.0, 12)
		fabric_rolls.append(roll2)
		# spool rack with coloured spools
		for k in 4:
			U.add_cyl(n, 0.08, 0.22, Vector3(-0.42 + k * 0.28, 1.05, -1.0), cloth, Vector3.ZERO, 0.05, 10)
		_light(n, Vector3(0.45, 1.45, 0.95))
		var lab := _sign(n, String(f["name"]).to_upper() + " LINE", Vector3(0, 2.0, 0), col.lightened(0.45), 40)
		lab = lab
		var w := Cast3D.build("worker", false)
		w.position = Vector3(-1.05, 0, 0.2)
		w.rotation.y = PI / 2
		n.add_child(w)
		fabric_workers.append(w)

func _process(delta: float) -> void:
	if fabric_rolls.is_empty():
		return
	_ft += delta
	for r in fabric_rolls:
		r.rotation.x -= delta * 2.2
	for i in fabric_workers.size():
		Cast3D.animate(fabric_workers[i], _ft + i * 1.3, "think" if fmod(_ft + i * 2.0, 6.0) < 1.5 else "idle")

func spinning_built() -> bool:
	return built_n >= 5

# ---------------------------------------------------------------- visuals
func _hall_floor() -> void:
	var tile := U.tex_mat("hallfloor", Color(1, 1, 1), U.noise_tex("hallfloor", 0.05, Color("7d858f"), Color("939ba5"), 3), 0.35, 0.9)
	U.add_box(self, Vector3(17.4, 0.02, 16.6), Vector3(22.8, 0.01, 0), tile, 0.0)
	var walk := U.mat(Color("3aa356"), 0.6)
	U.flat(self, Vector2(17.0, 0.6), Vector3(22.8, 0.025, -3.1), walk)
	U.flat(self, Vector2(17.0, 0.6), Vector3(22.8, 0.025, 2.1), walk)
	var sg := Label3D.new()
	sg.text = "SPINNING HALL"
	sg.font_size = 96
	sg.outline_size = 14
	sg.modulate = Color("ffffff")
	sg.outline_modulate = Color("1d3f86")
	sg.rotation = Vector3(-PI / 2, 0, 0)
	sg.position = Vector3(22.5, 0.04, 7.6)
	add_child(sg)

func _sign(parent: Node3D, text: String, pos: Vector3, col := Color("ffffff"), fs := 44) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = fs
	l.outline_size = 10
	l.modulate = col
	l.outline_modulate = Color("16233f")
	l.position = pos
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = false
	parent.add_child(l)
	return l

func _light(parent: Node3D, pos: Vector3) -> StandardMaterial3D:
	var m := U.mat(Color("40ff6a"), 0.3, 0.0, 3.0).duplicate()
	U.add_cyl(parent, 0.05, 0.4, pos + Vector3(0, -0.25, 0), U.mat(Color("2f343b"), 0.5, 0.4))
	U.add_cyl(parent, 0.09, 0.16, pos, m)
	return m

func _build_plot(s: Station) -> void:
	var n := Node3D.new()
	n.position = POS[s.idx]
	add_child(n)
	s.node = n
	var sz: Vector2 = SIZE[s.idx]
	U.add_box(n, Vector3(sz.x + 0.4, 0.06, sz.y + 0.4), Vector3(0, 0.03, 0), U.mat(Color("a8a39a"), 0.9), 0.02)
	var stripe := U.stripe_mat()
	for z in [-1, 1]:
		U.add_box(n, Vector3(sz.x + 0.4, 0.08, 0.12), Vector3(0, 0.05, z * (sz.y * 0.5 + 0.2)), stripe, 0.0)
	for x in [-1, 1]:
		U.add_box(n, Vector3(0.12, 0.08, sz.y + 0.4), Vector3(x * (sz.x * 0.5 + 0.2), 0.05, 0), stripe, 0.0)
	var ghost := StandardMaterial3D.new()
	ghost.albedo_color = Color(0.35, 0.7, 1.0, 0.22)
	ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost.emission_enabled = true
	ghost.emission = Color(0.3, 0.6, 1.0)
	ghost.emission_energy_multiplier = 0.6
	U.add_box(n, Vector3(sz.x * 0.9, 1.4, sz.y * 0.8), Vector3(0, 0.75, 0), ghost, 0.1)
	var cone := U.mat(Color("ff6a1a"), 0.5)
	for c in [Vector3(-1, 0, -1), Vector3(1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, 1)]:
		var cp := Vector3(c.x * (sz.x * 0.5 + 0.2), 0, c.z * (sz.y * 0.5 + 0.2))
		U.add_cyl(n, 0.14, 0.42, cp + Vector3(0, 0.21, 0), cone, Vector3.ZERO, 0.03, 10)
	var d: Dictionary = Econ.STATIONS[s.idx]
	_sign(n, "%s\nUNLOCKS AT SHIFT %d" % [String(d["name"]).to_upper(), int(d["unlock"])], Vector3(0, 2.0, 0), Color("cfe6ff"), 36)

func _build_machine(s: Station) -> void:
	var n := Node3D.new()
	n.position = POS[s.idx]
	add_child(n)
	s.node = n
	var sz: Vector2 = SIZE[s.idx]
	var white := U.mat(Color("eef1f4"), 0.45, 0.1)
	var green := U.mat(Color("2fa37a"), 0.45, 0.1)
	var blue := U.mat(Color("2c6fd1"), 0.45, 0.15)
	var dark := U.mat(Color("2f343b"), 0.55, 0.4)
	var steel := U.mat(Color("b3b9c1"), 0.3, 0.7)
	var cotton := U.cotton_mat()
	var orange := U.mat(Color("e8620c"), 0.4, 0.1)
	match s.idx:
		0: # opening & cleaning: drum cleaner with window
			U.add_box(n, Vector3(sz.x, 1.5, sz.y * 0.8), Vector3(0, 0.85, 0), white, 0.14)
			U.add_box(n, Vector3(sz.x + 0.05, 0.25, sz.y * 0.8 + 0.05), Vector3(0, 0.12, 0), blue, 0.05)
			U.add_box(n, Vector3(1.4, 0.7, 0.06), Vector3(-0.4, 0.95, sz.y * 0.4 + 0.02), U.mat(Color("1d3350"), 0.1, 0.4), 0.03)
			var drum := Node3D.new()
			drum.position = Vector3(-0.4, 0.95, sz.y * 0.4 - 0.1)
			n.add_child(drum)
			U.add_cyl(drum, 0.3, 1.2, Vector3.ZERO, steel, Vector3(0, 0, PI / 2))
			for k in 6:
				var a := k * TAU / 6.0
				U.add_box(drum, Vector3(1.2, 0.06, 0.08), Vector3(0, cos(a) * 0.3, sin(a) * 0.3), orange, 0.01)
			s.spin.append(drum)
			U.add_box(n, Vector3(0.7, 0.7, 0.7), Vector3(1.0, 0.45, sz.y * 0.4 + 0.2), U.mat(Color("6b6f75"), 0.7), 0.06)
			U.add_cyl(n, 0.3, 0.9, Vector3(-1.0, 1.9, 0), steel)
			U.add_cyl(n, 0.36, 0.3, Vector3(-1.0, 2.4, 0), white)
		1: # mixing: multi-mixer chambers with cotton levels
			U.add_box(n, Vector3(sz.x, 0.5, sz.y * 0.8), Vector3(0, 0.25, 0), green, 0.08)
			var glass := StandardMaterial3D.new()
			glass.albedo_color = Color(0.75, 0.9, 1.0, 0.3)
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.roughness = 0.1
			for k in 4:
				var x := -1.2 + k * 0.8
				U.add_box(n, Vector3(0.7, 1.7, 1.2), Vector3(x, 1.35, 0), glass, 0.03)
				var fill := Node3D.new()
				fill.position = Vector3(x, 0.5, 0)
				n.add_child(fill)
				U.add_box(fill, Vector3(0.62, 1.0, 1.1), Vector3(0, 0.5, 0), cotton, 0.06)
				fill.set_meta("lvl", k)
				s.spin.append(fill)
			U.add_box(n, Vector3(sz.x, 0.2, 1.3), Vector3(0, 2.25, 0), white, 0.05)
		2: # carding: big cylinder + coiler can
			U.add_box(n, Vector3(sz.x, 1.0, sz.y * 0.7), Vector3(0, 0.6, 0), white, 0.12)
			U.add_box(n, Vector3(sz.x + 0.05, 0.2, sz.y * 0.7 + 0.05), Vector3(0, 0.1, 0), green, 0.04)
			var cyl := Node3D.new()
			cyl.position = Vector3(-0.4, 1.25, 0)
			n.add_child(cyl)
			U.add_cyl(cyl, 0.75, sz.y * 0.68, Vector3.ZERO, green, Vector3(PI / 2, 0, 0), -1.0, 28)
			U.add_box(cyl, Vector3(0.12, 1.5, sz.y * 0.7), Vector3.ZERO, white, 0.03)
			s.spin.append(cyl)
			U.add_cyl(n, 0.78, sz.y * 0.6, Vector3(-0.4, 1.25, 0), white, Vector3(PI / 2, 0, 0), -1.0, 28)
			U.add_box(n, Vector3(0.9, 0.12, 0.9), Vector3(1.2, 1.15, 0), cotton, 0.04)
			var can := Node3D.new()
			can.position = Vector3(1.45, 0, 0.9)
			n.add_child(can)
			U.add_cyl(can, 0.32, 0.95, Vector3(0, 0.48, 0), U.mat(Color("d83a2e"), 0.4), Vector3.ZERO, -1.0, 16)
			U.add_cyl(can, 0.25, 0.05, Vector3(0, 0.97, 0), cotton, Vector3.ZERO, -1.0, 16)
			s.spin.append(can)
		3: # draw frame: rollers on top, cans in/out
			U.add_box(n, Vector3(sz.x * 0.7, 1.2, sz.y * 0.6), Vector3(0, 0.7, 0), white, 0.12)
			U.add_box(n, Vector3(sz.x * 0.72, 0.25, sz.y * 0.62), Vector3(0, 1.4, 0), blue, 0.06)
			for k in 4:
				var r := Node3D.new()
				r.position = Vector3(-0.6 + k * 0.4, 1.6, 0)
				n.add_child(r)
				U.add_cyl(r, 0.1, sz.y * 0.5, Vector3.ZERO, steel, Vector3(PI / 2, 0, 0))
				s.spin.append(r)
			for k in 3:
				U.add_cyl(n, 0.28, 0.9, Vector3(-1.25, 0.45, -0.55 + k * 0.55), U.mat(Color("2c6fd1"), 0.4), Vector3.ZERO, -1.0, 14)
			U.add_cyl(n, 0.3, 0.95, Vector3(1.25, 0.48, 0.3), U.mat(Color("d83a2e"), 0.4), Vector3.ZERO, -1.0, 14)
		4, 5, 6: # spinning frames
			var body := white
			if s.idx == 5:
				body = U.mat(Color("dfe7ef"), 0.4, 0.1)
			if s.idx == 6:
				body = U.mat(Color("3a3f4a"), 0.35, 0.3)
			U.add_box(n, Vector3(sz.x, 0.9, sz.y * 0.7), Vector3(0, 0.55, 0), body, 0.1)
			U.add_box(n, Vector3(0.5, 1.6, sz.y * 0.8), Vector3(-sz.x * 0.5 + 0.25, 0.8, 0), green if s.idx != 6 else blue, 0.08)
			U.add_box(n, Vector3(0.5, 1.6, sz.y * 0.8), Vector3(sz.x * 0.5 - 0.25, 0.8, 0), green if s.idx != 6 else blue, 0.08)
			var cols := [Color("ff6fb5"), Color("3fb8ff"), Color("ffd21a"), Color("8de022")]
			var ycol: Color = cols[s.idx - 4]
			var yarn := U.mat(ycol, 0.6)
			var units := 8 if s.idx == 4 else 6
			for k in units:
				var x := -sz.x * 0.5 + 0.75 + k * (sz.x - 1.5) / float(units - 1)
				for zz in [-1, 1]:
					var spn := Node3D.new()
					spn.position = Vector3(x, 1.0 if s.idx == 4 else 1.25, zz * sz.y * 0.3)
					n.add_child(spn)
					if s.idx == 4:
						U.add_cyl(spn, 0.07, 0.4, Vector3(0, 0.2, 0), yarn, Vector3.ZERO, 0.03, 10)
						U.add_cyl(spn, 0.02, 0.5, Vector3(0, 0.25, 0), steel)
					else:
						U.add_cyl(spn, 0.16, 0.22, Vector3.ZERO, yarn, Vector3(PI / 2, 0, 0), -1.0, 14)
					s.spin.append(spn)
			if s.idx == 4:
				U.add_box(n, Vector3(sz.x - 1.0, 0.08, 0.3), Vector3(0, 1.9, 0), steel, 0.02)
				for k in 5:
					U.add_cyl(n, 0.08, 0.3, Vector3(-1.5 + k * 0.75, 2.1, 0), cotton, Vector3.ZERO, -1.0, 10)
			if s.idx == 6:
				var neon := U.mat(Color("3fe0ff"), 0.2, 0.0, 2.5)
				U.add_box(n, Vector3(sz.x - 1.0, 0.06, 0.04), Vector3(0, 1.0, sz.y * 0.36), neon, 0.0)
	s.light = _light(n, Vector3(sz.x * 0.5 - 0.2, 2.4, -sz.y * 0.35))
	_sign(n, String(Econ.STATIONS[s.idx]["name"]), Vector3(0, 2.75, 0), Color("ffffff"), 40)
	s.bubble = _sign(n, "!", Vector3(0, 3.6, 0), Color("ff3b30"), 160)
	s.bubble.outline_size = 22
	s.bubble.outline_modulate = Color("ffffff")
	s.bubble.visible = false
	U.solid(n, Vector3(sz.x, 2.0, sz.y * 0.8), Vector3(0, 1.0, 0))

func _person(parent: Node3D, pos: Vector3) -> Array:
	var op := Node3D.new()
	op.position = pos
	parent.add_child(op)
	var vest := U.mat(vest_col, 0.7)
	var pants := U.mat(Color("2b3f6b"), 0.8)
	U.add_box(op, Vector3(0.16, 0.55, 0.18), Vector3(-0.11, 0.28, 0), pants, 0.06)
	U.add_box(op, Vector3(0.16, 0.55, 0.18), Vector3(0.11, 0.28, 0), pants, 0.06)
	U.add_box(op, Vector3(0.46, 0.55, 0.28), Vector3(0, 0.82, 0), vest, 0.12)
	U.add_box(op, Vector3(0.47, 0.06, 0.29), Vector3(0, 0.78, 0), U.mat(Color("e8f0f0"), 0.3, 0.0, 0.5), 0.02)
	U.add_sphere(op, 0.16, Vector3(0, 1.25, 0), U.mat(Color("c98e68"), 0.8))
	U.add_sphere(op, 0.18, Vector3(0, 1.33, 0), U.mat(hat_col, 0.35), Vector3(1.0, 0.62, 1.0))
	var arm := Node3D.new()
	arm.position = Vector3(0.28, 1.0, 0)
	op.add_child(arm)
	U.add_box(arm, Vector3(0.12, 0.45, 0.12), Vector3(0, -0.2, 0), vest, 0.05)
	U.add_box(op, Vector3(0.12, 0.45, 0.12), Vector3(-0.28, 0.82, 0), vest, 0.05)
	return [op, arm]

func _build_worker(s: Station) -> void:
	var sz: Vector2 = SIZE[s.idx]
	var r := _person(s.node, Vector3(-sz.x * 0.5 + 0.4, 0, sz.y * 0.5 + 0.35))
	s.worker = r[0]
	s.worker_arm = r[1]

func add_worker(i: int, lvl: int) -> void:
	if i < 0 or i >= st.size() or not st[i].built:
		return
	st[i].worker_lvl = lvl
	if st[i].worker == null:
		_build_worker(st[i])

func _tube(a: Vector3, b: Vector3, mat: Material, r := 0.22) -> void:
	var mid := (a + b) * 0.5
	var l := a.distance_to(b)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = l
	cm.radial_segments = 14
	mi.mesh = cm
	mi.material_override = mat
	add_child(mi)
	mi.position = mid
	var dir := (b - a).normalized()
	var up := Vector3.UP
	if absf(dir.dot(up)) > 0.99:
		mi.basis = Basis()
	else:
		var x := up.cross(dir).normalized()
		var z := x.cross(dir).normalized()
		mi.basis = Basis(x, dir, z)

func _add_conveyor(points: PackedVector3Array, kind: String) -> void:
	var c := Conveyor.new()
	c.setup(points)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.8, 0.92, 1.0, 0.28)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var belt := U.mat(Color("2a2d33"), 0.8)
	var rail := U.mat(Color("f6c21c"), 0.5)
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		if kind == "tuft":
			_tube(a, b, glass, 0.24)
		else:
			var mid := (a + b) * 0.5
			var l := a.distance_to(b)
			var horiz := absf(b.x - a.x) > absf(b.z - a.z)
			var szb := Vector3(l + 0.5, 0.1, 0.55) if horiz else Vector3(0.55, 0.1, l + 0.5)
			U.add_box(self, szb, Vector3(mid.x, 0.08, mid.z), belt, 0.02)
			var rs := Vector3(l + 0.5, 0.06, 0.06) if horiz else Vector3(0.06, 0.06, l + 0.5)
			var ro := Vector3(0, 0, 0.3) if horiz else Vector3(0.3, 0, 0)
			U.add_box(self, rs, Vector3(mid.x, 0.16, mid.z) + ro, rail, 0.0)
			U.add_box(self, rs, Vector3(mid.x, 0.16, mid.z) - ro, rail, 0.0)
	if kind == "tuft":
		for i in points.size():
			var p := points[i]
			if p.y > 0.8:
				U.add_cyl(self, 0.06, p.y, Vector3(p.x, p.y * 0.5, p.z), U.mat(Color("6d747d"), 0.5, 0.4))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var mat: Material
	match kind:
		"tuft":
			mm.mesh = U.sphere_mesh(0.13, 8)
			mat = U.mat(Color("fbf8f2"), 0.95)
		"can":
			var cm := CylinderMesh.new()
			cm.top_radius = 0.2
			cm.bottom_radius = 0.2
			cm.height = 0.5
			cm.radial_segments = 12
			mm.mesh = cm
			mat = U.mat(Color("d83a2e"), 0.4)
		_:
			var bm := CylinderMesh.new()
			bm.top_radius = 0.09
			bm.bottom_radius = 0.15
			bm.height = 0.32
			bm.radial_segments = 10
			mm.mesh = bm
			mat = U.mat(Color("ff6fb5"), 0.5)
	c.n = maxi(2, int(c.total / (0.45 if kind == "tuft" else 0.8)))
	mm.instance_count = c.n
	c.mm = mm
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)
	conveyors.append(c)
	_place_items(c)

func _place_items(c: Conveyor) -> void:
	var lift := 0.0 if c.pts[0].y > 0.8 else 0.3
	for i in c.n:
		var d := c.off + i * c.total / float(c.n)
		var p := c.at(d)
		var t := Transform3D(Basis(), p + Vector3(0, lift, 0))
		if c.active < 0.05 and lift == 0.0:
			t = t.scaled_local(Vector3(0.001, 0.001, 0.001))
		c.mm.set_instance_transform(i, t)

var conv_map: Dictionary = {}

func _build_conveyors() -> void:
	# each conveyor carries flow out of station index k (-1 = opener)
	if built_n >= 1:
		conv_map[-1] = conveyors.size()
		_add_conveyor(PackedVector3Array([Vector3(condenser_x, 2.5, -4.35), Vector3(14.2, 2.5, -4.35), Vector3(15.3, 2.3, -5.4)]), "tuft")
	if built_n >= 2:
		conv_map[0] = conveyors.size()
		_add_conveyor(PackedVector3Array([Vector3(18.3, 2.1, -5.6), Vector3(20.0, 2.1, -5.6)]), "tuft")
	if built_n >= 3:
		conv_map[1] = conveyors.size()
		_add_conveyor(PackedVector3Array([Vector3(23.2, 2.1, -5.6), Vector3(25.2, 2.1, -5.6)]), "tuft")
	if built_n >= 4:
		conv_map[2] = conveyors.size()
		_add_conveyor(PackedVector3Array([Vector3(28.3, 0.12, -4.4), Vector3(28.3, 0.12, -1.6)]), "can")
	if built_n >= 5:
		conv_map[3] = conveyors.size()
		var pts := PackedVector3Array([Vector3(28.3, 0.12, 0.4), Vector3(28.3, 0.12, 1.2), Vector3(15.6, 0.12, 1.2)])
		_add_conveyor(pts, "can")
		conv_map[4] = conveyors.size()
		_add_conveyor(PackedVector3Array([Vector3(15.6, 0.12, 2.6), Vector3(DOCK.x, 0.12, 2.6), Vector3(DOCK.x, 0.12, 3.8)]), "bobbin")
	if built_n >= 7:
		conv_map[6] = conveyors.size()
		_add_conveyor(PackedVector3Array([Vector3(28.3, 0.12, 1.2), Vector3(28.3, 0.12, 3.5)]), "can")
		conv_map[7] = conveyors.size()
		_add_conveyor(PackedVector3Array([Vector3(25.0, 0.12, 4.6), Vector3(22.0, 0.12, 4.6)]), "bobbin")

func _build_dock() -> void:
	var wood := U.mat(Color("b07a45"), 0.9)
	U.add_box(self, Vector3(1.8, 0.12, 1.4), DOCK + Vector3(0, 0.06, 0), wood, 0.02)
	_sign(self, "YARN DOCK", DOCK + Vector3(0, 1.9, -0.9), Color("ffd21a"), 44)
	bobbin_mm = MultiMesh.new()
	bobbin_mm.transform_format = MultiMesh.TRANSFORM_3D
	bobbin_mm.use_colors = true
	var bm := CylinderMesh.new()
	bm.top_radius = 0.1
	bm.bottom_radius = 0.16
	bm.height = 0.34
	bm.radial_segments = 10
	bobbin_mm.mesh = bm
	bobbin_mm.instance_count = 24
	var cols := [Color("ff6fb5"), Color("3fb8ff"), Color("ffd21a"), Color("8de022")]
	for i in 24:
		var lx := i % 4
		var lz := (i / 4) % 3
		var ly := i / 12
		var p := DOCK + Vector3(-0.6 + lx * 0.4, 0.29 + ly * 0.35, -0.4 + lz * 0.4)
		bobbin_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(0.001, 0.001, 0.001)), p))
		bobbin_mm.set_instance_color(i, cols[i % 4])
	var bmat := StandardMaterial3D.new()
	bmat.vertex_color_use_as_albedo = true
	bmat.roughness = 0.6
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = bobbin_mm
	mmi.material_override = bmat
	add_child(mmi)
	# yarn truck
	truck = Node3D.new()
	truck.position = TRUCK_PARK + Vector3(0, 0, 16)
	add_child(truck)
	var white := U.mat(Color("f4f6f8"), 0.4)
	var pink := U.mat(Color("ff4f9a"), 0.4)
	var black := U.mat(Color("18191c"), 0.85)
	var glass := U.mat(Color("1f3c66"), 0.08, 0.4)
	U.add_box(truck, Vector3(1.7, 1.9, 3.2), Vector3(0, 1.45, 0.5), white, 0.08)
	U.add_box(truck, Vector3(1.72, 0.3, 3.22), Vector3(0, 0.55, 0.5), pink, 0.04)
	U.add_box(truck, Vector3(1.6, 1.3, 1.1), Vector3(0, 1.05, -1.7), pink, 0.15)
	U.add_box(truck, Vector3(1.5, 0.5, 0.06), Vector3(0, 1.4, -2.26), glass, 0.03)
	for wz in [-1.6, 0.3, 1.4]:
		for wx in [-0.8, 0.8]:
			U.add_cyl(truck, 0.32, 0.25, Vector3(wx, 0.32, wz), black, Vector3(0, 0, PI / 2), -1.0, 16)
	var lab := Label3D.new()
	lab.text = GameConfig.LOGO_TOP
	lab.font_size = 72
	lab.outline_size = 10
	lab.modulate = Color("ff4f9a")
	lab.outline_modulate = Color("ffffff")
	lab.rotation = Vector3(0, -PI / 2, 0)
	lab.position = Vector3(-0.87, 1.6, 0.5)
	truck.add_child(lab)
	var lab2 := lab.duplicate()
	lab2.rotation = Vector3(0, PI / 2, 0)
	lab2.position = Vector3(0.87, 1.6, 0.5)
	truck.add_child(lab2)

# ---------------------------------------------------------------- simulation
func feed(kg: float) -> void:
	if built_n == 0:
		game.on_output(kg)
		return
	st[0].buf += kg

func open_problems() -> Array[int]:
	var a: Array[int] = []
	for s in st:
		if s.built and s.problem:
			a.append(s.idx)
	return a

func raise_problem(i: int) -> bool:
	if i < 0 or i >= st.size() or not st[i].built or st[i].problem:
		return false
	var s := st[i]
	s.problem = true
	s.problem_t = 0.0
	s.fix_t = 0.0
	s.bubble.visible = true
	if s.worker_lvl > 0:
		s.fix_t = maxf(1.5, 4.5 - 0.5 * s.worker_lvl)
	return true

func fix(i: int, by_worker := false) -> void:
	if i < 0 or i >= st.size():
		return
	var s := st[i]
	if not s.problem:
		return
	s.problem = false
	s.bubble.visible = false
	if game:
		game.station_fixed(i, by_worker)

func total_buffer() -> float:
	var t := 0.0
	for s in st:
		t += s.buf
	return t

func update(delta: float, job_rate: float) -> void:
	_t += delta
	# chain: 0 -> 1 -> 2 -> 3 -> (4,5,6 parallel) -> output
	var last_seq := mini(built_n, 4) - 1
	for i in range(0, last_seq + 1):
		var s := st[i]
		var cap := (BROKEN_CAP if s.problem else CAP) * delta
		var m := minf(s.buf, cap)
		s.buf -= m
		s.thru = lerpf(s.thru, m / maxf(delta, 0.001), 1.0 - exp(-delta * 3.0))
		if i < last_seq:
			st[i + 1].buf += m
		elif built_n <= 4:
			game.on_output(m)
		else:
			# split across spinning frames
			var spins: Array[Station] = []
			for k in range(4, built_n):
				spins.append(st[k])
			for sp in spins:
				sp.buf += m / float(spins.size())
	for k in range(4, built_n):
		var s2 := st[k]
		var cap2 := (BROKEN_CAP if s2.problem else CAP * 0.5) * delta
		var m2 := minf(s2.buf, cap2)
		s2.buf -= m2
		s2.thru = lerpf(s2.thru, m2 / maxf(delta, 0.001), 1.0 - exp(-delta * 3.0))
		if m2 > 0.0:
			game.on_output(m2)
			_yarn(m2)
	# problems
	for s3 in st:
		if not s3.built:
			continue
		if not s3.problem and s3.thru > 0.5 and job_rate > 0.0 and randf() < job_rate * delta / maxf(1.0, built_n * 0.6):
			if open_problems().size() < 2:
				raise_problem(s3.idx)
				if game:
					game.problem_raised(s3.idx)
		if s3.problem:
			s3.problem_t += delta
			if s3.fix_t > 0.0:
				s3.fix_t -= delta
				if s3.fix_t <= 0.0:
					fix(s3.idx, true)
	_visuals(delta)

func _yarn(kg: float) -> void:
	yarn_kg += kg
	while yarn_kg >= KG_PER_BOBBIN:
		yarn_kg -= KG_PER_BOBBIN
		if bobbins < 24:
			bobbins += 1
			_show_bobbin(bobbins - 1)
	if bobbins >= 24 and truck_state == "away":
		truck_state = "arriving"
		truck_t = 0.0
		var tw := create_tween()
		tw.tween_property(truck, "position", TRUCK_PARK, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _show_bobbin(i: int) -> void:
	if bobbin_mm == null or i >= 24:
		return
	var t := bobbin_mm.get_instance_transform(i)
	bobbin_mm.set_instance_transform(i, Transform3D(Basis(), t.origin))

func _visuals(delta: float) -> void:
	for s in st:
		if not s.built:
			continue
		var on := s.thru > 0.3 and not s.problem
		var k := 0
		for p in s.spin:
			if s.idx == 1:
				var lv := 0.35 + 0.6 * clampf(s.buf / 30.0 + 0.3 + 0.2 * sin(_t * 0.8 + k), 0.0, 1.0)
				p.scale.y = lerpf(p.scale.y, lv, 1.0 - exp(-delta * 2.0))
			elif on:
				if s.idx == 2 and k == 1:
					p.rotate_y(delta * 2.0)
				elif s.idx >= 4:
					if s.idx == 4:
						p.rotate_y(delta * 18.0)
					else:
						p.rotate_object_local(Vector3.UP, delta * 8.0)
				else:
					p.rotate_object_local(Vector3.UP if s.idx == 0 or s.idx == 3 else Vector3.FORWARD, delta * (10.0 if s.idx != 2 else 3.0))
			k += 1
		if s.problem:
			s.light.albedo_color = Color("ff2a2a")
			s.light.emission = Color("ff2a2a")
			s.light.emission_energy_multiplier = 6.0 if fmod(_t, 0.4) < 0.2 else 0.3
			s.bubble.position.y = 3.6 + sin(_t * 6.0) * 0.15
			s.bubble.modulate = Color("ff3b30") if fmod(_t, 0.5) < 0.25 else Color("ffd21a")
		elif on:
			s.light.albedo_color = Color("40ff6a")
			s.light.emission = Color("40ff6a")
			s.light.emission_energy_multiplier = 3.0
		else:
			s.light.albedo_color = Color("ffb300")
			s.light.emission = Color("ffb300")
			s.light.emission_energy_multiplier = 1.0
		if s.worker:
			if s.problem and s.fix_t > 0.0:
				s.worker_arm.rotation.x = -1.2 + sin(_t * 14.0) * 0.6
				s.worker.position.y = absf(sin(_t * 9.0)) * 0.08
			else:
				s.worker_arm.rotation.x = sin(_t * 1.5 + s.idx) * 0.15
				s.worker.position.y = 0.0
	# conveyors: active if source has throughput
	for key in conv_map.keys():
		var ci: int = conv_map[key]
		var c := conveyors[ci]
		var src := 0.0
		var kk: int = key
		if kk == -1:
			src = st[0].buf + st[0].thru
		elif kk == 7:
			src = st[6].thru
		elif kk == 4:
			src = st[4].thru + (st[5].thru if built_n > 5 else 0.0)
		elif kk < st.size():
			src = st[kk].thru
		c.active = lerpf(c.active, 1.0 if src > 0.3 else 0.0, 1.0 - exp(-delta * 4.0))
		c.off += delta * 1.6 * c.active
		_place_items(c)
	# yarn truck
	if truck_state == "arriving":
		truck_t += delta
		if truck_t > 2.2:
			truck_state = "loading"
			truck_t = 0.0
	elif truck_state == "loading":
		truck_t += delta
		if fmod(truck_t, 0.08) < delta and bobbins > 0:
			bobbins -= 1
			var t := bobbin_mm.get_instance_transform(bobbins)
			bobbin_mm.set_instance_transform(bobbins, Transform3D(Basis().scaled(Vector3(0.001, 0.001, 0.001)), t.origin))
		if bobbins <= 0:
			truck_state = "leaving"
			truck_t = 0.0
			shipped += 24
			if game:
				game.yarn_shipped(24)
			var tw := create_tween()
			tw.tween_property(truck, "position", TRUCK_PARK + Vector3(0, 0, 16), 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	elif truck_state == "leaving":
		truck_t += delta
		if truck_t > 2.2:
			truck_state = "away"

func pop_new_station(i: int) -> void:
	if i < 0 or i >= st.size() or not st[i].built:
		return
	var n := st[i].node
	n.scale = Vector3(0.01, 0.01, 0.01)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func station_world_pos(i: int) -> Vector3:
	return POS[i] + Vector3(0, 2.0, 0)
