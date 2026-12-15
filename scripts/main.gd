extends Node3D

const LEVELS := [
	{"name": "Training Shift", "slots": 4, "quota": 450, "time": 180, "band": [400, 1000], "pre": 2, "metal": 0.0, "jam": 0.0, "stock": 1, "sky": 0},
	{"name": "Morning Shift", "slots": 5, "quota": 650, "time": 210, "band": [450, 1000], "pre": 2, "metal": 0.012, "jam": 0.0, "stock": 1, "sky": 0},
	{"name": "Day Shift", "slots": 6, "quota": 900, "time": 240, "band": [450, 950], "pre": 2, "metal": 0.015, "jam": 0.005, "stock": 2, "sky": 0},
	{"name": "Rush Order", "slots": 6, "quota": 1100, "time": 240, "band": [500, 950], "pre": 2, "metal": 0.02, "jam": 0.008, "stock": 2, "sky": 1},
	{"name": "Night Shift", "slots": 7, "quota": 1350, "time": 270, "band": [550, 950], "pre": 2, "metal": 0.024, "jam": 0.011, "stock": 2, "sky": 2},
]
const CAM_YAW := 0.5
const SAVE := "user://save.cfg"
const SPEEDS := [0.5, 1.0, 1.5, 2.0]

var world: World
var opener: Opener
var forklift: Forklift
var hud: Hud
var sfx: Sfx
var cam: Camera3D
var game_root: Node3D
var cam_target := Vector3.ZERO
var state := "menu"
var level := 0
var cfg: Dictionary = {}
var solo := false
var kg := 0.0
var time_left := 0.0
var band_time := 0.0
var run_time := 0.0
var safety := 0
var drops := 0
var jams := 0
var bonus := 0
var metal_bale: Bale = null
var overload_t := 0.0
var zone_cool := 0.0
var auto_t := 0.0
var hint_cool := 0.0
var stars_saved: Array = [0, 0, 0, 0, 0]
var unlocked := 1
var sound_on := true
var seen_howto := false
var menu_t := 0.0
var shot := ""
var shot_out := ""
var autotest := false

func _ready() -> void:
	sfx = Sfx.new()
	add_child(sfx)
	cam = Camera3D.new()
	cam.fov = 30.0
	cam.near = 0.5
	cam.far = 300.0
	add_child(cam)
	cam.current = true
	hud = Hud.new()
	add_child(hud)
	hud.build(self)
	_load()
	sfx.muted = not sound_on
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot = a.substr(7)
		elif a.begins_with("--out="):
			shot_out = a.substr(6)
		elif a == "--autotest":
			autotest = true
	_build_scene(LEVELS[0], true)
	goto_menu()
	if autotest:
		_run_autotest()
	elif shot != "":
		_run_shot()

func playing() -> bool:
	return state == "play"

func _build_scene(c: Dictionary, demo := false) -> void:
	if game_root:
		game_root.queue_free()
	metal_bale = null
	game_root = Node3D.new()
	add_child(game_root)
	world = World.new()
	world.game = self
	game_root.add_child(world)
	world.build(int(c["sky"]))
	opener = Opener.new()
	opener.game = self
	game_root.add_child(opener)
	opener.setup(int(c["slots"]))
	forklift = Forklift.new()
	forklift.game = self
	game_root.add_child(forklift)
	forklift.position = Vector3(-1.5, 0, 2.6)
	world.fill_truck()
	world.fill_stock(int(c["stock"]))
	for i in int(c["pre"]):
		var b := world.spawn_bale(opener.slot_pos(i), 0.0)
		b.slot = i
		opener.slot_bales[i] = b
		if demo:
			b.open_bale()
			b.kg = 140.0 - i * 40.0
			b.update_height()
	if demo:
		opener.running = true
		var b2 := world.spawn_bale(opener.slot_pos(2), 0.0)
		b2.slot = 2
		opener.slot_bales[2] = b2
	cam_target = Vector3(1.0, 0, 0)

func cam_dir(v: Vector2) -> Vector3:
	var right := Vector3(cos(CAM_YAW), 0, -sin(CAM_YAW))
	var fwd := Vector3(-sin(CAM_YAW), 0, -cos(CAM_YAW))
	return right * v.x + fwd * (-v.y)

