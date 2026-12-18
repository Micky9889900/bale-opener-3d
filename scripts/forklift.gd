class_name Forklift
extends CharacterBody3D

const MAX_SPEED := 6.6
const TURN_RATE := 3.8
const FORK_MAX := 2.2
const LIFT_SPEED := 1.9
const FORK_Z := -1.56

var game: Node
var move_input := Vector2.ZERO
var lift_input := 0.0
var speed := 0.0
var turn_vel := 0.0
var fork_h := 0.0
var carried: Bale = null
var last_released: Bale = null
var cool := 0.0
var enabled := true
var mast: Node3D
var inner_mast: Node3D
var carriage: Node3D
var wheels: Array[MeshInstance3D] = []
var beacon_mat: StandardMaterial3D
var _beep_t := 0.0
var _t := 0.0
var tilt := 0.0
var body_col := Color("f8b814")
var accent_col := Color("2d3138")
var vest_col := Color("ff7a1a")
var hat_col := Color("ffd21a")
var metal_skin := false
var finish := ""                 # v2.2 garage finish: gold / neon / rust / chrome / race
var glow_col := Color(0, 0, 0, 0)
var rush_mult := 1.0             # v2.2 Mill Rush speed bonus
var speed_mult := 1.0
var lift_mult := 1.0
var fork_bonus := 0.0
var boost := 1.0
var broken := 0.0
var player := 0
var sounds := true
var smoke: CPUParticles3D

func _finish_details() -> void:
	match finish:
		"race":
			var wh := U.mat(Color("ffffff"), 0.35)
			for sx in [-0.17, 0.17]:
				U.add_box(self, Vector3(0.14, 0.02, 1.72), Vector3(sx, 0.785, 0.15), wh, 0.0)
			for sx2 in [-0.565, 0.565]:
				U.add_box(self, Vector3(0.02, 0.07, 1.6), Vector3(sx2, 0.6, 0.15), wh, 0.0)
				U.add_box(self, Vector3(0.02, 0.2, 0.26), Vector3(sx2, 0.5, 0.3), U.mat(Color("ffffff"), 0.4), 0.02)
			U.add_box(self, Vector3(0.9, 0.05, 0.16), Vector3(0, 1.05, 1.24), U.mat(Color("1c1c1c"), 0.4), 0.01)
		"rust":
			var rs := [U.mat(Color("6b3518"), 1.0), U.mat(Color("c27a3a"), 1.0), U.mat(Color("4d4640"), 1.0)]
			var spots := [Vector3(-0.565, 0.6, -0.3), Vector3(0.565, 0.45, 0.5), Vector3(-0.565, 0.42, 0.7), Vector3(0.565, 0.66, -0.4), Vector3(0.2, 0.785, -0.2), Vector3(-0.25, 0.785, 0.6)]
			for i in spots.size():
				var sp: Vector3 = spots[i]
				var sz := Vector3(0.02, 0.16 + 0.05 * (i % 3), 0.22 + 0.06 * (i % 2)) if absf(sp.x) > 0.5 else Vector3(0.24, 0.02, 0.18)
				U.add_box(self, sz, sp, rs[i % 3], 0.0)
		"neon":
			var gm := U.mat(glow_col, 0.3, 0.0, 3.2)
			for sx in [-0.575, 0.575]:
				U.add_box(self, Vector3(0.025, 0.05, 1.72), Vector3(sx, 0.3, 0.15), gm, 0.0)
				U.add_box(self, Vector3(0.025, 0.04, 1.5), Vector3(sx, 0.74, 0.15), gm, 0.0)
			U.add_box(self, Vector3(1.12, 0.03, 0.03), Vector3(0, 2.12, -0.62), gm, 0.0)
			U.add_box(self, Vector3(1.12, 0.03, 0.03), Vector3(0, 2.12, 0.84), gm, 0.0)
			var ul := OmniLight3D.new()
			ul.light_color = glow_col
			ul.light_energy = 1.6
			ul.omni_range = 2.6
			ul.position = Vector3(0, 0.15, 0.15)
			add_child(ul)
		"chrome":
			var gold := U.mat(Color("e8b923"), 0.2, 0.9)
			for sx in [-0.565, 0.565]:
				U.add_box(self, Vector3(0.025, 0.04, 1.7), Vector3(sx, 0.66, 0.15), gold, 0.0)
			U.add_box(self, Vector3(0.3, 0.12, 0.03), Vector3(0, 0.62, 1.275), gold, 0.01)
			U.add_sphere(self, 0.05, Vector3(0, 2.15, 0.11), gold)
		"gold":
			var sh := U.mat(Color("fff2b0"), 0.15, 0.9, 0.6)
			for sx in [-0.565, 0.565]:
				U.add_box(self, Vector3(0.02, 0.05, 1.6), Vector3(sx, 0.62, 0.15), sh, 0.0)
			# little crown on the canopy
			var crown := U.mat(Color("ffd21a"), 0.2, 0.9, 0.4)
			U.add_cyl(self, 0.16, 0.08, Vector3(0, 2.17, 0.11), crown, Vector3.ZERO, -1.0, 10)
			for k in 5:
				var a := k * TAU / 5.0
				U.add_cyl(self, 0.035, 0.12, Vector3(cos(a) * 0.13, 2.26, 0.11 + sin(a) * 0.13), crown, Vector3.ZERO, 0.0, 6)

