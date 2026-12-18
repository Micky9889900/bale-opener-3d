class_name Warehouse
extends Node3D
# v2.3 Separate drive-in Raw Material Warehouse west of the bale yard.
# Connects through a roller door at x = -13.7, z = 4.5.
# Features 6 colour-coded multi-level racks (A-F) and a Camion loading dock.

const WALL_X := -13.7
const DOOR_Z := 4.5
const DOOR_HALF := 2.3
const RACK_Z := -5.8
const RACK_XS := [-16.0, -18.7, -21.4, -24.1, -26.8, -29.5]
const SHELF_Y := [0.15, 1.45]
const SLOT_DX := [-0.58, 0.58]
const CAMION_HOME := Vector3(-31.0, 0.0, 1.8)
const BED_H := 0.62

var world: World
var game: Node
var door_slat: Node3D
var door_open := 0.0
var interior_lights: Array[OmniLight3D] = []
var rack_nodes: Array[Node3D] = []
var rack_title_lbls: Array[Label3D] = []
var rack_stock_lbls: Array[Label3D] = []
var rack_header_mats: Array[StandardMaterial3D] = []
var rack_unlocked: Array[bool] = []
var swapped_pair: Array[int] = []

var camion: Node3D
var camion_slots: Array[Vector3] = []
var camion_state := "away"   # away, ordered, arriving, parked, leaving
var camion_timer := 0.0
var camion_manifest: Array[String] = []
var _t := 0.0
var loc_id := "fabrica"

func build(w: World, g: Node, level: int, stock_dict: Dictionary, loc := "fabrica") -> void:
	loc_id = loc
	world = w
	game = g
	_build_shell()
	_build_racks(level, stock_dict)
	_build_camion()

func is_inside(p: Vector3) -> bool:
	return p.x < WALL_X