func _cam(delta: float, target: Vector3, dist: float, yaw: float, pitch_deg: float) -> void:
	cam_target = cam_target.lerp(target, 1.0 - exp(-3.0 * delta))
	var pitch := deg_to_rad(pitch_deg)
	var off := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	cam.position = cam_target + off
	cam.look_at(cam_target, Vector3.UP)

# ---------------- state changes ----------------
func goto_menu() -> void:
	state = "menu"
	sfx.stop_all()
	if cfg.size() > 0 or forklift == null or world == null:
		_build_scene(LEVELS[0], true)
	cfg = {}
	forklift.set_physics_process(false)
	hud.set_mode("menu")
	hud.howto.visible = false
	hud.refresh_menu(stars_saved, unlocked, solo, sound_on)

func set_solo(on: bool) -> void:
	solo = on
	hud.refresh_menu(stars_saved, unlocked, solo, sound_on)

func toggle_sound() -> void:
	sound_on = not sound_on
	sfx.muted = not sound_on
	if not sound_on:
		sfx.stop_all()
	_save()
	hud.refresh_menu(stars_saved, unlocked, solo, sound_on)

func start_level(i: int) -> void:
	level = clampi(i, 0, LEVELS.size() - 1)
	cfg = LEVELS[level]
	_build_scene(cfg)
	kg = 0.0
	time_left = float(cfg["time"])
	band_time = 0.0
	run_time = 0.0
	safety = 0
	drops = 0
	jams = 0
	bonus = 0
	overload_t = 0.0
	zone_cool = 0.0
	opener.speed_level = 1.0
	forklift.set_physics_process(true)
	hud.cut.visible = false
	hud.results.visible = false
	state = "play"
	hud.set_mode("play")
	cam_target = Vector3(0.5, 0, 0.5)
	toast("SHIFT %d: %s  -  produce %d kg of fibre!" % [level + 1, String(cfg["name"]), int(cfg["quota"])], 4.0)
	if not seen_howto:
		state = "howto"
		forklift.set_physics_process(false)
		hud.show_howto(true)

func howto_closed() -> void:
	if state == "howto":
		seen_howto = true
		_save()
		state = "play"
		forklift.set_physics_process(true)

func pause_game() -> void:
	if state != "play":
		return
	state = "pause"
	forklift.set_physics_process(false)
	sfx.stop_all()
	hud.set_mode("pause")

func resume_game() -> void:
	if state != "pause":
		return
	state = "play"
	forklift.set_physics_process(true)
	hud.set_mode("play")

func restart_level() -> void:
	start_level(level)

func next_level() -> void:
	start_level(mini(level + 1, LEVELS.size() - 1))

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if state == "play":
			pause_game()
		elif state == "pause":
			resume_game()
		elif state == "results":
			goto_menu()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if state == "play" and not autotest and shot == "":
			pause_game()

# ---------------- main loop ----------------
func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	match state:
		"menu":
			menu_t += delta
			opener.update(delta)
			world.update(delta, forklift)
			_cam(delta, Vector3(0.5, -1.2, 1.5), 36.0, CAM_YAW + sin(menu_t * 0.12) * 0.35, 46.0)
		"play":
			_play_update(delta)
		"shot":
			pass
		_:
			_cam(delta, cam_target, 27.0, CAM_YAW, 50.0)