func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.2, 1.2, 2.05)
	cs.shape = bs
	cs.position = Vector3(0, 0.65, 0.22)
	add_child(cs)
	_build()

func _build() -> void:
	var yellow := U.mat(body_col, 0.25 if metal_skin else 0.42, 0.75 if metal_skin else 0.05)
	var dark := U.mat(accent_col, 0.55, 0.3)
	if finish == "rust":
		yellow = U.mat(body_col, 0.95, 0.15)
		dark = U.mat(accent_col, 0.9, 0.2)
	elif finish == "chrome" or finish == "gold":
		dark = U.mat(accent_col, 0.22, 0.85)
	var black := U.mat(Color("1b1c1f"), 0.85)
	var steel := U.mat(Color("aab0b8"), 0.4, 0.35)
	var fork_m := U.mat(Color("3a3e45"), 0.5, 0.5)
	U.add_box(self, Vector3(1.12, 0.52, 1.75), Vector3(0, 0.52, 0.15), yellow, 0.16)
	U.add_box(self, Vector3(1.18, 0.66, 0.46), Vector3(0, 0.62, 1.04), dark, 0.18)
	U.add_box(self, Vector3(1.0, 0.24, 0.85), Vector3(0, 0.86, 0.55), yellow, 0.11)
	U.add_box(self, Vector3(1.14, 0.08, 0.3), Vector3(0, 0.3, -0.62), U.mat(Color("ffd84a"), 0.4), 0.03)
	U.add_box(self, Vector3(0.5, 0.12, 0.45), Vector3(0, 0.84, 0.02), black, 0.05)
	U.add_box(self, Vector3(0.5, 0.48, 0.12), Vector3(0, 1.08, 0.27), black, 0.05)
	U.add_cyl(self, 0.035, 0.45, Vector3(0, 0.98, -0.38), dark, Vector3(-0.5, 0, 0))
	U.add_cyl(self, 0.16, 0.04, Vector3(0, 1.18, -0.3), black, Vector3(-1.0, 0, 0))
	_finish_details()
	var vest := U.mat(vest_col, 0.7)
	U.add_box(self, Vector3(0.42, 0.46, 0.3), Vector3(0, 1.14, 0.04), vest, 0.13)
	U.add_box(self, Vector3(0.44, 0.06, 0.31), Vector3(0, 1.08, 0.04), U.mat(Color("e8f0f0"), 0.3, 0.0, 0.4), 0.02)
	U.add_sphere(self, 0.15, Vector3(0, 1.49, 0.0), U.mat(Color("e7b088"), 0.8))
	U.add_sphere(self, 0.17, Vector3(0, 1.57, 0.0), U.mat(hat_col, 0.35), Vector3(1.0, 0.62, 1.0))
	U.add_cyl(self, 0.2, 0.02, Vector3(0, 1.55, -0.02), U.mat(hat_col, 0.35))
	for px in [-0.5, 0.5]:
		for pz in [-0.55, 0.78]:
			U.add_box(self, Vector3(0.07, 1.3, 0.07), Vector3(px, 1.42, pz), dark, 0.02)
	U.add_box(self, Vector3(1.1, 0.07, 1.45), Vector3(0, 2.08, 0.11), dark, 0.03)
	for gx in [-0.27, 0.0, 0.27]:
		U.add_box(self, Vector3(0.05, 0.05, 1.32), Vector3(gx, 2.13, 0.11), dark, 0.0)
	beacon_mat = U.mat(Color("ff8a00"), 0.3, 0.0, 3.0).duplicate()
	U.add_cyl(self, 0.03, 0.08, Vector3(0, 2.15, 0.62), dark)
	U.add_cyl(self, 0.085, 0.13, Vector3(0, 2.24, 0.62), beacon_mat)
	var lamp := U.mat(Color("fff4c0"), 0.2, 0.0, 2.5)
	for lx in [-0.42, 0.42]:
		U.add_box(self, Vector3(0.13, 0.1, 0.06), Vector3(lx, 2.0, -0.62), lamp, 0.02)
		U.add_box(self, Vector3(0.1, 0.08, 0.04), Vector3(lx, 0.7, 1.28), U.mat(Color("ff3020"), 0.3, 0.0, 1.5), 0.02)
	var hub := U.mat(Color("d9dde3"), 0.4, 0.0)
	for wx in [-0.57, 0.57]:
		wheels.append(U.add_cyl(self, 0.34, 0.27, Vector3(wx, 0.34, -0.5), black, Vector3(0, 0, PI / 2), -1.0, 22))
		U.add_cyl(self, 0.16, 0.28, Vector3(wx, 0.34, -0.5), hub, Vector3(0, 0, PI / 2))
		wheels.append(U.add_cyl(self, 0.27, 0.23, Vector3(wx, 0.27, 0.85), black, Vector3(0, 0, PI / 2), -1.0, 22))
		U.add_cyl(self, 0.12, 0.24, Vector3(wx, 0.27, 0.85), hub, Vector3(0, 0, PI / 2))
	mast = Node3D.new()
	mast.position = Vector3(0, 0.12, -0.88)
	add_child(mast)
	for mx in [-0.34, 0.34]:
		U.add_box(mast, Vector3(0.1, 2.1, 0.13), Vector3(mx, 1.05, 0), dark, 0.025)
	U.add_box(mast, Vector3(0.78, 0.1, 0.1), Vector3(0, 2.06, 0), dark, 0.02)
	U.add_box(mast, Vector3(0.78, 0.12, 0.1), Vector3(0, 0.2, 0), dark, 0.02)
	U.add_cyl(mast, 0.05, 1.7, Vector3(0, 0.95, 0.07), steel)
	inner_mast = Node3D.new()
	mast.add_child(inner_mast)
	for mx in [-0.25, 0.25]:
		U.add_box(inner_mast, Vector3(0.08, 1.95, 0.08), Vector3(mx, 1.0, -0.07), steel, 0.02)
	U.add_box(inner_mast, Vector3(0.58, 0.08, 0.08), Vector3(0, 1.96, -0.07), steel, 0.02)
	carriage = Node3D.new()
	mast.add_child(carriage)
	U.add_box(carriage, Vector3(0.84, 0.5, 0.07), Vector3(0, 0.32, -0.12), fork_m, 0.03)
	U.add_box(carriage, Vector3(0.84, 0.06, 0.06), Vector3(0, 0.58, -0.12), U.mat(body_col, 0.4), 0.02)
	smoke = CPUParticles3D.new()
	smoke.emitting = false
	smoke.amount = 24
	smoke.lifetime = 1.4
	smoke.position = Vector3(0.3, 1.2, 0.9)
	smoke.direction = Vector3(0, 1, 0)
	smoke.spread = 25.0
	smoke.gravity = Vector3(0, 0.6, 0)
	smoke.initial_velocity_min = 0.5
	smoke.initial_velocity_max = 1.0
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.4
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	sm.radial_segments = 6
	sm.rings = 3
	var smm := StandardMaterial3D.new()
	smm.albedo_color = Color(0.25, 0.25, 0.27, 0.8)
	smm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smm
	smoke.mesh = sm
	add_child(smoke)
	for fx in [-0.27, 0.27]:
		U.add_box(carriage, Vector3(0.13, 0.05, 1.18), Vector3(fx, 0.03, -0.72), fork_m, 0.018)
		U.add_box(carriage, Vector3(0.13, 0.48, 0.05), Vector3(fx, 0.26, -0.15), fork_m, 0.018)