func _build_shell() -> void:
	var wall_m := U.tex_mat("wh_wall", Color(1, 1, 1), U.noise_tex("wh_wall", 0.1, Color("8a96a6"), Color("a4b0bf"), 2), 0.7, 0.85)
	var trim_m := U.mat(Color("224b94"), 0.5)
	var floor_m := U.tex_mat("wh_floor", Color(1, 1, 1), U.noise_tex("wh_floor", 0.05, Color("5a6370"), Color("6c7685"), 3), 0.4, 0.7)
	var steel_m := U.mat(Color("3a4250"), 0.45, 0.55)
	var yellow_m := U.mat(Color("f6c21c"), 0.45, 0.0, 0.25)

	# Distinct epoxy warehouse floor
	U.flat(self, Vector2(19.4, 16.4), Vector3(-23.5, 0.008, 0.0), floor_m)
	# Floor lane markings
	U.flat(self, Vector2(16.0, 0.14), Vector3(-22.0, 0.014, -3.5), yellow_m)
	U.flat(self, Vector2(14.5, 0.14), Vector3(-21.2, 0.014, 6.8), yellow_m)
	# Camion dock bay floor box
	U.flat(self, Vector2(3.0, 0.12), Vector3(-30.8, 0.014, -1.2), yellow_m)
	U.flat(self, Vector2(3.0, 0.12), Vector3(-30.8, 0.014, 5.2), yellow_m)
	U.flat(self, Vector2(0.12, 6.4), Vector3(-29.3, 0.014, 2.0), yellow_m)

	var dock_lbl := Label3D.new()
	dock_lbl.text = "CAMION DOCK"
	dock_lbl.font_size = 64
	dock_lbl.outline_size = 10
	dock_lbl.modulate = Color("ffd21a")
	dock_lbl.rotation = Vector3(-PI / 2, PI / 2, 0)
	dock_lbl.position = Vector3(-28.7, 0.02, 2.0)
	add_child(dock_lbl)

	var dir_in := Label3D.new()
	dir_in.text = "← WAREHOUSE"
	dir_in.font_size = 60
	dir_in.outline_size = 10
	dir_in.modulate = Color("ffd21a")
	dir_in.rotation = Vector3(-PI / 2, 0, 0)
	dir_in.position = Vector3(-11.4, 0.02, DOOR_Z)
	add_child(dir_in)

	var dir_out := Label3D.new()
	dir_out.text = "PRODUCTION →"
	dir_out.font_size = 56
	dir_out.outline_size = 10
	dir_out.modulate = Color("8dffb0")
	dir_out.rotation = Vector3(-PI / 2, 0, 0)
	dir_out.position = Vector3(-16.8, 0.02, DOOR_Z)
	add_child(dir_out)

	# North back wall of warehouse (z = -8.2)
	U.add_box(self, Vector3(19.6, 4.0, 0.45), Vector3(-23.5, 2.0, -8.2), wall_m, 0.06)
	U.add_box(self, Vector3(19.7, 0.35, 0.52), Vector3(-23.5, 0.18, -8.2), trim_m, 0.04)
	U.add_box(self, Vector3(19.7, 0.25, 0.52), Vector3(-23.5, 3.9, -8.2), trim_m, 0.04)
	U.solid(self, Vector3(19.8, 4.0, 0.8), Vector3(-23.5, 2.0, -8.2))

	# West wall (x = -33.3) with north section + dock header
	U.add_box(self, Vector3(0.45, 4.0, 6.2), Vector3(-33.3, 2.0, -5.2), wall_m, 0.06)
	U.add_box(self, Vector3(0.45, 1.0, 7.0), Vector3(-33.3, 3.5, 1.8), trim_m, 0.05)
	U.add_box(self, Vector3(0.45, 4.0, 3.0), Vector3(-33.3, 2.0, 6.8), wall_m, 0.06)
	U.solid(self, Vector3(0.8, 4.0, 17.5), Vector3(-33.5, 2.0, 0.0))

	# East dividing wall (x = -13.7) with wide drive-in roller door portal at z = 4.5 (gap z = 2.2..6.8)
	U.add_box(self, Vector3(0.45, 4.0, 10.4), Vector3(WALL_X, 2.0, -3.0), wall_m, 0.06)
	U.add_box(self, Vector3(0.52, 0.35, 10.5), Vector3(WALL_X, 0.18, -3.0), trim_m, 0.04)
	U.solid(self, Vector3(0.7, 4.0, 10.4), Vector3(WALL_X, 2.0, -3.0))

	# South stub of east wall (z = 6.8 .. 8.5)
	U.add_box(self, Vector3(0.45, 4.0, 1.7), Vector3(WALL_X, 2.0, 7.65), wall_m, 0.06)
	U.solid(self, Vector3(0.7, 4.0, 1.7), Vector3(WALL_X, 2.0, 7.65))

	# Roller door portal header + hazard bollards + animated shutter
	U.add_box(self, Vector3(0.65, 0.9, 5.0), Vector3(WALL_X, 3.65, DOOR_Z), trim_m, 0.06)
	for bz in [DOOR_Z - DOOR_HALF, DOOR_Z + DOOR_HALF]:
		U.add_box(self, Vector3(0.55, 3.2, 0.24), Vector3(WALL_X, 1.6, bz), steel_m, 0.03)
		U.add_cyl(self, 0.12, 1.0, Vector3(WALL_X + 0.45, 0.5, bz), U.stripe_mat(), Vector3.ZERO, -1.0, 10)
		U.add_cyl(self, 0.12, 1.0, Vector3(WALL_X - 0.45, 0.5, bz), U.stripe_mat(), Vector3.ZERO, -1.0, 10)

	# Animated roller shutter curtain (slides up when forklift nears)
	door_slat = Node3D.new()
	door_slat.position = Vector3(WALL_X, 2.8, DOOR_Z)
	add_child(door_slat)
	for i in 5:
		U.add_box(door_slat, Vector3(0.14, 0.18, 4.4), Vector3(0, -i * 0.2, 0), U.mat(Color("5d7ea8") if i % 2 == 0 else Color("4a6b94"), 0.5, 0.3), 0.01)

	# Big overhead sign facing the yard (+X)
	var sign_out := Label3D.new()
	sign_out.text = "RAW MATERIAL\nWAREHOUSE"
	sign_out.font_size = 56
	sign_out.outline_size = 12
	sign_out.modulate = Color("ffd21a")
	sign_out.outline_modulate = Color("122244")
	sign_out.rotation = Vector3(0, PI / 2, 0)
	sign_out.position = Vector3(WALL_X + 0.38, 3.7, DOOR_Z)
	add_child(sign_out)

	# Cutaway roof steel trusses (open top so isometric camera sees clearly inside)
	for tx in [-16.0, -21.0, -26.0, -31.0]:
		U.add_box(self, Vector3(0.16, 0.16, 16.0), Vector3(tx, 4.15, 0.0), steel_m, 0.02)
	# Interior overhead LED bay lights
	var bulb_m := U.mat(Color("e6f4ff"), 0.2, 0.0, 3.2)
	for lx in [-17.5, -23.5, -29.5]:
		U.add_box(self, Vector3(1.8, 0.08, 0.22), Vector3(lx, 4.02, -2.5), bulb_m, 0.02)
		var l := OmniLight3D.new()
		l.position = Vector3(lx, 3.6, -2.5)
		l.light_color = Color("dceeff")
		l.light_energy = 1.0
		l.omni_range = 9.0
		l.omni_attenuation = 1.3
		add_child(l)
		interior_lights.append(l)