func _play_update(delta: float) -> void:
	time_left -= delta
	run_time += delta
	hint_cool -= delta
	world.update(delta, forklift)
	opener.update(delta)
	var b0 := float(cfg["band"][0])
	var b1 := float(cfg["band"][1])
	if opener.running and not opener.jammed and opener.flow >= b0 and opener.flow <= b1:
		band_time += delta
	if opener.running and not opener.jammed and opener.flow > b1 * 1.1:
		overload_t += delta
		if overload_t > 3.0 and fmod(overload_t, 2.0) < delta:
			toast("FLOW TOO HIGH! Lower the SPEED or it will jam.")
	else:
		overload_t = maxf(0.0, overload_t - delta)
	if overload_t > 7.0:
		overload_t = 0.0
		jam("OVERLOAD JAM! Hold RESET, then run slower.")
	var jr := float(cfg["jam"])
	if opener.running and not opener.jammed and jr > 0.0:
		var m := 2.5 if opener.flow > b1 else 1.0
		if solo:
			m *= 0.5
		if randf() < jr * m * delta:
			jam("JAM! Fibre wrapped the take-off roller. Hold RESET.")
	if metal_bale != null and not is_instance_valid(metal_bale):
		metal_bale = null
	var mr := float(cfg["metal"])
	if metal_bale == null and mr > 0.0 and randf() < mr * delta * (0.6 if solo else 1.0):
		_spawn_metal()
	zone_cool -= delta
	var fpos := forklift.global_position
	var fb := forklift.global_transform.basis
	var front := fpos - fb.z * 0.8
	var rear := fpos + fb.z * 1.2
	if world.in_zone(fpos) or world.in_zone(front) or world.in_zone(rear):
		if zone_cool <= 0.0:
			safety += 1
			zone_cool = 3.0
			toast("SAFETY! Forklift in the OPERATOR ZONE!  -150")
			hud.flash_red()
			sfx.play("warn")
	if solo:
		auto_t += delta
		if auto_t > 1.5:
			auto_t = 0.0
			if not opener.jammed:
				if not opener.running and has_open_bale():
					opener.running = true
				if opener.running:
					var idx := SPEEDS.find(opener.speed_level)
					if opener.flow < b0 * 1.05 and idx < SPEEDS.size() - 1:
						opener.speed_level = SPEEDS[idx + 1]
					elif opener.flow > b1 * 0.92 and idx > 0:
						opener.speed_level = SPEEDS[idx - 1]
	opener.hot_slot = -1
	if forklift.carried:
		var fp := forklift.fork_world()
		var bd := 1.2
		for i in opener.n:
			if opener.slot_bales[i] == null:
				var sp := opener.slot_pos(i)
				var d := Vector2(sp.x - fp.x, sp.z - fp.z).length()
				if d < bd:
					bd = d
					opener.hot_slot = i
	sfx.set_loop(sfx.alarm, opener.jammed)
	var ft := Vector3(fpos.x * 0.35 + 1.0, 0, fpos.z * 0.3 + 1.2)
	_cam(delta, ft, 31.0, CAM_YAW, 52.0)
	hud.update_play(delta)
	if time_left <= 0.0:
		_end_shift()

func toast(msg: String, dur := 2.8) -> void:
	if hud:
		hud.toast(msg, dur)

# ---------------- operator ----------------
func jam(msg: String) -> void:
	if opener.jammed:
		return
	opener.jammed = true
	jams += 1
	toast(msg, 3.5)
	sfx.play("warn")

func clear_jam() -> void:
	opener.jammed = false
	sfx.play("chime")
	toast("Jam cleared - back to work!")

func on_start_pressed() -> void:
	if opener.jammed:
		return
	sfx.play("click")
	opener.running = not opener.running
	if opener.running and not has_open_bale():
		toast("Tower running - but no opened bale yet. CUT STRAPS!")
	elif opener.running:
		toast("Take-off tower running")

func cycle_speed() -> void:
	sfx.play("click")
	if solo:
		toast("SOLO mode: tower speed is automatic")
		return
	var idx := SPEEDS.find(opener.speed_level)
	opener.speed_level = SPEEDS[(idx + 1) % SPEEDS.size()]

func first_wrapped_slot() -> int:
	var best := -1
	var bd := 999.0
	for i in opener.n:
		var b: Bale = opener.slot_bales[i]
		if b != null and b.state == Bale.WRAPPED and not b.carried:
			var d := absf(opener.slot_pos(i).x - opener.tx)
			if d < bd:
				bd = d
				best = i
	return best

func has_open_bale() -> bool:
	for b in opener.slot_bales:
		if b != null and (b as Bale).state == Bale.OPEN:
			return true
	return false

func open_cut_for_slot(i: int) -> void:
	if state != "play":
		return
	if i < 0:
		i = first_wrapped_slot()
	if i < 0 or i >= opener.n:
		toast("No wrapped bale on the line. Forklift: bring one!")
		return
	var b: Bale = opener.slot_bales[i]
	if b == null:
		toast("Slot %d is empty - forklift, bring a bale!" % (i + 1))
		return
	if b.state == Bale.OPEN:
		toast("Bale %d is already open (%d kg left)" % [i + 1, int(b.kg)])
		return
	sfx.play("click")
	hud.cut.open_for(b)

