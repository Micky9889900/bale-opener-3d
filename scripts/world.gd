class_name World
extends Node3D
const COFFEE_POS := Vector3(-11.0, 0.0, 8.8)
var loc_id := "fabrica"
var loc_variant := "day"
var rain_nodes: Array[Node3D] = []
var coffee_steam: Array[Node3D] = []
var main_sun: DirectionalLight3D = null
var _sun_base_energy := 1.15

const BED_H := 0.62
var game: Node
var bales: Array[Bale] = []
var truck: Node3D
var truck_home := Vector3(-10.7, 0.0, -2.0)
var truck_state := "parked"
var truck_timer := 0.0
var truck_slots: Array[Vector3] = []
var pallets: Array[Vector3] = []
var zone_rect := Rect2(8.2, 0.5, 3.0, 2.4)
var sun: DirectionalLight3D
var env: Environment
var lamps: Array[OmniLight3D] = []
var operator_arm: Node3D
var clouds: Array[Node3D] = []
var _t := 0.0
var theme := 0
var vest_col := Color("ff7a1a")
var hat_col := Color("ffd21a")
var truck_upg := 0
var truck_cap := 6
var fabric := 0                 # v2.2 fabric line index (Econ.FABRICS)
var dust: Array[CPUParticles3D] = []
var warehouse: Warehouse

func build(sky: int, outfit: Dictionary = {}, loc := "fabrica", variant := "day") -> void:
	loc_id = loc
	loc_variant = variant
	theme = sky
	if outfit.has("vest"):
		vest_col = Color(String(outfit["vest"]))
		hat_col = Color(String(outfit["hat"]))
	_environment(sky)
	_island()
	_decor()
	_buildings()
	_truck()
	_stock_area()
	_operator()
	_lines()
	_lamps(sky)
	_factory_fx(sky)
	_clouds()
	_walls()
	_weather()
	_build_location_yard()
	_build_coffee_corner()

func _environment(sky: int) -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sm := ProceduralSkyMaterial.new()
	var skyr := Sky.new()
	skyr.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = skyr
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c4cbd6")
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.05
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_blur = 1.6
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.rotation = Vector3(deg_to_rad(-52.0), deg_to_rad(-38.0), 0)
	if sky == 0:
		sm.sky_top_color = Color("3d8fe6")
		sm.sky_horizon_color = Color("bfe2ff")
		sm.ground_horizon_color = Color("b9dcc0")
		sm.ground_bottom_color = Color("5f9a4f")
		sun.light_color = Color("fff3de")
		sun.light_energy = 1.15
		env.ambient_light_energy = 0.5
	elif sky == 1:
		sm.sky_top_color = Color("4a6fd0")
		sm.sky_horizon_color = Color("ffc58a")
		sm.ground_horizon_color = Color("e7b88a")
		sm.ground_bottom_color = Color("6a7f4a")
		sun.light_color = Color("ffd0a0")
		sun.light_energy = 1.15
		sun.rotation = Vector3(deg_to_rad(-30.0), deg_to_rad(-60.0), 0)
		env.ambient_light_energy = 0.48
		env.ambient_light_color = Color("d8c8bc")
	elif sky == 3:
		sm.sky_top_color = Color("6fa8e8")
		sm.sky_horizon_color = Color("eef7ff")
		sm.ground_horizon_color = Color("e4eef8")
		sm.ground_bottom_color = Color("b8c8da")
		sun.light_color = Color("f4f8ff")
		sun.light_energy = 1.05
		env.ambient_light_energy = 0.6
		env.ambient_light_color = Color("d4e0f0")
	elif sky == 4:
		sm.sky_top_color = Color("5a9be8")
		sm.sky_horizon_color = Color("ffd6e8")
		sm.ground_horizon_color = Color("f0c8d8")
		sm.ground_bottom_color = Color("7aa860")
		sun.light_color = Color("fff0f0")
		sun.light_energy = 1.12
		env.ambient_light_energy = 0.52
		env.ambient_light_color = Color("e0ccd8")
	elif sky == 5:
		# Clean Modern: crisp white daylight, cool neutral palette
		sm.sky_top_color = Color("8cc8ff")
		sm.sky_horizon_color = Color("f4fbff")
		sm.ground_horizon_color = Color("e8eef2")
		sm.ground_bottom_color = Color("9fb4a0")
		sun.light_color = Color("ffffff")
		sun.light_energy = 1.2
		env.ambient_light_energy = 0.62
		env.ambient_light_color = Color("e6edf5")
		env.adjustment_saturation = 1.0
		env.tonemap_exposure = 0.98
	else:
		sm.sky_top_color = Color("0c1636")
		sm.sky_horizon_color = Color("2a3d72")
		sm.ground_horizon_color = Color("23345e")
		sm.ground_bottom_color = Color("15243c")
		sun.light_color = Color("a9c2ff")
		sun.light_energy = 0.45
		env.ambient_light_energy = 0.42
		env.ambient_light_color = Color("7f8fb8")
		env.glow_intensity = 0.8
	sm.sun_angle_max = 20.0
	we.environment = env
	add_child(we)
	add_child(sun)

func _island() -> void:
	var concrete := U.tex_mat("concrete", Color(1, 1, 1), U.noise_tex("concrete", 0.04, Color("6f757d"), Color("878d95"), 4), 0.35, 0.92)
	if theme == 5:
		concrete = U.tex_mat("concrete_m", Color(1, 1, 1), U.noise_tex("concrete_m", 0.04, Color("a8afb6"), Color("bfc5cc"), 4), 0.35, 0.6)
	elif theme == 1:
		concrete = U.tex_mat("concrete_s", Color(1, 1, 1), U.noise_tex("concrete_s", 0.04, Color("80746a"), Color("9a8d80"), 4), 0.35, 0.92)
	var grass := U.tex_mat("grass", Color(1, 1, 1), U.noise_tex("grass", 0.06, Color("4f9d39"), Color("79c34f"), 3), 0.5, 1.0)
	if theme == 3:
		grass = U.tex_mat("snow", Color(1, 1, 1), U.noise_tex("snow", 0.06, Color("dfe8f2"), Color("ffffff"), 3), 0.6, 1.0)
	var dirt := U.tex_mat("dirt", Color(1, 1, 1), U.noise_tex("dirt", 0.08, Color("6b4428"), Color("9a6a43"), 3), 0.6, 1.0)
	var rock := U.tex_mat("rock", Color(1, 1, 1), U.noise_tex("rock", 0.05, Color("5a4a3e"), Color("7f6b5a"), 4, true), 0.5, 1.0)
	U.add_box(self, Vector3(65.4, 0.5, 17.4), Vector3(-1.5, -0.25, 0), concrete, 0.12)
	U.add_box(self, Vector3(68.6, 0.6, 20.6), Vector3(-1.5, -0.33, 0), grass, 0.28)
	U.add_box(self, Vector3(68.3, 2.3, 20.3), Vector3(-1.5, -1.75, 0), dirt, 0.35)
	U.add_box(self, Vector3(68.4, 0.12, 20.4), Vector3(-1.5, -1.2, 0), U.mat(Color("7d5434"), 1.0), 0.06)
	U.add_box(self, Vector3(64.0, 1.8, 17.0), Vector3(-1.5, -3.6, 0), rock, 0.6)
	U.add_box(self, Vector3(33.0, 1.5, 11.0), Vector3(9.5, -4.9, 0.3), rock, 0.6)
	U.add_box(self, Vector3(15.0, 1.4, 5.0), Vector3(9.5, -6.0, 0.6), rock, 0.6)
	# divider between bale yard and the spinning hall
	U.flat(self, Vector2(0.14, 17.0), Vector3(13.6, 0.012, 0), U.mat(Color("f6c21c"), 0.5, 0.0, 0.25))