func _build_racks(level: int, stock_dict: Dictionary) -> void:
	var post_m := U.mat(Color("2451a6"), 0.45, 0.4)
	var beam_m := U.mat(Color("f2781a"), 0.45, 0.25)
	var deck_m := U.mat(Color("505866"), 0.75, 0.2)
	rack_nodes.clear()
	rack_title_lbls.clear()
	rack_stock_lbls.clear()
	rack_header_mats.clear()
	rack_unlocked.clear()

	for i in Econ.MATERIALS.size():
		var m: Dictionary = Econ.MATERIALS[i]
		var mid := String(m["id"])
		var unlocked := level >= int(m["from"])
		rack_unlocked.append(unlocked)
		var rx: float = RACK_XS[i]
		var rn := Node3D.new()
		rn.position = Vector3(rx, 0, RACK_Z)
		add_child(rn)
		rack_nodes.append(rn)

		# 4 steel uprights
		for px in [-1.22, 1.22]:
			for pz in [-0.52, 0.52]:
				U.add_box(rn, Vector3(0.09, 3.1, 0.09), Vector3(px, 1.55, pz), post_m, 0.015)
		# Shelf beams at bottom (0.15) and top (1.45)
		for sy in SHELF_Y:
			U.add_box(rn, Vector3(2.5, 0.1, 0.08), Vector3(0, sy - 0.05, 0.52), beam_m, 0.015)
			U.add_box(rn, Vector3(2.5, 0.1, 0.08), Vector3(0, sy - 0.05, -0.52), beam_m, 0.015)
			U.add_box(rn, Vector3(2.42, 0.04, 1.0), Vector3(0, sy - 0.02, 0), deck_m, 0.01)
		# Backstop collider so forklift doesn't drive through rack
		U.solid(rn, Vector3(2.45, 2.8, 0.25), Vector3(0, 1.4, -0.55))

		# Colour-coded top header panel
		var hm := U.mat(Color(String(m["col"])) if unlocked else Color("4a5568"), 0.4, 0.0, 0.35 if unlocked else 0.0).duplicate() as StandardMaterial3D
		rack_header_mats.append(hm)
		U.add_box(rn, Vector3(2.48, 0.62, 0.12), Vector3(0, 2.95, 0.52), hm, 0.04)

		var tl := Label3D.new()
		tl.font_size = 38
		tl.outline_size = 10
		tl.modulate = Color.WHITE
		tl.outline_modulate = Color("101828")
		tl.position = Vector3(0, 3.06, 0.6)
		rn.add_child(tl)
		rack_title_lbls.append(tl)

		var sl := Label3D.new()
		sl.font_size = 32
		sl.outline_size = 9
		sl.outline_modulate = Color("101828")
		sl.position = Vector3(0, 2.78, 0.6)
		rn.add_child(sl)
		rack_stock_lbls.append(sl)

		# Spawn physical bales for unlocked materials
		var want := clampi(int(stock_dict.get(mid, 4)), 0, 4) if unlocked else 0
		for k in want:
			var lvl := k / 2
			var col_i := k % 2
			var bpos := Vector3(rx + SLOT_DX[col_i], SHELF_Y[lvl], RACK_Z)
			var b := world.spawn_bale(bpos, 0.0)
			b.rack_idx = i
			b.set_material(mid)

	refresh_labels()