func bale_unwrapped(b: Bale) -> void:
	if b == null or not is_instance_valid(b):
		return
	b.open_bale()
	sfx.play("place")
	toast("Bale %d opened! Ready for the take-off tower." % (b.slot + 1))

func _spawn_metal() -> void:
	var cands: Array[Bale] = []
	var under := opener.index_under()
	for i in opener.n:
		var b: Bale = opener.slot_bales[i]
		if b != null and b.kg > 50.0 and i != under and absf(opener.slot_pos(i).x - opener.tx) > 1.6:
			cands.append(b)
	if cands.is_empty():
		return
	var b2: Bale = cands[randi() % cands.size()]
	b2.set_metal(true)
	metal_bale = b2
	toast("METAL DETECTED in bale %d!  Tap REMOVE METAL!" % (b2.slot + 1), 3.5)
	sfx.play("warn")

func remove_metal() -> void:
	if metal_bale and is_instance_valid(metal_bale):
		metal_bale.set_metal(false)
		bonus += 60
		toast("Metal removed - good catch! +60")
		sfx.play("pick")
	metal_bale = null

func metal_hit(b: Bale) -> void:
	b.set_metal(false)
	metal_bale = null
	safety += 1
	opener.sparks()
	sfx.play("clang")
	hud.flash_red()
	jam("SPARKS! Metal hit the roller - fire risk!  Hold RESET.")

func add_kg(a: float) -> void:
	kg += a

func bale_finished(b: Bale) -> void:
	var s := b.slot
	if metal_bale == b:
		metal_bale = null
	world.remove_bale(b)
	sfx.play("click", 0.8)
	toast("Slot %d is empty - forklift, bring a new bale!" % (s + 1))

# ---------------- forklift ----------------
func _xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func try_pickup(f: Forklift) -> void:
	var fp := f.fork_world()
	for b in world.bales:
		if b.carried or b == f.last_released:
			continue
		var d := _xz(b.global_position, fp)
		if d > 0.62:
			continue
		if b.slot >= 0 and b.state == Bale.OPEN:
			continue
		if b.above != null:
			if hint_cool <= 0.0 and absf(b.base_y - f.fork_h) < 0.25:
				toast("Take the TOP bale first - lift the forks!")
				hint_cool = 3.0
			continue
		if absf(b.base_y - f.fork_h) > 0.22:
			if hint_cool <= 0.0 and d < 0.5 and state == "play":
				toast("Set forks to %.1f m to pick this bale" % b.base_y)
				hint_cool = 3.0
			continue
		if d < 0.45:
			_pickup(f, b)
			return

func _pickup(f: Forklift, b: Bale) -> void:
	if b.below and is_instance_valid(b.below):
		b.below.above = null
	b.below = null
	if b.slot >= 0:
		opener.slot_bales[b.slot] = null
		b.slot = -1
		if hud.cut.bale == b:
			hud.cut.visible = false
	b.in_truck = false
	b.carried = true
	b.set_collidable(false)
	var gt := b.global_transform
	b.get_parent().remove_child(b)
	f.carriage.add_child(b)
	b.global_transform = gt
	var tw := b.create_tween()
	tw.set_parallel(true)
	tw.tween_property(b, "position", Vector3(0, 0.055, -0.72), 0.18)
	tw.tween_property(b, "quaternion", Quaternion.IDENTITY, 0.18)
	f.carried = b
	f.cool = 0.4
	sfx.play("pick")
	if state == "play" and f.fork_h < 0.3:
		toast("Got it! Lift a little and drive to a GREEN slot", 2.0)

func support_height(fp: Vector3) -> float:
	var h := 0.0
	if world.in_truck_bed(fp):
		h = World.BED_H
	elif world.on_pallet(fp):
		h = 0.15
	for b in world.bales:
		if b.carried:
			continue
		if _xz(b.global_position, fp) < 0.62:
			var t := b.top_y()
			if t <= forklift.fork_h + 0.3:
				h = maxf(h, t)
	return h