func _rand_ring_point(rng: RandomNumberGenerator) -> Vector3:
	while true:
		var x := rng.randf_range(-14.6, 32.6)
		var z := rng.randf_range(-10.1, 10.1)
		if x < -13.35 or x > 31.35 or absf(z) > 8.85:
			return Vector3(x, 0.0, z)
	return Vector3.ZERO

func _decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tuft_mm := MultiMesh.new()
	tuft_mm.transform_format = MultiMesh.TRANSFORM_3D
	tuft_mm.use_colors = true
	tuft_mm.mesh = U.sphere_mesh(0.16, 8)
	tuft_mm.instance_count = 380
	for i in 380:
		var p := _rand_ring_point(rng)
		var s := rng.randf_range(0.7, 1.6)
		var t := Transform3D(Basis().scaled(Vector3(s, s * 0.7, s)), p + Vector3(0, 0.0, 0))
		tuft_mm.set_instance_transform(i, t)
		if theme == 3:
			tuft_mm.set_instance_color(i, Color("e8f0f8").lerp(Color("ffffff"), rng.randf()))
		else:
			tuft_mm.set_instance_color(i, Color("3f8f2f").lerp(Color("8fd45a"), rng.randf()))
	var tm := StandardMaterial3D.new()
	tm.vertex_color_use_as_albedo = true
	tm.roughness = 1.0
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = tuft_mm
	mmi.material_override = tm
	add_child(mmi)
	var fl_mm := MultiMesh.new()
	fl_mm.transform_format = MultiMesh.TRANSFORM_3D
	fl_mm.use_colors = true
	fl_mm.mesh = U.sphere_mesh(0.07, 6)
	fl_mm.instance_count = 260
	var fcols := [Color("ffffff"), Color("ffe14a"), Color("ff7fb5"), Color("b48cff"), Color("ff6a4a")]
	for i in 260:
		var p := _rand_ring_point(rng)
		fl_mm.set_instance_transform(i, Transform3D(Basis(), p + Vector3(0, 0.1, 0)))
		fl_mm.set_instance_color(i, fcols[rng.randi() % fcols.size()])
	var fmat := StandardMaterial3D.new()
	fmat.vertex_color_use_as_albedo = true
	fmat.roughness = 0.8
	var fmi := MultiMeshInstance3D.new()
	fmi.multimesh = fl_mm
	fmi.material_override = fmat
	fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fmi)
	var trunk := U.mat(Color("7a4a2a"), 0.9)
	var g1 := U.mat(Color("2f8a3a"), 0.85)
	var g2 := U.mat(Color("3fa64a"), 0.85)
	var g3 := U.mat(Color("68c24f"), 0.85)
	if theme == 3:
		g1 = U.mat(Color("2d6a4a"), 0.85)
		g2 = U.mat(Color("e9f1f8"), 0.8)
		g3 = U.mat(Color("ffffff"), 0.8)
	elif theme == 4:
		g1 = U.mat(Color("e77fae"), 0.85)
		g2 = U.mat(Color("f6a8c8"), 0.85)
		g3 = U.mat(Color("ffd0e2"), 0.85)
	var trees := [Vector3(-14.0, 0, -9.4), Vector3(-12.2, 0, -9.7), Vector3(-14.1, 0, -6.5), Vector3(-14.0, 0, 2.5), Vector3(-14.2, 0, 6.5),
		Vector3(32.1, 0, -9.3), Vector3(30.0, 0, -9.7), Vector3(32.0, 0, -5.8), Vector3(32.2, 0, 3.0), Vector3(32.0, 0, 9.4),
		Vector3(12.0, 0, -9.7), Vector3(17.0, 0, -9.8), Vector3(22.5, 0, -9.7), Vector3(27.0, 0, 9.6), Vector3(19.0, 0, 9.7),
		Vector3(-5.0, 0, -9.7), Vector3(3.5, 0, -9.8), Vector3(8.0, 0, -9.7)]
	for i in trees.size():
		var p: Vector3 = trees[i]
		var s := 0.8 + 0.4 * rng.randf()
		var tr := Node3D.new()
		tr.position = p
		tr.scale = Vector3(s, s, s)
		add_child(tr)
		U.add_cyl(tr, 0.14, 0.9, Vector3(0, 0.45, 0), trunk, Vector3.ZERO, 0.1, 8)
		if i % 3 == 2:
			U.add_sphere(tr, 0.75, Vector3(0, 1.45, 0), g2, Vector3.ONE, 12)
			U.add_sphere(tr, 0.5, Vector3(0.35, 1.85, 0.1), g3, Vector3.ONE, 10)
		else:
			U.add_cyl(tr, 0.85, 1.0, Vector3(0, 1.1, 0), g1, Vector3.ZERO, 0.0, 10)
			U.add_cyl(tr, 0.68, 0.9, Vector3(0, 1.65, 0), g2, Vector3.ZERO, 0.0, 10)
			U.add_cyl(tr, 0.48, 0.8, Vector3(0, 2.15, 0), g3, Vector3.ZERO, 0.0, 10)
	var rockm := U.mat(Color("9a9890"), 0.95)
	for i in 14:
		var p := _rand_ring_point(rng)
		U.add_sphere(self, rng.randf_range(0.15, 0.32), p, rockm, Vector3(1.3, 0.7, 1.0), 8)
	for i in 10:
		var p := _rand_ring_point(rng)
		U.add_sphere(self, rng.randf_range(0.3, 0.45), p + Vector3(0, 0.1, 0), g2, Vector3(1.2, 0.8, 1.2), 10)