func _build_camion() -> void:
	camion = Node3D.new()
	camion.position = CAMION_HOME + Vector3(0, 0, 18.0)
	camion.visible = false
	add_child(camion)
	var blue := U.mat(Color("1e62c8"), 0.35, 0.15)
	var white := U.mat(Color("eef2f6"), 0.4)
	var dark := U.mat(Color("2a2d33"), 0.6, 0.3)
	var black := U.mat(Color("18191c"), 0.85)
	var chrome := U.mat(Color("d6dbe1"), 0.2, 0.9)
	var bedm := U.mat(Color("5d6672"), 0.6, 0.3)
	var glass := U.mat(Color("1f3c66"), 0.08, 0.4)
	# Flatbed trailer (open on +X side so forklift can unload right inside warehouse)
	U.add_box(camion, Vector3(1.75, 0.26, 4.8), Vector3(0, 0.49, 0), bedm, 0.06)
	U.add_box(camion, Vector3(1.76, 0.08, 4.82), Vector3(0, 0.6, 0), U.mat(Color("8a6a48"), 0.9), 0.02)
	U.add_box(camion, Vector3(0.08, 2.0, 4.7), Vector3(-0.84, 1.62, 0), white, 0.03)
	U.add_box(camion, Vector3(1.82, 0.1, 4.9), Vector3(0, 2.7, 0), blue, 0.04)
	U.add_box(camion, Vector3(1.75, 2.1, 0.12), Vector3(0, 1.67, 2.38), blue, 0.05)
	for wz in [-1.8, -1.0]:
		for wx in [-0.72, 0.72]:
			U.add_cyl(camion, 0.36, 0.28, Vector3(wx, 0.36, wz), black, Vector3(0, 0, PI / 2), -1.0, 16)
			U.add_cyl(camion, 0.18, 0.29, Vector3(wx, 0.36, wz), chrome, Vector3(0, 0, PI / 2), -1.0, 10)
	# Cab
	var cz := 3.35
	U.add_box(camion, Vector3(1.8, 0.5, 1.9), Vector3(0, 0.6, cz), dark, 0.08)
	U.add_box(camion, Vector3(1.82, 1.55, 1.55), Vector3(0, 1.55, cz + 0.05), white, 0.22)
	U.add_box(camion, Vector3(1.84, 0.38, 0.95), Vector3(0, 2.45, cz - 0.2), blue, 0.14)
	U.add_box(camion, Vector3(1.5, 0.7, 0.06), Vector3(0, 1.85, cz + 0.83), glass, 0.04)
	for wx in [-0.78, 0.78]:
		for wz in [cz + 0.35, cz - 0.75]:
			U.add_cyl(camion, 0.38, 0.3, Vector3(wx, 0.38, wz), black, Vector3(0, 0, PI / 2), -1.0, 16)
			U.add_cyl(camion, 0.18, 0.31, Vector3(wx, 0.38, wz), chrome, Vector3(0, 0, PI / 2), -1.0, 10)
	var sign_c := Label3D.new()
	sign_c.text = "SUPPLIER CAMION"
	sign_c.font_size = 44
	sign_c.outline_size = 10
	sign_c.modulate = Color("ffd21a")
	sign_c.rotation = Vector3(0, PI / 2, 0)
	sign_c.position = Vector3(0.95, 2.85, 0.0)
	camion.add_child(sign_c)

	camion_slots.clear()
	for k in 3:
		for lvl in 2:
			camion_slots.append(Vector3(0.0, BED_H + lvl * (Bale.SIZE.y + 0.02), -1.45 + k * 1.4))