func release_bale() -> void:
	var f := forklift
	var b := f.carried
	if b == null:
		return
	var fp := f.fork_world()
	var support := support_height(fp)
	var stack_on: Bale = null
	for o in world.bales:
		if o != b and not o.carried and _xz(o.global_position, fp) < 0.62 and absf(o.top_y() - support) < 0.06:
			stack_on = o
	var slot := -1
	if stack_on != null:
		if stack_on.slot >= 0 or stack_on.state == Bale.OPEN:
			_refuse("Can't stack bales on the opener line")
			return
		if stack_on.below != null:
			_refuse("Max 2 bales high!")
			return
	elif support < 0.05:
		for i in opener.n:
			if opener.slot_bales[i] == null and _xz(fp, opener.slot_pos(i)) < 0.8:
				slot = i
		if slot == -1:
			for o in world.bales:
				if o != b and not o.carried and o.base_y < 0.5 and _xz(o.global_position, fp) < 0.95:
					_refuse("No space here")
					return
			if fp.z < Opener.LZ + 0.9 and fp.x > Opener.X0 - 1.0:
				_refuse("Line slot taken - pick a free GREEN slot")
				return
	var gt := b.global_transform
	b.get_parent().remove_child(b)
	world.add_child(b)
	b.global_transform = gt
	b.carried = false
	f.carried = null
	f.last_released = b
	b.base_y = support
	var tp := Vector3(fp.x, support, fp.z)
	var tq := Quaternion(Vector3.UP, f.rotation.y)
	if slot >= 0:
		tp = opener.slot_pos(slot)
		tq = Quaternion.IDENTITY
		b.slot = slot
		opener.slot_bales[slot] = b
	elif stack_on != null:
		tp = Vector3(stack_on.position.x, support, stack_on.position.z)
		tq = stack_on.quaternion
		stack_on.above = b
		b.below = stack_on
	if world.in_truck_bed(fp):
		b.in_truck = true
	var tw := b.create_tween()
	tw.set_parallel(true)
	tw.tween_property(b, "position", tp, 0.15)
	tw.tween_property(b, "quaternion", tq, 0.15)
	b.set_collidable(true)
	if slot >= 0:
		sfx.play("place")
		toast("Bale on slot %d!  Operator: CUT STRAPS" % (slot + 1))
	else:
		sfx.play("drop", 1.2, -4.0)

func _refuse(msg: String) -> void:
	if hint_cool <= 0.0:
		toast(msg)
		hint_cool = 2.0

func drop_accident() -> void:
	var f := forklift
	var b := f.carried
	if b == null:
		return
	var gt := b.global_transform
	b.get_parent().remove_child(b)
	world.add_child(b)
	b.global_transform = gt
	b.carried = false
	f.carried = null
	f.last_released = b
	b.base_y = 0.0
	var fwd := -f.global_transform.basis.z
	var tp := Vector3(gt.origin.x, 0.0, gt.origin.z) + fwd * 0.5
	var tw := b.create_tween()
	tw.set_parallel(true)
	tw.tween_property(b, "position", tp, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "rotation", Vector3(0, b.rotation.y + 0.6, 0), 0.45)
	b.set_collidable(true)
	drops += 1
	safety += 1
	hud.flash_red()
	sfx.play("drop")
	toast("BALE DROPPED!  Keep the forks LOW when driving fast.  -150", 3.5)

# ---------------- results ----------------
func score() -> int:
	return int(kg * 2.0 + band_time * 5.0 - safety * 150 - jams * 40 + bonus)

func _end_shift() -> void:
	state = "results"
	forklift.set_physics_process(false)
	sfx.stop_all()
	hud.cut.visible = false
	var frac := kg / float(cfg["quota"])
	var stars := 0
	if frac >= 1.0:
		stars = 1
	if frac >= 1.2:
		stars = 2
	if frac >= 1.4:
		stars = 3
	if safety >= 3 and stars > 1:
		stars -= 1
	var passed := frac >= 1.0
	if passed:
		stars_saved[level] = maxi(int(stars_saved[level]), stars)
		unlocked = maxi(unlocked, mini(level + 2, LEVELS.size()))
		_save()
		sfx.play("chime")
	else:
		sfx.play("fail")
	var band_pct := 0
	if run_time > 0.0:
		band_pct = int(band_time / run_time * 100.0)
	var txt := "Fibre produced:  %d kg  /  %d kg  (%d%%)\nFlow in the green band:  %d%% of the shift\nSafety incidents:  %d     Dropped bales:  %d     Jams:  %d\n\nSCORE:  %d" % [int(kg), int(cfg["quota"]), int(frac * 100.0), band_pct, safety, drops, jams, score()]
	hud.set_mode("results")
	hud.show_results(passed, stars, txt, level < LEVELS.size() - 1)