func _window(parent: Node3D, pos: Vector3, size: Vector2, rot_y := 0.0) -> void:
	var w := Node3D.new()
	w.position = pos
	w.rotation.y = rot_y
	parent.add_child(w)
	U.add_box(w, Vector3(size.x + 0.12, size.y + 0.12, 0.06), Vector3.ZERO, U.mat(Color("f2f5f8"), 0.5), 0.02)
	U.add_box(w, Vector3(size.x, size.y, 0.08), Vector3(0, 0, 0.01), U.mat(Color("244a7a"), 0.15, 0.3), 0.01)
	U.add_box(w, Vector3(0.04, size.y, 0.1), Vector3(0, 0, 0.02), U.mat(Color("f2f5f8"), 0.5), 0.0)

func _buildings() -> void:
	var wall := U.tex_mat("wall", Color(1, 1, 1), U.noise_tex("wall", 0.12, Color("9fa9b8"), Color("b9c2cf"), 2), 0.8, 0.85)
	var blue := U.mat(Color("2c5fb8"), 0.5)
	var red := U.mat(Color("c8382c"), 0.6)
	var grey := U.mat(Color("6d747d"), 0.7)
	var b := Node3D.new()
	add_child(b)
	# main hall
	U.add_box(b, Vector3(9.4, 3.4, 2.8), Vector3(-7.9, 1.7, -7.0), wall, 0.12)
	U.add_box(b, Vector3(9.5, 0.35, 2.9), Vector3(-7.9, 0.18, -7.0), blue, 0.06)
	U.add_box(b, Vector3(9.5, 0.2, 2.9), Vector3(-7.9, 3.35, -7.0), blue, 0.06)
	var roof := PrismMesh.new()
	roof.size = Vector3(3.6, 1.3, 10.2)
	U.add_mesh(b, roof, Vector3(-7.9, 4.1, -7.0), red, Vector3(0, PI / 2, 0))
	U.add_box(b, Vector3(10.3, 0.12, 0.2), Vector3(-7.9, 3.5, -5.2), U.mat(Color("9e2a21"), 0.6), 0.03)
	for i in 4:
		_window(b, Vector3(-11.6 + i * 1.6, 2.3, -5.58), Vector2(0.9, 0.7))
	# dock door
	U.add_box(b, Vector3(2.4, 2.3, 0.1), Vector3(-5.0, 1.15, -5.56), U.mat(Color("3a6fd1"), 0.5), 0.04)
	for i in 6:
		U.add_box(b, Vector3(2.4, 0.04, 0.12), Vector3(-5.0, 0.3 + i * 0.36, -5.5), U.mat(Color("2a54a8"), 0.5), 0.0)
	U.add_box(b, Vector3(2.9, 0.1, 0.9), Vector3(-5.0, 2.6, -5.2), grey, 0.04)
	var sgn := Label3D.new()
	sgn.text = "BALE STORE"
	sgn.font_size = 72
	sgn.outline_size = 10
	sgn.modulate = Color("ffffff")
	sgn.outline_modulate = Color("1d3f86")
	sgn.position = Vector3(-9.6, 3.0, -5.54)
	b.add_child(sgn)
	U.solid(b, Vector3(9.6, 4, 3.0), Vector3(-7.9, 2, -7.0))
	# annex / office
	U.add_box(b, Vector3(5.6, 3.0, 2.2), Vector3(-0.4, 1.5, -7.3), U.mat(Color("c8ced8"), 0.8), 0.12)
	U.add_box(b, Vector3(5.8, 0.25, 2.4), Vector3(-0.4, 3.05, -7.3), blue, 0.08)
	U.add_box(b, Vector3(5.7, 0.3, 2.3), Vector3(-0.4, 0.15, -7.3), blue, 0.05)
	U.add_box(b, Vector3(0.9, 1.7, 0.08), Vector3(-1.6, 0.85, -6.18), blue, 0.03)
	_window(b, Vector3(0.2, 1.9, -6.18), Vector2(1.0, 0.75))
	_window(b, Vector3(1.6, 1.9, -6.18), Vector2(1.0, 0.75))
	U.add_box(b, Vector3(1.0, 0.6, 0.8), Vector3(0.9, 3.45, -7.6), U.mat(Color("d8dde3"), 0.5, 0.3), 0.08)
	U.add_cyl(b, 0.2, 0.25, Vector3(0.9, 3.85, -7.6), grey)
	U.add_cyl(b, 0.18, 1.4, Vector3(-2.6, 3.7, -7.8), U.mat(Color("c3c8cf"), 0.3, 0.75))
	for i in 5:
		U.add_box(b, Vector3(0.9, 0.08, 0.3), Vector3(-2.75, 0.15 + i * 0.3, -5.9 - i * 0.05), grey, 0.02)
	U.solid(b, Vector3(5.8, 3.4, 2.4), Vector3(-0.4, 1.7, -7.3))
	# blowroom building
	U.add_box(b, Vector3(8.8, 2.6, 1.9), Vector3(8.2, 1.3, -7.5), wall, 0.12)
	U.add_box(b, Vector3(8.9, 0.25, 2.0), Vector3(8.2, 2.62, -7.5), blue, 0.08)
	U.add_box(b, Vector3(8.9, 0.3, 2.0), Vector3(8.2, 0.15, -7.5), blue, 0.05)
	for i in 3:
		_window(b, Vector3(5.2 + i * 2.2, 1.6, -6.54), Vector2(1.2, 0.6))
	var s2 := Label3D.new()
	s2.text = "BLOWROOM"
	s2.font_size = 64
	s2.outline_size = 10
	s2.outline_modulate = Color("1d3f86")
	s2.position = Vector3(10.6, 2.25, -6.52)
	b.add_child(s2)
	U.solid(b, Vector3(9.0, 3.0, 2.1), Vector3(8.2, 1.5, -7.5))