func stock_of(mat_id: String) -> int:
	var idx := Econ.material_index(mat_id)
	var c := 0
	for b in world.bales:
		if is_instance_valid(b) and not b.carried and b.rack_idx == idx:
			c += 1
	return c

func refresh_labels() -> void:
	for i in Econ.MATERIALS.size():
		if i >= rack_title_lbls.size():
			continue
		var disp_i := i
		if swapped_pair.size() == 2:
			if i == swapped_pair[0]:
				disp_i = swapped_pair[1]
			elif i == swapped_pair[1]:
				disp_i = swapped_pair[0]
		var md: Dictionary = Econ.MATERIALS[disp_i]
		var real_m: Dictionary = Econ.MATERIALS[i]
		var unlocked: bool = rack_unlocked[i]
		rack_title_lbls[i].text = "%s · %s" % [String(md["rack"]), String(md["name"]).to_upper()]
		if not unlocked:
			rack_stock_lbls[i].text = "SHIFT %d" % int(real_m["from"])
			rack_stock_lbls[i].modulate = Color("b8c8e8")
		else:
			var cnt := stock_of(String(real_m["id"]))
			if cnt <= 0:
				rack_stock_lbls[i].text = "EMPTY! · LOT %s" % String(md["lot"])
				rack_stock_lbls[i].modulate = Color("ff5a5a")
			elif cnt == 1:
				rack_stock_lbls[i].text = "LOW %d/4 · %s" % [cnt, String(md["lot"])]
				rack_stock_lbls[i].modulate = Color("ffd21a")
			else:
				rack_stock_lbls[i].text = "%d/4 · LOT %s" % [cnt, String(md["lot"])]
				rack_stock_lbls[i].modulate = Color("8dffb0")
		if i < rack_header_mats.size() and unlocked:
			rack_header_mats[i].albedo_color = Color(String(md["col"]))

func swap_labels(a: int, b: int) -> void:
	swapped_pair = [a, b]
	refresh_labels()

func restore_labels() -> void:
	swapped_pair.clear()
	refresh_labels()

func rack_at(fp: Vector3) -> int:
	if fp.z > -3.8 or fp.z < -7.2:
		return -1
	var best := -1
	var bd := 1.35
	for i in RACK_XS.size():
		var d := absf(fp.x - float(RACK_XS[i]))
		if d < bd:
			bd = d
			best = i
	return best

func rack_free_slot(rack_i: int, level_i: int) -> Vector3:
	if rack_i < 0 or rack_i >= RACK_XS.size():
		return Vector3.INF
	var sy: float = SHELF_Y[clampi(level_i, 0, 1)]
	var rx: float = RACK_XS[rack_i]
	for dx in SLOT_DX:
		var cand := Vector3(rx + float(dx), sy, RACK_Z)
		var taken := false
		for b in world.bales:
			if is_instance_valid(b) and not b.carried and b.rack_idx == rack_i:
				if absf(b.position.x - cand.x) < 0.45 and absf(b.base_y - sy) < 0.35:
					taken = true
					break
		if not taken:
			return cand
	return Vector3.INF

func has_empty_needed(recipe: Array) -> String:
	var seen := {}
	for mat in recipe:
		var mid := String(mat)
		if seen.has(mid):
			continue
		seen[mid] = true
		if stock_of(mid) <= 0:
			return mid
	return ""