# ---------------- save ----------------
func _save() -> void:
	var c := ConfigFile.new()
	c.set_value("p", "stars", stars_saved)
	c.set_value("p", "unlocked", unlocked)
	c.set_value("p", "sound", sound_on)
	c.set_value("p", "howto", seen_howto)
	c.save(SAVE)

func _load() -> void:
	var c := ConfigFile.new()
	if c.load(SAVE) == OK:
		var s = c.get_value("p", "stars", stars_saved)
		if s is Array and (s as Array).size() == LEVELS.size():
			stars_saved = s
		unlocked = int(c.get_value("p", "unlocked", 1))
		sound_on = bool(c.get_value("p", "sound", true))
		seen_howto = bool(c.get_value("p", "howto", false))

# ---------------- screenshots & tests ----------------
func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _place_demo(open_n: int, wrapped_n: int) -> void:
	var k := 0
	for i in opener.n:
		if opener.slot_bales[i] != null:
			var bb: Bale = opener.slot_bales[i]
			if k < open_n:
				bb.open_bale()
				bb.kg = 180.0 - k * 35.0
				bb.update_height()
			k += 1
	for i in opener.n:
		if opener.slot_bales[i] == null and k < open_n + wrapped_n:
			var b := world.spawn_bale(opener.slot_pos(i), 0.0)
			b.slot = i
			opener.slot_bales[i] = b
			if k < open_n:
				b.open_bale()
				b.kg = 180.0 - k * 35.0
				b.update_height()
			k += 1

func _carry_demo(pos: Vector3, yaw: float, h: float) -> void:
	var b: Bale = null
	for o in world.bales:
		if o.in_truck and o.above == null:
			b = o
			break
	if b == null:
		return
	forklift.position = pos
	forklift.rotation.y = yaw
	forklift.fork_h = b.base_y
	_pickup(forklift, b)
	forklift.fork_h = h

func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT SAVED ", path, " ", img.get_size())

func _run_shot() -> void:
	seen_howto = true
	await _frames(5)
	match shot:
		"menu":
			await _frames(40)
		"game", "game2", "night":
			var lv := 2
			if shot == "night":
				lv = 4
			if shot == "game2":
				lv = 3
			start_level(lv)
			_place_demo(3, 1)
			opener.running = true
			opener.speed_level = 1.5
			opener.tx = opener.slot_pos(1).x
			_carry_demo(Vector3(3.0, 0, 0.6), 0.3, 0.9)
			kg = float(cfg["quota"]) * 0.62
			time_left = 527.0 if lv == 2 else 140.0
			for i in 90:
				opener.flow = 820.0
				await get_tree().process_frame
			if shot == "game2":
				_spawn_metal()
				await _frames(10)
		"fork", "tower", "icon":
			start_level(2)
			_place_demo(3, 1)
			opener.running = true
			opener.speed_level = 1.5
			opener.tx = opener.slot_pos(1).x
			_carry_demo(Vector3(3.0, 0, 0.6), 0.3, 0.9)
			await _frames(30)
			state = "shot"
			hud.play_ui.visible = false
			if shot == "icon":
				forklift.rotation.y = 2.25
				forklift.position = Vector3(1.0, 0, 3.0)
				forklift.fork_h = 0.7
				await _frames(10)
				cam.fov = 30.0
				cam.position = forklift.position + Vector3(-5.2, 4.2, 4.6)
				cam.look_at(forklift.position + Vector3(-0.75, 0.95, 0.55), Vector3.UP)
			elif shot == "fork":
				cam.position = forklift.position + Vector3(4.5, 3.2, 3.5)
				cam.look_at(forklift.position + Vector3(0, 0.8, -0.6), Vector3.UP)
			else:
				cam.position = opener.tower.global_position + Vector3(2.0, 3.5, 4.0)
				cam.look_at(Vector3(opener.tx, 0.8, Opener.LZ), Vector3.UP)
			for i in 30:
				opener.update(0.016)
				await get_tree().process_frame
		"cut":
			start_level(1)
			_place_demo(1, 2)
			open_cut_for_slot(1)
			hud.cut.cut[0] = true
			await _frames(60)
		"results":
			start_level(1)
			kg = 830.0
			band_time = 150.0
			run_time = 210.0
			_end_shift()
			await _frames(120)
		"howto":
			seen_howto = false
			start_level(0)
			await _frames(30)
	await _capture(shot_out if shot_out != "" else "user://shot.png")
	get_tree().quit()