func _truck() -> void:
	truck = Node3D.new()
	truck.position = truck_home
	add_child(truck)
	var red := U.mat(Color("d4322a"), 0.35, 0.1)
	var dark := U.mat(Color("2a2d33"), 0.6, 0.3)
	var black := U.mat(Color("18191c"), 0.85)
	var chrome := U.mat(Color("d6dbe1"), 0.2, 0.9)
	var bedm := U.mat(Color("5d6672"), 0.6, 0.3)
	var glass := U.mat(Color("1f3c66"), 0.08, 0.4)
	U.add_box(truck, Vector3(1.7, 0.26, 4.7), Vector3(0, 0.49, 0), bedm, 0.06)
	U.add_box(truck, Vector3(1.72, 0.08, 4.72), Vector3(0, 0.6, 0), U.mat(Color("8a6a48"), 0.9), 0.02)
	U.add_box(truck, Vector3(0.5, 0.25, 6.2), Vector3(0, 0.3, 0.8), dark, 0.04)
	U.add_box(truck, Vector3(1.7, 2.1, 0.12), Vector3(0, 1.67, 2.32), red, 0.05)
	U.add_box(truck, Vector3(0.08, 2.0, 4.6), Vector3(-0.82, 1.62, 0), U.mat(Color("2f5fb8"), 0.7), 0.03)
	U.add_box(truck, Vector3(1.8, 0.1, 4.8), Vector3(0, 2.7, 0), red, 0.04)
	for pz in [-2.3, 2.3]:
		U.add_box(truck, Vector3(0.1, 2.1, 0.1), Vector3(0.82, 1.66, pz), red, 0.02)
	U.add_box(truck, Vector3(0.1, 2.1, 0.1), Vector3(0.82, 1.66, 0.0), red, 0.02)
	U.add_cyl(truck, 0.12, 2.0, Vector3(0.78, 1.65, -2.15), U.mat(Color("2f5fb8"), 0.7))
	U.add_cyl(truck, 0.12, 2.0, Vector3(0.6, 1.65, -2.2), U.mat(Color("2f5fb8"), 0.7))
	U.add_box(truck, Vector3(1.75, 0.1, 0.1), Vector3(0, 0.75, -2.38), U.stripe_mat(), 0.02)
	for wz in [-1.9, -1.1]:
		for wx in [-0.72, 0.72]:
			U.add_cyl(truck, 0.36, 0.28, Vector3(wx, 0.36, wz), black, Vector3(0, 0, PI / 2), -1.0, 18)
			U.add_cyl(truck, 0.18, 0.29, Vector3(wx, 0.36, wz), chrome, Vector3(0, 0, PI / 2), -1.0, 12)
	# cab
	var cz := 3.3
	U.add_box(truck, Vector3(1.8, 0.5, 1.9), Vector3(0, 0.6, cz), dark, 0.08)
	U.add_box(truck, Vector3(1.8, 1.55, 1.55), Vector3(0, 1.55, cz + 0.05), red, 0.24)
	U.add_box(truck, Vector3(1.82, 0.4, 0.9), Vector3(0, 2.45, cz - 0.25), red, 0.16)
	U.add_box(truck, Vector3(1.5, 0.7, 0.06), Vector3(0, 1.85, cz + 0.83), glass, 0.04)
	U.add_box(truck, Vector3(0.06, 0.6, 0.8), Vector3(0.9, 1.85, cz + 0.2), glass, 0.03)
	U.add_box(truck, Vector3(0.06, 0.6, 0.8), Vector3(-0.9, 1.85, cz + 0.2), glass, 0.03)
	U.add_box(truck, Vector3(1.2, 0.45, 0.06), Vector3(0, 1.05, cz + 0.84), dark, 0.03)
	for gy in [0.95, 1.05, 1.15]:
		U.add_box(truck, Vector3(1.1, 0.03, 0.08), Vector3(0, gy, cz + 0.86), chrome, 0.0)
	U.add_box(truck, Vector3(1.9, 0.22, 0.2), Vector3(0, 0.62, cz + 0.88), chrome, 0.06)
	for hx in [-0.68, 0.68]:
		U.add_box(truck, Vector3(0.28, 0.16, 0.06), Vector3(hx, 1.05, cz + 0.85), U.mat(Color("fff6cf"), 0.2, 0.0, 2.5), 0.03)
		U.add_box(truck, Vector3(0.06, 0.3, 0.12), Vector3(hx * 1.42, 2.0, cz + 0.65), dark, 0.02)
	U.add_cyl(truck, 0.06, 1.3, Vector3(0.82, 2.0, cz - 0.7), chrome)
	for wx in [-0.78, 0.78]:
		for wz in [cz + 0.35, cz - 0.75]:
			U.add_cyl(truck, 0.38, 0.3, Vector3(wx, 0.38, wz), black, Vector3(0, 0, PI / 2), -1.0, 18)
			U.add_cyl(truck, 0.18, 0.31, Vector3(wx, 0.38, wz), chrome, Vector3(0, 0, PI / 2), -1.0, 12)
	U.solid(truck, Vector3(1.7, BED_H, 4.7), Vector3(0, BED_H * 0.5, 0))
	U.solid(truck, Vector3(0.3, 2.6, 4.7), Vector3(-0.75, 1.3, 0))
	U.solid(truck, Vector3(1.9, 2.6, 2.1), Vector3(0, 1.3, cz))
	for k in 3:
		for lvl in 2:
			truck_slots.append(Vector3(0.0, BED_H + lvl * (Bale.SIZE.y + 0.02), -1.45 + k * 1.4))
	var dock := Label3D.new()
	dock.text = "DOCK 1"
	dock.font_size = 72
	dock.outline_size = 10
	dock.modulate = Color("f6c21c")
	dock.rotation = Vector3(-PI / 2, PI / 2, 0)
	dock.position = Vector3(-8.6, 0.02, 2.6)
	add_child(dock)

func fill_truck() -> void:
	for i in truck_slots.size():
		var lp: Vector3 = truck_slots[i]
		var b := spawn_bale(truck.position + lp, PI / 2)
		b.in_truck = true
		if i % 2 == 1:
			var under: Bale = bales[bales.size() - 2]
			b.below = under
			under.above = b

func truck_count() -> int:
	var c := 0
	for b in bales:
		if b.in_truck:
			c += 1
	return c

func in_truck_bed(p: Vector3) -> bool:
	if truck_state != "parked":
		return false
	var lx := p.x - truck.position.x
	var lz := p.z - truck.position.z
	return absf(lx) < 0.85 and absf(lz) < 2.35

func _stock_area() -> void:
	var wood := U.mat(Color("b07a45"), 0.9)
	var wood2 := U.mat(Color("8d5d31"), 0.9)
	for row in 2:
		for c in 4:
			var p := Vector3(-5.6 + c * 1.5, 0.0, -2.4 - row * 1.6)
			pallets.append(p)
			U.add_box(self, Vector3(1.2, 0.04, 0.95), p + Vector3(0, 0.13, 0), wood, 0.01)
			for dx in [-0.5, 0.0, 0.5]:
				U.add_box(self, Vector3(0.14, 0.1, 0.95), p + Vector3(dx, 0.06, 0), wood2, 0.01)
	U.flat(self, Vector2(6.6, 0.09), Vector3(-3.35, 0.011, -1.6), U.mat(Color("f6c21c"), 0.5, 0.0, 0.25))
	U.flat(self, Vector2(0.09, 3.6), Vector3(-6.6, 0.011, -3.4), U.mat(Color("f6c21c"), 0.5, 0.0, 0.25))
	U.flat(self, Vector2(0.09, 3.6), Vector3(-0.1, 0.011, -3.4), U.mat(Color("f6c21c"), 0.5, 0.0, 0.25))
	var lb := Label3D.new()
	lb.text = "STOCK"
	lb.font_size = 80
	lb.outline_size = 12
	lb.modulate = Color("f6c21c")
	lb.rotation = Vector3(-PI / 2, 0, 0)
	lb.position = Vector3(-3.35, 0.02, -1.1)
	add_child(lb)