func order_camion(mats: Array[String], wait_sec := 12.0) -> void:
	if camion_state in ["ordered", "arriving", "parked"]:
		return
	camion_manifest = mats.duplicate()
	if camion_manifest.is_empty():
		camion_manifest = ["cotton", "cotton", "polyester", "polyester"]
	camion_state = "ordered"
	camion_timer = wait_sec

func rush_camion() -> void:
	if camion_state == "ordered":
		camion_timer = 0.0
		camion_state = "arriving"
		camion.visible = true
		camion.position = CAMION_HOME + Vector3(0, 0, 4.0)

func _spawn_camion_bales() -> void:
	var n := mini(camion_manifest.size(), camion_slots.size())
	var prev_low: Array[Bale] = [null, null, null]
	for k in n:
		var mid: String = camion_manifest[k]
		var sp: Vector3 = camion_slots[k]
		var b := world.spawn_bale(CAMION_HOME + sp, PI / 2)
		b.in_camion = true
		b.set_material(mid)
		var col_i := k / 2
		var lvl := k % 2
		if lvl == 0:
			prev_low[col_i] = b
		elif prev_low[col_i] != null:
			prev_low[col_i].above = b
			b.below = prev_low[col_i]

func camion_bales_left() -> int:
	var c := 0
	for b in world.bales:
		if is_instance_valid(b) and b.in_camion and not b.carried:
			c += 1
	return c

func in_camion_bed(p: Vector3) -> bool:
	return camion_state == "parked" and absf(p.x - CAMION_HOME.x) < 1.3 and absf(p.z - CAMION_HOME.z) < 2.6

func update(delta: float, forklift: Node3D) -> void:
	_t += delta
	# Smooth roller door animation when forklift approaches
	var near_door := false
	if forklift != null and is_instance_valid(forklift):
		var d_door := Vector2(forklift.position.x - WALL_X, forklift.position.z - DOOR_Z).length()
		near_door = d_door < 8.5
	var target_open := 1.0 if (near_door or loc_id == "fabrica") else 0.0
	door_open = lerpf(door_open, target_open, 1.0 - exp(-16.0 * delta))
	if door_slat != null:
		door_slat.position.y = lerpf(2.8, 3.85, door_open)
		door_slat.scale.y = lerpf(1.0, 0.25, door_open)

	# Interior lighting boost when inside warehouse
	var inside := forklift != null and is_instance_valid(forklift) and is_inside(forklift.position)
	var target_e := 1.65 if inside else 0.9
	for l in interior_lights:
		l.light_energy = lerpf(l.light_energy, target_e, 1.0 - exp(-5.0 * delta))

	# Pulse EMPTY! labels
	for i in rack_stock_lbls.size():
		if rack_unlocked[i] and rack_stock_lbls[i].text.begins_with("EMPTY"):
			var p := 0.5 + 0.5 * sin(_t * 8.0)
			rack_stock_lbls[i].modulate = Color("ff4a4a").lerp(Color("ffd21a"), p)

	# Supplier camion state machine
	match camion_state:
		"ordered":
			camion_timer -= delta
			if camion_timer <= 0.0:
				camion_state = "arriving"
				camion.visible = true
				camion.position = CAMION_HOME + Vector3(0, 0, 14.0)
		"arriving":
			camion.position.z = move_toward(camion.position.z, CAMION_HOME.z, delta * 32.0)
			if absf(camion.position.z - CAMION_HOME.z) < 0.05:
				camion.position = CAMION_HOME
				camion_state = "parked"
				_spawn_camion_bales()
				if game and game.has_method("on_camion_arrived"):
					game.on_camion_arrived(camion_manifest.size())
		"parked":
			if camion_bales_left() == 0:
				camion_state = "leaving"
				if game and game.has_method("on_camion_unloaded"):
					game.on_camion_unloaded()
		"leaving":
			camion.position.z += delta * 32.0
			if camion.position.z > CAMION_HOME.z + 18.0:
				camion.visible = false
				camion_state = "away"