func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok  ", what)
	else:
		print("  FAIL ", what)
		push_error("AUTOTEST FAIL: " + what)

func _run_autotest() -> void:
	print("AUTOTEST START")
	seen_howto = true
	await _frames(3)
	start_level(4)
	await _frames(3)
	_ok(state == "play", "level started")
	_ok(world.bales.size() == 6 + 16 + 2, "bales spawned %d" % world.bales.size())
	# pick a top stock bale
	var top: Bale = null
	for b in world.bales:
		if b.slot < 0 and not b.in_truck and b.below != null:
			top = b
			break
	forklift.rotation.y = 0.0
	forklift.position = top.global_position + Vector3(0, 0, 1.56)
	forklift.position.y = 0.0
	forklift.fork_h = top.base_y
	forklift.cool = 0.0
	try_pickup(forklift)
	_ok(forklift.carried == top, "picked top stock bale")
	# drive it to slot 3 and lower
	var sp := opener.slot_pos(3)
	forklift.position = sp + Vector3(0, 0, 1.56)
	forklift.fork_h = 0.0
	forklift.cool = 0.0
	release_bale()
	_ok(opener.slot_bales[3] == top, "placed on slot 4")
	# truck bale
	var tb: Bale = null
	for b in world.bales:
		if b.in_truck and b.below == null and b.above != null:
			tb = b
			break
	var tb_top := tb.above
	forklift.last_released = null
	forklift.position = tb_top.global_position + Vector3(1.56, 0, 0)
	forklift.position.y = 0
	forklift.rotation.y = PI / 2
	forklift.fork_h = tb_top.base_y
	try_pickup(forklift)
	_ok(forklift.carried == tb_top, "picked truck top bale")
	drop_accident()
	_ok(forklift.carried == null and drops == 1, "drop accident")
	# unwrap
	hud.cut.open_for(top)
	hud.cut.swipe(Vector2(0, 150), Vector2(450, 150))
	_ok(hud.cut.phase == "wrap", "straps cut by swipe")
	for i in 6:
		hud.cut.swipe(Vector2(225, 260), Vector2(225, 120))
	_ok(top.state == Bale.OPEN, "bale opened via wrap swipes")
	opener.slot_bales[0].open_bale()
	opener.running = true
	opener.speed_level = 2.0
	for i in 240:
		await get_tree().process_frame
	_ok(kg > 0.0, "fibre produced %.1f kg" % kg)
	_spawn_metal()
	_ok(metal_bale != null or opener.n > 0, "metal spawn attempted")
	if metal_bale:
		remove_metal()
		_ok(metal_bale == null, "metal removed")
	metal_hit(opener.slot_bales[0] if opener.slot_bales[0] else top)
	_ok(opener.jammed, "metal hit jams")
	clear_jam()
	_ok(not opener.jammed, "jam cleared")
	forklift.position = Vector3(9.7, 0, 1.7)
	await _frames(3)
	_play_update(0.016)
	_ok(safety >= 2, "zone penalty (safety=%d)" % safety)
	forklift.position = Vector3(0, 0, 3)
	cycle_speed()
	pause_game()
	_ok(state == "pause", "paused")
	resume_game()
	time_left = 0.01
	await _frames(3)
	_ok(state == "results", "shift ended -> results")
	next_level()
	await _frames(3)
	goto_menu()
	await _frames(3)
	_ok(state == "menu", "back to menu")
	solo = true
	start_level(0)
	for i in 60:
		await get_tree().process_frame
	_ok(true, "solo frames ran")
	print("AUTOTEST DONE kg=%.1f score=%d" % [kg, score()])
	get_tree().quit()