func fill_stock(rows: int) -> void:
	for i in pallets.size():
		if i >= rows * 4:
			break
		var p: Vector3 = pallets[i]
		var b1 := spawn_bale(p + Vector3(0, 0.15, 0), 0.0)
		var b2 := spawn_bale(p + Vector3(0, 0.15 + Bale.SIZE.y + 0.02, 0), 0.0)
		b2.below = b1
		b1.above = b2

func on_pallet(p: Vector3) -> bool:
	for q in pallets:
		if absf(p.x - q.x) < 0.62 and absf(p.z - q.z) < 0.55:
			return true
	return false

func _operator() -> void:
	var r := zone_rect
	var c := Vector3(r.position.x + r.size.x * 0.5, 0, r.position.y + r.size.y * 0.5)
	var hatch := StandardMaterial3D.new()
	hatch.albedo_texture = U.stripe_tex()
	hatch.albedo_color = Color(1, 1, 1, 0.55)
	hatch.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hatch.uv1_triplanar = true
	hatch.uv1_world_triplanar = true
	hatch.uv1_scale = Vector3(1.4, 1.4, 1.4)
	U.flat(self, r.size, c + Vector3(0, 0.006, 0), hatch)
	var y := U.mat(Color("f6c21c"), 0.5, 0.0, 0.3)
	U.flat(self, Vector2(r.size.x, 0.12), c + Vector3(0, 0.012, -r.size.y * 0.5), y)
	U.flat(self, Vector2(r.size.x, 0.12), c + Vector3(0, 0.012, r.size.y * 0.5), y)
	U.flat(self, Vector2(0.12, r.size.y), c + Vector3(-r.size.x * 0.5, 0.012, 0), y)
	U.flat(self, Vector2(0.12, r.size.y), c + Vector3(r.size.x * 0.5, 0.012, 0), y)
	var grey := U.mat(Color("8d949c"), 0.5, 0.4)
	var pp := Vector3(c.x, 0, c.z - 0.45)
	U.add_box(self, Vector3(0.95, 1.05, 0.5), pp + Vector3(0, 0.52, 0), grey, 0.08)
	U.add_box(self, Vector3(1.0, 0.1, 0.6), pp + Vector3(0, 1.1, 0.03), U.mat(Color("5d646c"), 0.5, 0.4), 0.04, Vector3(0.45, 0, 0))
	U.add_box(self, Vector3(0.5, 0.3, 0.04), pp + Vector3(-0.1, 1.15, -0.05), U.mat(Color("3fe0ff"), 0.3, 0.0, 1.8), 0.02, Vector3(0.45, 0, 0))
	U.add_cyl(self, 0.05, 0.04, pp + Vector3(0.3, 1.16, 0.02), U.mat(Color("ff2a2a"), 0.4, 0.0, 2.0), Vector3(0.45, 0, 0))
	U.add_cyl(self, 0.05, 0.04, pp + Vector3(0.3, 1.12, 0.12), U.mat(Color("2aff5a"), 0.4, 0.0, 2.0), Vector3(0.45, 0, 0))
	# operator figure
	var op := Node3D.new()
	op.position = Vector3(c.x, 0, c.z + 0.25)
	add_child(op)
	var vest := U.mat(vest_col, 0.7)
	var pants := U.mat(Color("2b3f6b"), 0.8)
	U.add_box(op, Vector3(0.16, 0.55, 0.18), Vector3(-0.11, 0.28, 0), pants, 0.06)
	U.add_box(op, Vector3(0.16, 0.55, 0.18), Vector3(0.11, 0.28, 0), pants, 0.06)
	U.add_box(op, Vector3(0.46, 0.55, 0.28), Vector3(0, 0.82, 0), vest, 0.12)
	U.add_box(op, Vector3(0.47, 0.06, 0.29), Vector3(0, 0.78, 0), U.mat(Color("e8f0f0"), 0.3, 0.0, 0.5), 0.02)
	U.add_sphere(op, 0.16, Vector3(0, 1.25, 0), U.mat(Color("e7b088"), 0.8))
	U.add_sphere(op, 0.18, Vector3(0, 1.33, 0), U.mat(hat_col, 0.35), Vector3(1.0, 0.62, 1.0))
	U.add_cyl(op, 0.21, 0.02, Vector3(0, 1.31, -0.02), U.mat(hat_col, 0.35))
	operator_arm = Node3D.new()
	operator_arm.position = Vector3(0.28, 1.0, 0)
	op.add_child(operator_arm)
	U.add_box(operator_arm, Vector3(0.12, 0.12, 0.45), Vector3(0, 0, -0.2), vest, 0.05)
	var oarm2 := U.add_box(op, Vector3(0.12, 0.45, 0.12), Vector3(-0.28, 0.82, 0), vest, 0.05)
	oarm2.rotation.x = 0.2
	U.solid(self, Vector3(1.0, 1.2, 0.6), pp + Vector3(0, 0.6, 0))

func in_zone(p: Vector3) -> bool:
	return zone_rect.has_point(Vector2(p.x, p.z))