func break_down(sec: float) -> void:
	broken = sec
	smoke.emitting = true
	speed = 0.0

func fork_world() -> Vector3:
	var p := global_transform * Vector3(0, 0, FORK_Z)
	p.y = fork_h
	return p

func _physics_process(delta: float) -> void:
	_t += delta
	cool = maxf(0.0, cool - delta)
	var dir := Vector3.ZERO
	if broken > 0.0:
		broken -= delta
		smoke.emitting = broken > 0.0
	if enabled and game and broken <= 0.0:
		dir = game.cam_dir(move_input, self)
	var mag := minf(dir.length(), 1.0)
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var target := 0.0
	var turn := 0.0
	if mag > 0.12:
		var nd := dir.normalized()
		var ang := fwd.signed_angle_to(nd, Vector3.UP)
		var rev := false
		if absf(ang) > deg_to_rad(115.0) and speed < 0.8:
			rev = true
		elif absf(ang) > deg_to_rad(155.0):
			rev = true
		var want := ang
		if rev:
			want = wrapf(ang + PI, -PI, PI)
		turn = clampf(want * 4.0, -TURN_RATE, TURN_RATE)
		var f := clampf(1.0 - absf(want) / 1.7, 0.18, 1.0)
		var mx := MAX_SPEED * speed_mult * boost * rush_mult
		if carried and fork_h > 1.0:
			mx *= 0.6
		target = mx * mag * f * (-0.7 if rev else 1.0)
	var acc := 11.0
	if absf(target) > absf(speed) and (signf(target) == signf(speed) or absf(speed) < 0.05):
		acc = 13.0
	speed = move_toward(speed, target, acc * delta)
	var steer_k := clampf(absf(speed) / 1.2 + 0.35, 0.0, 1.0)
	turn_vel = lerpf(turn_vel, turn * steer_k, 1.0 - exp(-10.0 * delta))
	rotate_y(turn_vel * delta)
	velocity = fwd * speed
	move_and_slide()
	var real := get_real_velocity().dot(fwd)
	if absf(real) < absf(speed) - 0.2:
		speed = lerpf(speed, real, 0.3)
	position.y = 0.0
	# lift
	var minh := 0.0
	if carried and game:
		minh = game.support_height(fork_world(), self)
	if enabled:
		fork_h += lift_input * LIFT_SPEED * lift_mult * delta
	if carried and lift_input < 0.0 and fork_h <= minh + 0.001 and cool <= 0.0 and game:
		fork_h = minh
		game.release_bale(self)
		cool = 0.15
	fork_h = clampf(fork_h, minh, FORK_MAX + fork_bonus)
	if not carried and game:
		if last_released and is_instance_valid(last_released):
			var lp := last_released.global_position
			var fp := fork_world()
			if Vector2(lp.x - fp.x, lp.z - fp.z).length() > 0.95 or absf(fork_h - last_released.base_y) > 0.4:
				last_released = null
		if cool <= 0.0:
			game.try_pickup(self)
	if carried and fork_h > 1.25 and absf(speed) > 2.4 and absf(turn_vel) > 1.5 and game:
		game.drop_accident(self)
	# visuals
	var tt := 0.0
	if carried:
		tt = 0.09
	elif lift_input < 0.0 and fork_h < 0.3:
		tt = -0.03
	tilt = lerpf(tilt, tt, 1.0 - exp(-5.0 * delta))
	mast.rotation.x = tilt
	carriage.position.y = fork_h - 0.1
	inner_mast.position.y = maxf(0.0, fork_h - 0.95) * 0.95
	for w in wheels:
		w.rotate_object_local(Vector3.UP, -speed * delta / 0.3)
	beacon_mat.emission_energy_multiplier = 5.0 if fmod(_t, 0.7) < 0.35 else 0.5
	if game and game.sfx and sounds:
		var sfx: Sfx = game.sfx
		sfx.set_loop(sfx.engine, enabled and game.playing(), 0.75 + absf(speed) / (MAX_SPEED * speed_mult) * 0.9)
		sfx.set_loop(sfx.hydro, enabled and absf(lift_input) > 0.0 and fork_h > 0.001 and fork_h < FORK_MAX + fork_bonus - 0.001 and game.playing(), 1.0 + fork_h * 0.15)
		if speed < -0.3:
			_beep_t -= delta
			if _beep_t <= 0.0:
				_beep_t = 0.55
				sfx.play("beep", 1.0, -6.0)
		else:
			_beep_t = 0.0