func _sign(pos: Vector3, txt: String, col: Color, fsz := 36, rot_y := 0.0) -> Label3D:
	var lb := Label3D.new()
	lb.text = txt
	lb.font_size = fsz
	lb.outline_size = 10
	lb.modulate = col
	lb.position = pos
	lb.rotation.y = rot_y
	add_child(lb)
	return lb

func _build_location_props() -> void:
	if loc_id == "port":
		# Rail tracks along the loading dock
		for rx in [-32.0, -30.0]:
			U.add_box(self, Vector3(0.14, 0.08, 18.0), Vector3(rx, 0.04, 1.5), U.mat(Color("5b6570"), 0.4, 0.7))
		for rz in range(-6, 10, 1):
			U.add_box(self, Vector3(2.8, 0.06, 0.25), Vector3(-31.0, 0.03, float(rz)), U.mat(Color("5a4430"), 0.9))
		# Corrugated shipping containers (Brazil & USA Cotton)
		var c1 := U.add_box(self, Vector3(2.6, 2.8, 6.2), Vector3(-35.0, 1.4, -3.5), U.mat(Color("1f6fb2"), 0.45, 0.35))
		_sign(Vector3(-33.6, 2.0, -3.5), "BRASIL COTTON\nSANTOS PORT", Color("ffd21a"), 34, PI * 0.5)
		var c2 := U.add_box(self, Vector3(2.6, 2.8, 6.2), Vector3(-35.0, 1.4, 4.2), U.mat(Color("c6382b"), 0.45, 0.35))
		_sign(Vector3(-33.6, 2.0, 4.2), "USA COTTON\nMEMPHIS RAIL", Color("ffffff"), 34, PI * 0.5)
		# Stacked top container
		U.add_box(self, Vector3(2.6, 2.6, 6.2), Vector3(-35.0, 4.1, -3.5), U.mat(Color("2f855a"), 0.45, 0.35))
		# Yellow Port Gantry Crane legs & beam
		for gz in [-6.5, 8.5]:
			U.add_box(self, Vector3(0.45, 7.0, 0.45), Vector3(-33.2, 3.5, gz), U.mat(Color("f5b818"), 0.35, 0.4))
			U.add_box(self, Vector3(0.45, 7.0, 0.45), Vector3(-28.6, 3.5, gz), U.mat(Color("f5b818"), 0.35, 0.4))
			U.add_box(self, Vector3(5.2, 0.55, 0.55), Vector3(-30.9, 7.0, gz), U.mat(Color("f5b818"), 0.35, 0.4))
		var _u1 := c1
		var _u2 := c2
	elif loc_id == "fionorte":
		# Rival crimson banners & steel trusses
		for bz in [-4.5, 2.5]:
			U.add_box(self, Vector3(0.18, 1.8, 4.5), Vector3(-33.2, 3.8, bz), U.mat(Color("b91c1c"), 0.5))
			_sign(Vector3(-33.0, 3.8, bz), "FIONORTE\nRIVAL MILL", Color("ffd21a"), 36, PI * 0.5)
		for hx in [-28.0, -22.0, -16.0]:
			U.add_box(self, Vector3(0.35, 0.9, 0.35), Vector3(hx, 0.45, -7.2), U.mat(Color("ef4444"), 0.4))
	elif loc_id == "fabrica":
		# Warm indoor ceiling cross-beams linking hall directly to spinning floor
		for bz in [-5.0, 0.0, 5.0]:
			U.add_box(self, Vector3(19.0, 0.35, 0.4), Vector3(-23.5, 5.4, bz), U.mat(Color("475569"), 0.5, 0.5))

func make_golden_bale() -> Bale:
	for b in world.bales:
		if is_instance_valid(b) and b.rack_idx >= 0 and not b.carried and not b.is_golden:
			b.set_golden(true)
			return b
	return null