func _lines() -> void:
	var y := U.mat(Color("f6c21c"), 0.5, 0.0, 0.25)
	var wht := U.mat(Color("e8ecef"), 0.6)
	U.flat(self, Vector2(0.09, 7.5), Vector3(-8.75, 0.011, 0.3), y)
	U.flat(self, Vector2(0.09, 10.5), Vector3(12.6, 0.011, 2.5), y)
	U.flat(self, Vector2(24.0, 0.09), Vector3(0.6, 0.011, 7.6), y)
	for i in 8:
		U.flat(self, Vector2(0.7, 0.18), Vector3(-1.0 + i * 1.3, 0.011, 5.4), wht)
	var bol := U.stripe_mat()
	for p in [Vector3(-9.2, 0, 3.6), Vector3(-9.2, 0, -3.8), Vector3(12.2, 0, -1.2), Vector3(7.7, 0, 0.5), Vector3(7.7, 0, 2.9)]:
		U.add_cyl(self, 0.13, 0.7, p + Vector3(0, 0.35, 0), bol, Vector3.ZERO, -1.0, 12)
		U.add_sphere(self, 0.13, p + Vector3(0, 0.7, 0), U.mat(Color("f6c21c"), 0.5), Vector3(1, 0.5, 1), 10)
	var barrel := U.mat(Color("2c6fd1"), 0.4, 0.3)
	for p in [Vector3(12.3, 0, 6.8), Vector3(11.6, 0, 7.1), Vector3(12.4, 0, 6.0)]:
		U.add_cyl(self, 0.3, 0.85, p + Vector3(0, 0.43, 0), barrel, Vector3.ZERO, -1.0, 16)
		U.add_cyl(self, 0.31, 0.05, p + Vector3(0, 0.6, 0), U.mat(Color("1e4f9c"), 0.4), Vector3.ZERO, -1.0, 16)
	U.solid(self, Vector3(1.5, 1.0, 1.5), Vector3(12.0, 0.5, 6.6))
	var cone := U.mat(Color("ff6a1a"), 0.5)
	for p in [Vector3(-1.5, 0, 7.0), Vector3(1.0, 0, 7.0)]:
		U.add_cyl(self, 0.18, 0.5, p + Vector3(0, 0.25, 0), cone, Vector3.ZERO, 0.03, 12)
		U.add_box(self, Vector3(0.42, 0.05, 0.42), p + Vector3(0, 0.025, 0), U.mat(Color("2a2d33"), 0.7), 0.02)
	# extinguisher & crates
	U.add_cyl(self, 0.12, 0.5, Vector3(2.6, 0.25, -6.0), U.mat(Color("e0221c"), 0.4), Vector3.ZERO, -1.0, 12)
	var crate := U.mat(Color("c08a50"), 0.9)
	U.add_box(self, Vector3(0.8, 0.6, 0.8), Vector3(-12.2, 0.3, 6.8), crate, 0.06)
	U.add_box(self, Vector3(0.7, 0.5, 0.7), Vector3(-12.2, 0.85, 6.8), crate, 0.06)
	U.add_box(self, Vector3(0.8, 0.6, 0.8), Vector3(-11.3, 0.3, 7.2), crate, 0.06)
	U.solid(self, Vector3(2.0, 1.2, 1.6), Vector3(-11.8, 0.6, 7.0))

func _lamps(sky: int) -> void:
	var pole := U.mat(Color("3a3f47"), 0.5, 0.5)
	var glow := U.mat(Color("fff1c4"), 0.2, 0.0, 4.0 if sky == 2 else 1.0)
	for p in [Vector3(-12.6, 0, 4.0), Vector3(12.8, 0, -3.5), Vector3(-12.6, 0, -4.2), Vector3(2.0, 0, -5.6)]:
		U.add_cyl(self, 0.07, 3.6, p + Vector3(0, 1.8, 0), pole, Vector3.ZERO, -1.0, 8)
		U.add_box(self, Vector3(0.5, 0.12, 0.3), p + Vector3(0, 3.6, 0), pole, 0.04)
		U.add_box(self, Vector3(0.4, 0.05, 0.22), p + Vector3(0, 3.53, 0), glow, 0.02)
		if sky == 2:
			var l := OmniLight3D.new()
			l.position = p + Vector3(0, 3.3, 0)
			l.light_color = Color("ffd89a")
			l.light_energy = 2.2
			l.omni_range = 9.0
			add_child(l)
			lamps.append(l)

# v2.2: warm industrial pendant lamps, floating cotton dust, neon accents for the night theme
func _factory_fx(sky: int) -> void:
	var warm := Color("ffc982")
	if sky == 5:
		warm = Color("f4f8ff")
	elif sky == 2:
		warm = Color("ffb870")
	var shade := U.mat(Color("2d3138"), 0.45, 0.6)
	var bulb := U.mat(warm, 0.2, 0.0, 3.0)
	var cable := U.mat(Color("1b1c1f"), 0.8)
	for lp: Vector3 in [Vector3(3.6, 0, -3.0), Vector3(7.4, 0, -3.0), Vector3(17.5, 0, -3.1), Vector3(24.0, 0, -3.1), Vector3(21.0, 0, 2.4)]:
		var top := lp + Vector3(0, 4.6, 0)
		U.add_cyl(self, 0.012, 1.0, top + Vector3(0, 0.5, 0), cable, Vector3.ZERO, -1.0, 4)
		U.add_cyl(self, 0.34, 0.26, top, shade, Vector3.ZERO, 0.06, 12)
		U.add_sphere(self, 0.1, top + Vector3(0, -0.12, 0), bulb, Vector3.ONE, 8)
		var l := OmniLight3D.new()
		l.position = top + Vector3(0, -0.4, 0)
		l.light_color = warm
		l.light_energy = 1.4 if sky == 2 else (0.55 if sky == 5 else 0.8)
		l.omni_range = 6.0
		l.omni_attenuation = 1.4
		add_child(l)
		lamps.append(l)
	if sky == 2:
		var cy := U.mat(Color("00e5ff"), 0.3, 0.0, 3.5)
		var mg := U.mat(Color("ff3fd0"), 0.3, 0.0, 3.5)
		U.flat(self, Vector2(10.0, 0.08), Vector3(5.6, 0.02, -1.55), mg)
		U.flat(self, Vector2(10.0, 0.08), Vector3(5.6, 0.02, -4.45), cy)
		U.flat(self, Vector2(0.08, 16.6), Vector3(13.85, 0.02, 0), cy)
		U.flat(self, Vector2(16.0, 0.08), Vector3(22.0, 0.02, -3.2), mg)
		for nl in [[Vector3(-3.4, 2.4, -3.2), Color("ff3fd0")], [Vector3(10.5, 2.4, -1.0), Color("00e5ff")], [Vector3(22.0, 2.6, -3.2), Color("b44cff")]]:
			var o := OmniLight3D.new()
			o.position = nl[0]
			o.light_color = nl[1]
			o.light_energy = 1.6
			o.omni_range = 7.0
			add_child(o)
			lamps.append(o)
	# floating cotton dust / fibre particles over the bale line and the spinning hall
	var qm := QuadMesh.new()
	qm.size = Vector2(0.06, 0.06)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dm.vertex_color_use_as_albedo = true
	dm.albedo_color = Color(1, 1, 1, 0.75) if sky != 2 else Color(0.85, 0.95, 1.0, 0.9)
	qm.material = dm
	for area in [[Vector3(5.5, 1.6, -2.6), Vector3(5.5, 1.4, 1.6), 46], [Vector3(21.5, 1.8, -1.0), Vector3(8.0, 1.6, 5.5), 50]]:
		var p := CPUParticles3D.new()
		p.mesh = qm
		p.amount = int(area[2])
		p.lifetime = 6.0
		p.preprocess = 6.0
		p.position = area[0]
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = area[1]
		p.direction = Vector3(0.3, 1, 0)
		p.spread = 70.0
		p.gravity = Vector3(0.05, 0.03, 0)
		p.initial_velocity_min = 0.03
		p.initial_velocity_max = 0.16
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.6
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.2, Color(1, 1, 1, 0.8))
		g.add_point(0.8, Color(1, 1, 1, 0.6))
		p.color_ramp = g
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		dust.append(p)

func _clouds() -> void:
	var cm := U.mat(Color(1, 1, 1), 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for p in [Vector3(-38, 6, -18), Vector3(24, 8, -20), Vector3(-44, 4, 10), Vector3(42, 3, -2), Vector3(4, 10, -28), Vector3(-10, -6, 18), Vector3(16, -5, 16)]:
		var c := Node3D.new()
		c.position = p
		add_child(c)
		for i in 5:
			U.add_sphere(c, rng.randf_range(1.2, 2.2), Vector3(rng.randf_range(-2.5, 2.5), rng.randf_range(-0.4, 0.6), rng.randf_range(-1.0, 1.0)), cm, Vector3(1.4, 0.8, 1.0), 12)
		clouds.append(c)

func _walls() -> void:
	U.solid(self, Vector3(1.0, 3.0, 20.0), Vector3(-34.0, 1.5, 0))
	U.solid(self, Vector3(1.0, 3.0, 20.0), Vector3(31.7, 1.5, 0))
	U.solid(self, Vector3(68.0, 3.0, 1.0), Vector3(-1.0, 1.5, 9.2))
	U.solid(self, Vector3(68.0, 3.0, 1.0), Vector3(-1.0, 1.5, -9.2))
	# invisible fence: the bale yard ends at the spinning hall line
	U.solid(self, Vector3(0.6, 3.0, 17.0), Vector3(14.0, 1.5, 0))

# v2.2: bale colour per fabric line (cotton -> denim -> silk -> cashmere)
func fabric_material() -> Material:
	if fabric <= 0:
		return U.cotton_mat()
	var f: Dictionary = Econ.FABRICS[clampi(fabric, 0, Econ.FABRICS.size() - 1)]
	var c := Color(String(f["bale"]))
	return U.tex_mat("bale_" + String(f["id"]), Color(1, 1, 1), U.noise_tex("bale_" + String(f["id"]), 0.09, c.darkened(0.12), c.lightened(0.12), 4), 1.6, 0.85 if String(f["id"]) != "silk" else 0.45)

var _fwrap: Dictionary = {}

func fabric_wrap() -> Material:
	if fabric <= 0:
		return U.wrap_mat()
	if _fwrap.has(fabric):
		return _fwrap[fabric]
	var f: Dictionary = Econ.FABRICS[clampi(fabric, 0, Econ.FABRICS.size() - 1)]
	var m := U.wrap_mat().duplicate() as StandardMaterial3D
	var c := Color(String(f["spool"]))
	m.albedo_color = Color(c.r, c.g, c.b, maxf(m.albedo_color.a, 0.35))
	_fwrap[fabric] = m
	return m

func spawn_bale(pos: Vector3, rot_y: float) -> Bale:
	var b := Bale.new()
	add_child(b)
	if fabric > 0 and b.core:
		b.core.material_override = fabric_material()
		b.wrap_mi.material_override = fabric_wrap()
	b.position = pos
	b.rotation.y = rot_y
	b.base_y = pos.y
	bales.append(b)
	return b

func remove_bale(b: Bale) -> void:
	bales.erase(b)
	if b.below and is_instance_valid(b.below):
		b.below.above = null
	if b.above and is_instance_valid(b.above):
		b.above.below = null
	b.queue_free()

func build_warehouse(level: int, stock_dict: Dictionary) -> void:
	warehouse = Warehouse.new()
	add_child(warehouse)
	warehouse.build(self, game, level, stock_dict, loc_id)
	_build_location_yard()
	_build_coffee_corner()

func update(delta: float, forklift: Node3D) -> void:
	_t += delta
	if warehouse != null and is_instance_valid(warehouse):
		warehouse.update(delta, forklift)
	if operator_arm:
		operator_arm.rotation.x = sin(_t * 3.0) * 0.25
	for i in clouds.size():
		clouds[i].position.x += sin(_t * 0.1 + i) * 0.004
	match truck_state:
		"parked":
			if truck_count() == 0:
				truck_timer += delta
				if truck_timer > 2.0:
					truck_state = "leaving"
					truck_timer = 0.0
					var tw := create_tween()
					tw.tween_property(truck, "position:z", truck_home.z + 26.0, 3.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					if game:
						game.toast("Truck empty - next load on the way!")
		"leaving":
			truck_timer += delta
			if truck_timer > 12.0 - 2.5 * truck_upg:
				var fp := forklift.global_position
				if absf(fp.x - truck_home.x) > 2.6 or fp.z < truck_home.z - 3.0:
					truck_state = "arriving"
					truck_timer = 0.0
					var tw2 := create_tween()
					tw2.tween_property(truck, "position:z", truck_home.z, 3.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		"arriving":
			truck_timer += delta
			if truck_timer > 3.3:
				truck_state = "parked"
				truck_timer = 0.0
				fill_truck()
				var extra := restock(2 * truck_upg)
				if game:
					game.truck_arrived(6, extra)
					game.sfx.play("chime")

func restock(n: int) -> int:
	var placed := 0
	for p in pallets:
		if placed >= n:
			break
		var busy := false
		for b in bales:
			if not b.carried and absf(b.position.x - p.x) < 0.6 and absf(b.position.z - p.z) < 0.6:
				busy = true
				break
		if not busy:
			var nb := spawn_bale(p + Vector3(0, 0.15, 0), 0.0)
			nb.scale = Vector3(0.01, 0.01, 0.01)
			var tw := nb.create_tween()
			tw.tween_property(nb, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			placed += 1
	return placed

func _weather() -> void:
	if theme != 3 and theme != 4:
		return
	var p := CPUParticles3D.new()
	p.amount = 260
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(26, 0.5, 12)
	p.position = Vector3(9, 11, 0)
	p.direction = Vector3(0.3, -1, 0.1)
	p.spread = 15.0
	p.gravity = Vector3(0, -0.6, 0)
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 1.8
	var m := SphereMesh.new()
	m.radius = 0.06 if theme == 3 else 0.05
	m.height = m.radius * (2.0 if theme == 3 else 0.8)
	m.radial_segments = 6
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ffffff") if theme == 3 else Color("ffb3d1")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	p.mesh = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)

func _build_location_yard() -> void:
	if loc_id == "outside":
		if loc_variant == "christmas":
			# Winter Christmas Mill: festive string lights, red/gold holiday banner & glowing trees
			for i in 9:
				var col := Color("ff3b30") if i % 3 == 0 else (Color("22c55e") if i % 3 == 1 else Color("ffd21a"))
				U.add_box(self, Vector3(0.45, 0.45, 0.45), Vector3(-12.0 + i * 3.0, 5.2, -8.4), U.mat(col, 0.2, 0.1, 2.2))
			U.add_box(self, Vector3(14.0, 0.35, 0.25), Vector3(1.0, 5.6, -8.4), U.mat(Color("dc2626"), 0.3, 0.1, 1.1))
			for px in [-14.0, 14.5]:
				U.add_box(self, Vector3(0.5, 1.4, 0.5), Vector3(px, 0.7, 9.5), U.mat(Color("78350f"), 0.8))
				U.add_box(self, Vector3(2.2, 2.6, 2.2), Vector3(px, 2.5, 9.5), U.mat(Color("15803d"), 0.7))
				U.add_box(self, Vector3(0.45, 0.45, 0.45), Vector3(px, 4.0, 9.5), U.mat(Color("ffd21a"), 0.2, 0.2, 2.2))
		else:
			# Rainy Outside Yard: rain streaks + moody yard floodlights
			var rmat := U.mat(Color(0.72, 0.86, 1.0, 0.55), 0.2)
			for i in 55:
				var drop := U.add_box(self, Vector3(0.03, 0.85, 0.03), Vector3(randf_range(-28.0, 14.0), randf_range(1.0, 14.0), randf_range(-10.0, 12.0)), rmat)
				rain_nodes.append(drop)
			for lx in [-8.0, 4.0]:
				U.add_box(self, Vector3(0.25, 6.0, 0.25), Vector3(lx, 3.0, 11.2), U.mat(Color("475569"), 0.5, 0.5))
				U.add_box(self, Vector3(1.4, 0.35, 0.5), Vector3(lx, 6.0, 11.0), U.mat(Color("bae6fd"), 0.1, 0.1, 2.0))
	elif loc_id == "port":
		# Coastal water dock edge + port crane containers on south/west
		var water_col := Color("0f3b66") if loc_variant == "night" else Color("1668a8")
		U.add_box(self, Vector3(80.0, 0.15, 22.0), Vector3(-10.0, -0.35, 22.0), U.mat(water_col, 0.2, 0.35))
		U.add_box(self, Vector3(5.8, 2.6, 2.5), Vector3(11.5, 1.3, 9.5), U.mat(Color("1f6fb2"), 0.45, 0.3))
		U.add_box(self, Vector3(5.8, 2.6, 2.5), Vector3(11.5, 3.9, 9.5), U.mat(Color("d97706"), 0.45, 0.3))
		if loc_variant == "night":
			# Glowing night port crane gantry beacons
			for bx in [-4.0, 8.0, 14.0]:
				U.add_box(self, Vector3(0.6, 0.6, 0.6), Vector3(bx, 6.5, 10.5), U.mat(Color("38bdf8"), 0.1, 0.1, 2.4))
		else:
			# Sunset port orange gantry beam
			U.add_box(self, Vector3(16.0, 0.45, 0.5), Vector3(6.0, 6.4, 10.5), U.mat(Color("f97316"), 0.4, 0.3, 0.6))
	elif loc_id == "fionorte":
		# Rival mill crimson neon trim + floodlight towers on factory facade
		U.add_box(self, Vector3(18.0, 0.32, 0.32), Vector3(2.0, 4.9, -8.5), U.mat(Color("ff3b30"), 0.2, 0.1, 2.0))
		U.add_box(self, Vector3(18.0, 0.18, 0.18), Vector3(2.0, 3.8, -8.5), U.mat(Color("facc15"), 0.2, 0.1, 1.5))
	elif loc_variant == "carding":
		# Carding & Blowroom Hall: steel overhead suction ducts & cyan LED strip
		U.add_box(self, Vector3(22.0, 0.55, 0.75), Vector3(2.0, 5.8, -8.3), U.mat(Color("94a3b8"), 0.3, 0.75))
		U.add_box(self, Vector3(20.0, 0.22, 0.22), Vector3(2.0, 5.1, -8.4), U.mat(Color("38bdf8"), 0.15, 0.1, 2.0))
	elif loc_variant == "spinning":
		# Ring Spinning Hall: colorful yarn cone display rack & warm purple/gold accent
		U.add_box(self, Vector3(18.0, 0.26, 0.26), Vector3(2.0, 5.0, -8.4), U.mat(Color("c084fc"), 0.2, 0.1, 1.8))
		var cone_cols := [Color("ec4899"), Color("f59e0b"), Color("06b6d4"), Color("22c55e"), Color("a855f7")]
		for i in 5:
			U.add_box(self, Vector3(0.55, 1.15, 0.55), Vector3(9.0 + i * 1.1, 0.65, 9.8), U.mat(cone_cols[i], 0.45, 0.1, 0.3))

func set_blackout(on: bool) -> void:
	if sun != null and is_instance_valid(sun):
		sun.light_energy = 0.18 if on else _sun_base_energy

func near_coffee(p: Vector3) -> bool:
	return Vector2(p.x - COFFEE_POS.x, p.z - COFFEE_POS.z).length() < 3.8

func _build_coffee_corner() -> void:
	var n := Node3D.new()
	n.position = COFFEE_POS
	add_child(n)
	# Base floor pad (warm terracotta break corner / port cafe deck)
	var pad_col := Color("b45309") if loc_id == "fabrica" else (Color("1e3a5f") if loc_id == "port" else Color("334155"))
	U.add_box(n, Vector3(2.8, 0.08, 2.2), Vector3(0, 0.04, 0), U.mat(pad_col, 0.8))
	# Red & chrome industrial espresso vending machine
	U.add_box(n, Vector3(1.15, 2.05, 0.85), Vector3(0, 1.05, -0.35), U.mat(Color("b91c1c"), 0.35, 0.25))
	U.add_box(n, Vector3(0.95, 0.65, 0.12), Vector3(0, 1.38, 0.09), U.mat(Color("e2e8f0"), 0.2, 0.75))
	# Glowing coffee display panel
	U.add_box(n, Vector3(0.82, 0.34, 0.08), Vector3(0, 1.78, 0.10), U.mat(Color("f59e0b"), 0.2, 0.1, 1.4))
	# Small espresso cup & saucer on counter
	U.add_box(n, Vector3(0.16, 0.14, 0.16), Vector3(0.0, 1.12, 0.16), U.mat(Color("ffffff"), 0.25))
	# Cafe sign
	var lb := Label3D.new()
	lb.text = "PORT CAFE" if loc_id == "port" else ("FIONORTE CAFE" if loc_id == "fionorte" else "CAFE · BICA")
	lb.font_size = 40
	lb.outline_size = 10
	lb.modulate = Color("ffd21a")
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.position = Vector3(0, 2.55, 0)
	n.add_child(lb)
	# Animated rising steam puffs
	var smat := U.mat(Color(1.0, 0.98, 0.94, 0.65), 0.9)
	for i in 3:
		var puff := U.add_box(n, Vector3(0.16, 0.16, 0.16), Vector3(-0.15 + i * 0.15, 1.95 + i * 0.25, 0.15), smat)
		coffee_steam.append(puff)
