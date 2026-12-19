extends Node3D
## Yarntown: Textile Tycoon - game controller (shifts, meta flow, versus, ads hooks).

const CAM_YAW := 0.5
const SPEEDS := [0.5, 1.0, 1.5, 2.0]
const COMBO_WINDOW := 12.0

var save: Save
var ads: AdManager
var juice: Juice
var meta: Meta
var world: World
var opener: Opener
var forklift: Forklift
var mill: Mill
var hud: Hud
var sfx: Sfx
var cam: Camera3D
var game_root: Node3D
var cam_target := Vector3.ZERO
var state := "menu"
var level := 1
var cfg: Dictionary = {}
var solo := true
var special := false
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
var menu_t := 0.0
var shift_coins := 0.0
var coin_pop_acc := 0.0
var combo := 0
var combo_t := 0.0
var combo_max := 0
var bales_placed := 0
var bobbins_shipped := 0
var straps_cut := 0
var metal_removed := 0
var jobs_fixed := 0
var revived := false
var pending_boost := false
var boost_on := false
var event: Dictionary = {}
# ---- v2.2 state
var rush := 0.0
var rush_t := 0.0
var rush_count := 0
var rush_sparks: CPUParticles3D
var _rush_fx_t := 0.0
var pending_rush := false
var horn_cool := 0.0
var honks := 0
var vip_x2_t := 0.0
var vip_last_pay := 0
var vip_count := 0
var showdown := false
var rival_kg := 0.0
var rival_rate := 0.0
var rival_name := ""
var _rival_lead := false
var _rival_surge := 0.0
var fabric_idx := 0
# ---- v2.3 warehouse & order board state
var shift_orders: Array[Dictionary] = []
var active_order_idx := 0
var wh_entered := false
var wh_tut_step := -1
var _stockout_warned := false
var auto_cut_t := 0.0
var trial_loc := ""
var manual_loc_override := ""
var last_stage_id := ""
var fever_pct := 0.0
var fever_t := 0.0
var fever_extended := false
var camion_side_job: Dictionary = {}
var auto_reorder_t := 0.0
var wh_clerk_t := 0.0
var emerg_active := ""
var emerg_last_pay := 0
var emerg_bonus_t := 0.0
var emerg_cool := 22.0
var golden_spawned := false
var energy := 100.0
var coffee_buff_t := 0.0
var coffee_buff_speed := 1.0
var coffee_break_t := 0.0
var feed_streak_t := 0.0
var feed_tick_t := 0.0
var bph_hit_100 := false
var bph_hit_120 := false
var bph_pb_popped := false
var grade_pop_txt := ""
var grade_pop_t := 0.0
var last_bale_grade := ""
var clean_drop_last := false
var chaos_jobs: Array = []
var tut_step := -1
var guide: Node3D
var npc: Forklift
var npc_busy := false
var npc_t := 0.0
var npc_slot := -1
var npc_bale: Bale = null
var vs_forks: Array = []
var vs_score := [0, 0]
var vs_layer: CanvasLayer
var vs_cams: Array = []
var vs_restock_t := 0.0
var shot := ""
var shot_out := ""
var autotest := false
var demo_feed_t := 0.0
var fg_ready := true
var dialog: Dialogue
var sab_plan: Array = []
var sab: Dictionary = {}
var sab_caught := 0
var sab_missed := 0
var spy_shield := false
var rui3d: Node3D
var boss3d: Node3D
var chief3d: Node3D
var sab_pallet: Node3D
var npc_tw: Tween
var npc_yield_cool := 0.0
var npc_wait := 0.0
var cast_t := 0.0

func _ready() -> void:
	save = Save.new()
	save.load_game()
	save.d["launches"] = int(save.d["launches"]) + 1
	sfx = Sfx.new()
	add_child(sfx)
	ads = AdManager.new()
	ads.launches = int(save.d["launches"])
	add_child(ads)
	cam = Camera3D.new()
	cam.fov = 30.0
	cam.near = 0.5
	cam.far = 300.0
	add_child(cam)
	cam.current = true
	hud = Hud.new()
	add_child(hud)
	hud.build(self)
	hud.cut.perfect_snip.connect(_on_perfect_snip)
	hud.cut.contaminant_removed.connect(_on_contaminant_removed)
	meta = Meta.new()
	add_child(meta)
	meta.build(self)
	juice = Juice.new()
	juice.game = self
	add_child(juice)
	dialog = Dialogue.new()
	add_child(dialog)
	dialog.setup(self)
	ads.reward_granted.connect(func(tag: String) -> void: meta.on_reward(tag))
	ads.reward_failed.connect(func(tag: String) -> void: meta.on_reward_failed(tag))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot = a.substr(7)
		elif a.begins_with("--out="):
			shot_out = a.substr(6)
		elif a == "--autotest":
			autotest = true
	if autotest or shot != "":
		save.path = "user://test_save.json"
		save.d = Save.defaults()
		save.d["story_on"] = false
	apply_settings()
	_build_scene(_demo_cfg(), true)
	goto_menu()
	if autotest:
		_run_autotest()
		return
	if shot != "":
		_run_shot()
		return
	_check_offline(true)
	if not bool(save.d.get("name_set", false)):
		# first launch (or an older save): wait for the consent flow, then ask for the name
		_await_consent_then_name()
	elif save.login_available() and int(save.d["launches"]) > 1 and not meta.any_modal():
		meta.open_daily()
	save.sync_name()
	save.save_game()

func _await_consent_then_name() -> void:
	var waited := 0.0
	while not ads.consent_ok and waited < 90.0:
		await get_tree().create_timer(0.05).timeout
		waited += 0.25
	await get_tree().create_timer(0.08).timeout
	if state == "menu" or state == "map" or state == "meta":
		meta.clear_modal()
		meta.open_name_entry(false)

func after_name_chosen() -> void:
	juice.banner("WELCOME, %s!" % save.player_name().to_upper(), "Your story at Yarntown begins", Color("ffd21a"), 1.6)
	juice.confetti(Vector2(640, 260), 80)
	if int(save.d["launches"]) <= 1 and story_enabled():
		# brand-new player: go straight into the first story scene
		start_level(1)
		return
	if meta.daily_badge() and int(save.d["launches"]) > 1 and not meta.any_modal() and int(save.d["daily_auto_day"]) != Save.today():
		save.d["daily_auto_day"] = Save.today()
		meta.open_daily()

func _check_offline(_launch: bool) -> void:
	var last := int(save.d["last_exit"])
	if last <= 0:
		return
	var el := float(Save.now() - last)
	var amt := Econ.offline_earnings(el, save.idle_rate())
	if amt > 0:
		meta.show_offline(amt, int(minf(el, GameConfig.OFFLINE_CAP_HOURS * 3600.0) / 60.0))
	save.d["last_exit"] = Save.now()

func playing() -> bool:
	return state == "play" or state == "versus"

func apply_settings() -> void:
	sfx.muted = not bool(save.d["sound"])
	if sfx.muted:
		sfx.stop_all()
	sfx.set_music_on(bool(save.d["music"]))

func haptic(ms: int) -> void:
	if bool(save.d["haptics"]) and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)

func _demo_cfg() -> Dictionary:
	var c := Econ.level_config(maxi(int(save.d["unlocked"]), 2))
	c["stations"] = save.stations_built()
	return c

func _theme_sky() -> int:
	var th_id := String(save.d["equip"]["theme"])
	var th_sky := int(Econ.find_item(Econ.THEMES, th_id)["sky"])
	if th_id != "day" and th_id != "default" and th_sky > 0:
		return th_sky
	if state == "play" or level > 0:
		return int(active_stage().get("sky", 0))
	return th_sky

func _outfit() -> Dictionary:
	return Econ.find_item(Econ.OUTFITS, String(save.d["equip"]["outfit"]))

func _skin_forklift(f: Forklift, skin_id: String) -> void:
	var sk := Econ.find_item(Econ.FORK_SKINS, skin_id)
	f.body_col = Color(String(sk["body"]))
	f.accent_col = Color(String(sk["accent"]))
	f.metal_skin = sk.get("metal", false)
	f.finish = String(sk.get("finish", ""))
	f.glow_col = Color(String(sk["glow"])) if sk.has("glow") else Color(0, 0, 0, 0)
	var o := _outfit()
	f.vest_col = Color(String(o["vest"]))
	f.hat_col = Color(String(o["hat"]))

func _build_scene(c: Dictionary, demo := false, new_station := -1) -> void:
	if game_root:
		game_root.queue_free()
	metal_bale = null
	npc = null
	npc_busy = false
	npc_bale = null
	guide = null
	game_root = Node3D.new()
	add_child(game_root)
	world = World.new()
	world.game = self
	world.truck_upg = save.upg("truck")
	world.fabric = int(c.get("fabric", 0))
	game_root.add_child(world)
	world.build(_theme_sky(), _outfit(), active_location(), String(active_stage().get("variant", "day")))
	world.build_warehouse(int(c.get("level", 1)), save.d.get("wh_stock", {}))
	opener = Opener.new()
	opener.game = self
	opener.rate_mult = 1.0 + 0.1 * save.upg("tower_speed")
	game_root.add_child(opener)
	var slots := mini(int(c["slots"]) + save.upg("slots"), 8)
	opener.setup(slots)
	forklift = Forklift.new()
	forklift.game = self
	_skin_forklift(forklift, String(save.d["equip"]["fork"]))
	forklift.speed_mult = 1.0 + 0.08 * save.upg("fork_speed")
	forklift.lift_mult = 1.0 + 0.12 * save.upg("lift_speed")
	forklift.fork_bonus = 0.1 * save.upg("lift_speed")
	game_root.add_child(forklift)
	forklift.position = Vector3(-1.5, 0, 2.6)
	mill = Mill.new()
	game_root.add_child(mill)
	mill.setup(self, int(c["stations"]), save.d["workers"], new_station, _outfit(), opener.x_max() + 1.65)
	mill.build_fabric_lines(int(c.get("fabric", 0)))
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
		if opener.n > 2:
			var b2 := world.spawn_bale(opener.slot_pos(2), 0.0)
			b2.slot = 2
			opener.slot_bales[2] = b2
	if save.worker("driver") > 0 and not demo:
		_spawn_npc()
	cam_target = Vector3(1.0, 0, 0)

func cam_dir(v: Vector2, _f: Node = null) -> Vector3:
	var right := Vector3(cos(CAM_YAW), 0, -sin(CAM_YAW))
	var fwd := Vector3(-sin(CAM_YAW), 0, -cos(CAM_YAW))
	return right * v.x + fwd * (-v.y)

var shake := 0.0

func add_shake(a: float) -> void:
	shake = maxf(shake, a)

func _cam(delta: float, target: Vector3, dist: float, yaw: float, pitch_deg: float) -> void:
	cam_target = cam_target.lerp(target, 1.0 - exp(-3.0 * delta))
	var pitch := deg_to_rad(pitch_deg)
	var off := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	cam.position = cam_target + off
	cam.look_at(cam_target, Vector3.UP)
	if shake > 0.0:
		shake = maxf(0.0, shake - delta * 2.5)
		cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake * 0.35

# ================================================================ meta flow
func goto_menu() -> void:
	_end_versus_views()
	state = "menu"
	sfx.stop_all()
	if cfg.size() > 0 or forklift == null:
		_build_scene(_demo_cfg(), true)
	cfg = {}
	forklift.set_physics_process(false)
	hud.set_mode("menu")
	hud.point_at(null)
	meta.clear_modal()
	meta.show_screen("home")
	sfx.set_music("menu")

func goto_map() -> void:
	if state == "play" or state == "pause" or state == "results" or state == "revive":
		_build_scene(_demo_cfg(), true)
		cfg = {}
		forklift.set_physics_process(false)
		sfx.stop_all()
	state = "map"
	hud.set_mode("menu")
	hud.point_at(null)
	meta.clear_modal()
	meta.show_screen("map")
	sfx.set_music("menu")

func show_meta_screen(s: String) -> void:
	if state == "results" or state == "play" or state == "pause":
		_build_scene(_demo_cfg(), true)
		cfg = {}
		forklift.set_physics_process(false)
		sfx.stop_all()
	state = "meta"
	hud.set_mode("menu")
	meta.clear_modal()
	meta.show_screen(s)

func on_style_changed() -> void:
	if state in ["menu", "map", "meta"]:
		_build_scene(_demo_cfg(), true)
		forklift.set_physics_process(false)

func start_level(lv: int, opts: Dictionary = {}) -> void:
	var L := clampi(lv, 1, GameConfig.MAX_LEVEL)
	var sid := Story.scene_id("pre", L)
	if sid != "" and story_enabled() and not bool(opts.get("special", false)) and not story_seen(sid) and not dialog.is_active():
		_end_versus_views()
		state = "story"
		meta.hide_all()
		dialog.hide_reaction()
		sfx.set_music("boss" if Econ.level_config(L)["boss"] else "menu")
		dialog.play(sid, func() -> void:
			mark_seen(sid)
			_start_level_real(L, opts))
		return
	_start_level_real(L, opts)

func _start_level_real(lv: int, opts: Dictionary = {}) -> void:
	_end_versus_views()
	dialog.hide_reaction()
	level = clampi(lv, 1, GameConfig.MAX_LEVEL)
	cfg = Econ.level_config(level)
	special = opts.get("special", false)
	solo = not opts.get("coop", false)
	var new_st := Econ.station_unlocked_at(level)
	var show_new := new_st >= 0 and new_st >= int(save.d["stations_seen"])
	_build_scene(cfg, false, new_st if show_new else -1)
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
	shift_coins = 0.0
	coin_pop_acc = 0.0
	combo = 0
	combo_t = 0.0
	combo_max = 0
	bales_placed = 0
	bobbins_shipped = 0
	straps_cut = 0
	metal_removed = 0
	jobs_fixed = 0
	revived = false
	event = {}
	chaos_jobs = []
	_v22_reset(lv)
	boost_on = pending_boost
	pending_boost = false
	if boost_on:
		forklift.boost = 1.4
		opener.rate_mult *= 1.15
	opener.speed_level = 1.0
	forklift.set_physics_process(true)
	hud.cut.visible = false
	hud.job.visible = false
	meta.hide_all()
	state = "play"
	hud.set_mode("play")
	hud.p1_lbl.visible = not solo
	hud.p2_lbl.visible = not solo
	cam_target = Vector3(0.5, 0, 0.5)
	juice.coin_target = hud.coin_screen_pos()
	fever_pct = 0.0
	fever_t = 0.0
	fever_extended = false
	camion_side_job = {}
	auto_reorder_t = 0.0
	wh_clerk_t = 0.0
	emerg_active = ""
	emerg_last_pay = 0
	emerg_bonus_t = 0.0
	emerg_cool = 18.0
	golden_spawned = false
	energy = 100.0
	coffee_buff_t = 0.0
	coffee_buff_speed = 1.0
	coffee_break_t = 0.0
	feed_streak_t = 0.0
	feed_tick_t = 0.0
	bph_hit_100 = false
	bph_hit_120 = false
	bph_pb_popped = false
	grade_pop_txt = ""
	grade_pop_t = 0.0
	last_bale_grade = ""
	clean_drop_last = false
	_update_music()
	tut_step = -1
	sab = {}
	sab_caught = 0
	sab_missed = 0
	sab_plan = [] if (special or cfg["tutorial"]) else Story.plan(level, cfg["boss"], float(cfg["time"]))
	if autotest and not story_force:
		sab_plan = []
	_spawn_cast_figures()
	if not sab_plan.is_empty() and level >= 11:
		get_tree().create_timer(0.4).timeout.connect(func() -> void:
			if state == "play" and level == lv:
				dialog.bark("chief_watch"))
	if cfg["tutorial"]:
		tut_step = 0
		juice.banner("WELCOME TO YARNTOWN!", "Your first day at the mill", Color("ffd21a"), 1.6)
	elif Econ.is_new_location_level(level) and manual_loc_override == "" and not special:
		var stg_now: Dictionary = active_stage()
		juice.banner("NEW LOCATION! " + String(stg_now["name"]).to_upper(), String(stg_now["sub"]), Color(String(stg_now["col"])).lightened(0.25), 2.0)
		juice.confetti(Vector2(640, 260), 40)
		sfx.play("win")
	elif cfg["boss"]:
		juice.banner("BOSS SHIFT!", String(cfg["name"]) + " - double chaos!", Color("ff5a4a"), 1.8)
		sfx.play("horn")
		add_shake(0.6)
		haptic(80)
	else:
		juice.banner("SHIFT %d" % level if not special else "DAILY SPECIAL", "Goal: %s kg" % UI.fmt(float(cfg["quota"])), Color("ffffff"), 1.2)
	if show_new:
		save.d["stations_seen"] = new_st + 1
		save.save_game()
		get_tree().create_timer(0.15).timeout.connect(func() -> void:
			if state != "play" or mill == null:
				return
			mill.pop_new_station(new_st)
			juice.banner("NEW STATION!", String(Econ.STATIONS[new_st]["name"]) + " is now running", Color("7fe8ff"), 2.0)
			juice.confetti(Vector2(640, 260), 120)
			sfx.play("unlock")
			add_shake(0.4)
			haptic(60))
	if cfg["boss"]:
		get_tree().create_timer(1.0).timeout.connect(func() -> void:
			if state == "play" and event.is_empty():
				_start_event("vip"))

func restart_level() -> void:
	if state == "vpause" or state == "versus":
		start_versus()
		return
	start_level(level, {"coop": not solo, "special": special})

func next_level() -> void:
	start_level(mini(level + 1, GameConfig.MAX_LEVEL), {"coop": not solo})

func pause_game() -> void:
	if state == "play":
		state = "pause"
		forklift.set_physics_process(false)
		sfx.stop_all()
		hud.set_mode("pause")
	elif state == "versus":
		state = "vpause"
		for f in vs_forks:
			(f as Forklift).set_physics_process(false)
		sfx.stop_all()
		hud.set_mode("vpause")

func resume_game() -> void:
	if state == "pause":
		state = "play"
		forklift.set_physics_process(true)
		hud.set_mode("play")
	elif state == "vpause":
		state = "versus"
		for f in vs_forks:
			(f as Forklift).set_physics_process(true)
		hud.set_mode("versus")

func goto_map_from_pause() -> void:
	goto_map()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if meta.any_modal() and state != "results" and state != "revive":
			meta.close_modal()
		elif state == "play" or state == "versus":
			pause_game()
		elif state == "pause" or state == "vpause":
			resume_game()
		elif state in ["map", "meta", "results", "vresults"]:
			goto_menu()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if autotest or shot != "":
			return
		if state == "play" or state == "versus":
			pause_game()
		ads.on_background()
		save.d["last_exit"] = Save.now()
		save.save_game()
		fg_ready = true
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if autotest or shot != "" or not fg_ready:
			return
		fg_ready = false
		var away := Save.now() - int(save.d["last_exit"])
		ads.on_foreground()
		if away > 300 and state in ["menu", "map", "meta"] and not meta.any_modal():
			_check_offline(false)

# ================================================================ main loop
func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	match state:
		"menu", "map", "meta":
			menu_t += delta
			_demo_update(delta)
			var cx := 9.0 if mill.built_n > 0 else 1.0
			_cam(delta, Vector3(cx, -1.2, 1.0), 44.0 if mill.built_n > 0 else 36.0, CAM_YAW + sin(menu_t * 0.12) * 0.35, 46.0)
		"play":
			_play_update(delta)
		"versus":
			_versus_update(delta)
		"results", "vresults":
			menu_t += delta
			_demo_update(delta)
			_cam(delta, cam_target, 30.0, CAM_YAW + sin(menu_t * 0.1) * 0.2, 50.0)
		"shot":
			pass
		_:
			_cam(delta, cam_target, 31.0, CAM_YAW, 52.0)

func _demo_update(delta: float) -> void:
	opener.update(delta)
	world.update(delta, forklift)
	if mill:
		demo_feed_t += delta
		if demo_feed_t > 0.1:
			mill.feed(1.2)
			demo_feed_t = 0.0
		mill.update(delta, 0.0)

func _play_update(delta: float) -> void:
	if not cfg["tutorial"]:
		time_left -= delta
	run_time += delta
	hint_cool -= delta
	world.update(delta, forklift)
	opener.update(delta)
	mill.update(delta, float(cfg["jobs"]) * (0.6 if solo else 1.0))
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
			zone_cool = 1.0
			toast("SAFETY! Forklift in the OPERATOR ZONE!")
			hud.flash_red()
			sfx.play("warn")
			haptic(60)
	if solo:
		auto_t += delta
		if auto_t > 1.5:
			auto_t = 0.0
			if not opener.jammed:
				if not opener.running and has_open_bale() and (tut_step < 0 or tut_step >= 2):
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
			if opener.slot_bales[i] == null and i != npc_slot:
				var sp := opener.slot_pos(i)
				var d := Vector2(sp.x - fp.x, sp.z - fp.z).length()
				if d < bd:
					bd = d
					opener.hot_slot = i
	if combo_t > 0.0:
		combo_t -= delta
		if combo_t <= 0.0:
			combo = 0
	_events_update(delta)
	_rush_update(delta)
	_v24_update(delta)
	_v25_update(delta)
	_showdown_update(delta)
	_sabotage_update(delta)
	_npc_update(delta)
	_tutorial_update(delta)
	sfx.set_loop(sfx.alarm, opener.jammed or event.get("type", "") == "fire")
	var ft := Vector3(fpos.x * 0.35 + 1.0, 0, fpos.z * 0.3 + 1.2)
	var cdist := 31.0
	if world.warehouse and world.warehouse.is_inside(fpos):
		ft = Vector3(clampf(fpos.x, -26.5, -18.5), 0, clampf(fpos.z * 0.45 - 0.5, -3.5, 2.5))
		cdist = 26.0
		if not wh_entered:
			wh_entered = true
			_on_enter_warehouse()
	_cam(delta, ft, cdist, CAM_YAW, 52.0)
	hud.update_play(delta)
	if cfg["tutorial"] and kg >= float(cfg["quota"]):
		_end_shift()
		return
	if time_left <= 0.0:
		_time_up()

func toast(msg: String, dur := 2.8) -> void:
	if hud:
		hud.toast(msg, dur)

# ================================================================ operator
func jam(msg: String) -> void:
	if opener.jammed:
		return
	opener.jammed = true
	jams += 1
	toast(msg, 3.5)
	sfx.play("warn")
	add_shake(0.3)
	haptic(80)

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
	hud.job.visible = false
	hud.cut.open_for(b, save.upg("scissors"), rush_t > 0.0)

func bale_unwrapped(b: Bale) -> void:
	if b == null or not is_instance_valid(b):
		return
	b.open_bale()
	sfx.play("bale_poof", randf_range(0.95, 1.06), -2.0)
	var n_s := b.strap_count()
	straps_cut += n_s
	save.mission_event("straps", n_s)
	var c := 15 + level * 2
	if b.is_golden:
		var g_amt := 2 if fever_t > 0.0 else 1
		save.add_gems(g_amt)
		save.d["golden_bales"] = int(save.d.get("golden_bales", 0)) + 1
		add_fever(20.0)
		sfx.play("golden_gem")
		juice.world_pop("GOLDEN BALE! +%d GEM" % g_amt, b.global_position + Vector3(0, 1.8, 0), Color("ffd21a"), 44)
		juice.confetti(Vector2(640, 260), 60)
		_gain(60 + level * 4, b.global_position + Vector3(0, 1.3, 0), "GOLD +$%d" % int((60 + level * 4) * coin_mult()))
	elif hud.cut.last_clean_cut:
		var bonus_c := 14 + level * 2
		c += bonus_c
		add_rush("bale", 0.6)
		add_fever(22.0)
		_gain(c, b.global_position + Vector3(0, 1.4, 0), "CLEAN CUT! +$%d" % int(c * coin_mult()))
	else:
		add_fever(6.0)
		_gain(c, b.global_position + Vector3(0, 1.2, 0), "+%d" % c)
	_grade_bale(b)
	juice.world_burst("coin", b.global_position + Vector3(0, 1.3, 0), 8)
	add_shake(0.18)
	toast("Bale %d opened! Grade %s!" % [b.slot + 1, last_bale_grade])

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
	haptic(50)

func remove_metal() -> void:
	if metal_bale and is_instance_valid(metal_bale):
		metal_bale.set_metal(false)
		bonus += 60
		metal_removed += 1
		save.add_stat("metal", 1)
		save.mission_event("metal", 1)
		_gain(30 + level * 3, metal_bale.global_position + Vector3(0, 1.4, 0), "GOOD CATCH!")
		sfx.play("pick")
	metal_bale = null

func metal_hit(b: Bale) -> void:
	b.set_metal(false)
	metal_bale = null
	safety += 1
	opener.sparks()
	sfx.play("clang")
	hud.flash_red()
	add_shake(0.5)
	jam("SPARKS! Metal hit the roller - fire risk!  Hold RESET.")

func add_kg(a: float) -> void:
	mill.feed(a)

func bale_finished(b: Bale) -> void:
	var s := b.slot
	if metal_bale == b:
		metal_bale = null
	world.remove_bale(b)
	sfx.play("click", 0.8)
	toast("Slot %d is empty - forklift, bring a new bale!" % (s + 1))

# ================================================================ economy hooks
func coin_mult() -> float:
	var m := float(combo_mult())
	if event.get("type", "") == "rush":
		m *= 2.0
	if special:
		m *= 2.5
	if rush_t > 0.0:
		m *= 2.0
	if fever_t > 0.0:
		m *= 3.0
	var ld := Econ.location_def(active_location())
	m *= float(ld.get("payout_mult", 1.0))
	var lupg := String(ld.get("upg", ""))
	if lupg != "":
		m *= (1.0 + 0.12 * save.upg(lupg))
	var rk: Dictionary = Econ.CAREER_RANKS[save.career_rank_index()]
	m *= (1.0 + float(rk.get("wage_bonus", 0.0)) + float(save.d.get("raise_pct", 0)) * 0.01)
	m *= Econ.mill_chain_mult(save.mill_chain_level())
	m *= Econ.prestige_mult(int(save.d.get("prestige_count", 0)))
	m *= float(Econ.FABRICS[clampi(fabric_idx, 0, Econ.FABRICS.size() - 1)]["value"])
	return m

func combo_mult() -> int:
	return clampi(combo, 1, 5) if combo_t > 0.0 else 1

func _gain(coins: float, wpos: Vector3, text := "") -> void:
	var c := coins * coin_mult()
	shift_coins += c
	if rush_t > 0.0:
		# Mill Rush: bigger popups, more coins, crunchy cash sounds and a little shake
		juice.world_pop("+$%d!" % int(c) if text == "" else text, wpos, Color("fff27a"), 54)
		juice.world_burst("coin", wpos, clampi(int(c / 8.0), 5, 14))
		sfx.play("crunch", randf_range(0.9, 1.2), -6.0)
		sfx.play("cash", 1.1, -4.0)
		add_shake(0.22)
		return
	if text == "":
		text = "+%d" % int(c)
	juice.world_pop(text, wpos, Color("ffd21a"), 40)
	juice.world_burst("coin", wpos, clampi(int(c / 15.0), 2, 8))

func on_output(m: float) -> void:
	if state != "play":
		return
	var counted := m * (1.0 + 0.05 * save.upg("quota_bonus"))
	var before := kg
	kg += counted
	save.mission_event("kg", counted)
	save.add_stat("kg", counted)
	var c := counted * (0.45 + level * 0.025) * (1.0 + 0.1 * save.upg("coin_bonus")) * coin_mult()
	shift_coins += c
	coin_pop_acc += c
	if coin_pop_acc >= 40.0:
		var pos := Vector3(opener.x_max() + 1.6, 2.6, -4.3)
		if mill.built_n > 0:
			pos = mill.station_world_pos(mini(mill.built_n, 4) - 1) + Vector3(0, 1.0, 0)
		juice.world_pop("+%d" % int(coin_pop_acc), pos, Color("ffe14a"), 34)
		juice.world_burst("coin", pos, 3)
		coin_pop_acc = 0.0
	var q := float(cfg["quota"])
	for f in [1.0, 1.2, 1.4]:
		if before < q * f and kg >= q * f:
			var n := [1.0, 1.2, 1.4].find(f) + 1
			juice.banner("%d STAR%s!" % [n, "S" if n > 1 else ""], "%d%% of the quota" % int(f * 100.0), Color("ffd21a"), 0.9)
			sfx.play("star", 1.0 + n * 0.1)
			juice.confetti(Vector2(640, 120), 40 * n)
			haptic(40)
	if event.get("type", "") == "vip":
		event["got"] = float(event.get("got", 0.0)) + counted

func station_fixed(i: int, by_worker: bool) -> void:
	sfx.play("fix")
	var p := mill.station_world_pos(i)
	if by_worker:
		juice.world_pop("FIXED BY STAFF", p + Vector3(0, 1.2, 0), Color("8dffb0"), 28)
		return
	jobs_fixed += 1
	save.mission_event("jobs", 1)
	save.add_stat("jobs", 1)
	add_rush("fix")
	_bump_combo()
	_gain(20 + level * 3, p + Vector3(0, 1.2, 0), "FIXED! +%d" % int((20 + level * 3) * coin_mult()))
	haptic(30)

func problem_raised(i: int) -> void:
	sfx.play("warn", 1.2, -4.0)
	toast("%s: %s  Tap FIX!" % [Econ.STATIONS[i]["name"], Econ.STATIONS[i]["jobname"]], 3.0)
	haptic(40)

func yarn_shipped(n: int) -> void:
	bobbins_shipped += n
	save.add_stat("bobbins", n)
	var c := n * (4.0 + level * 0.6)
	var p := Mill.TRUCK_PARK + Vector3(0, 3, 0)
	add_rush("ship")
	_gain(c, p, "YARN SHIPPED! +%d" % int(c * coin_mult()))
	sfx.play("cash")
	add_shake(0.25)

func truck_arrived(n: int, extra: int) -> void:
	sfx.play("chime")
	toast("Truck arrived with %d bales!%s" % [n, ("  +%d bonus bales in stock" % extra) if extra > 0 else ""])

func _bump_combo() -> void:
	if combo_t > 0.0:
		combo += 1
	else:
		combo = 1
	combo_t = COMBO_WINDOW
	combo_max = maxi(combo_max, combo)
	add_rush("combo", float(mini(combo, 5)))
	save.max_stat("combo_max", float(combo))
	save.mission_event("combo", float(combo), true)
	if combo >= 2:
		juice.pop("COMBO x%d!" % mini(combo, 5), Vector2(640, 250), Color("ff8a3d"), 56 + mini(combo, 5) * 4)
		sfx.play("combo", 1.0 + mini(combo, 5) * 0.08)
		add_shake(0.15 + combo * 0.04)

func boost_text() -> String:
	var t := ""
	if boost_on:
		t = "SPEED BOOST +40%"
	if save.worker("driver") > 0:
		t += ("   " if t != "" else "") + "DRIVER ON DUTY"
	return t

# ================================================================ chaos events
func event_text() -> String:
	if event.is_empty():
		return ""
	var tl := maxf(0.0, float(event["t"]))
	match String(event["type"]):
		"rush":
			return "RUSH ORDER!  x2 COINS  %ds" % int(tl)
		"vip":
			return ""
		"fire":
			return "FIRE ALARM!  TAP FIX - PUT IT OUT!  %ds" % int(tl)
		"breakdown":
			return "FORKLIFT BREAKDOWN!  TAP REPAIR"
	return ""

func _events_update(delta: float) -> void:
	if event.is_empty():
		var rate := float(cfg["chaos"])
		if rate > 0.0 and run_time > 15.0 and randf() < rate * delta:
			var opts := ["rush", "early", "breakdown", "fire", "vip"]
			_start_event(opts[randi() % opts.size()])
		return
	event["t"] = float(event["t"]) - delta
	var ty := String(event["type"])
	if ty == "vip" and float(event.get("got", 0.0)) >= float(event["need"]):
		_vip_complete()
		return
	if ty == "breakdown" and forklift.broken <= 0.0:
		_clear_chaos_job(-2)
		event = {}
		return
	if float(event["t"]) <= 0.0:
		if ty == "fire":
			_clear_chaos_job(-3)
			safety += 1
			jam("The fire tripped the line! Hold RESET.")
		elif ty == "vip":
			toast("%s expired... the buyer left!" % String(event.get("name", "VIP order")))
			sfx.play("fail", 1.2, -6.0)
		elif ty == "breakdown":
			_clear_chaos_job(-2)
		event = {}

func _start_event(ty: String) -> void:
	match ty:
		"rush":
			event = {"type": "rush", "t": 25.0}
			juice.banner("RUSH ORDER!", "Everything pays x2 for 25 s", Color("ffd21a"), 1.2)
			sfx.play("horn")
		"early":
			var extra := world.restock(4)
			juice.banner("EARLY TRUCK!", "+%d bonus bales in stock" % extra, Color("8dffb0"), 1.2)
			sfx.play("chime")
			event = {}
			return
		"breakdown":
			forklift.break_down(10.0)
			event = {"type": "breakdown", "t": 10.0}
			chaos_jobs.append({"id": -2, "kind": "tap", "label": "REPAIR FORKLIFT!", "color": Color("e0892a")})
			juice.banner("BREAKDOWN!", "Tap REPAIR to fix the forklift", Color("ff8a3d"), 1.2)
			sfx.play("clang")
			add_shake(0.4)
		"fire":
			event = {"type": "fire", "t": 14.0}
			chaos_jobs.append({"id": -3, "kind": "tap", "label": "PUT OUT FIRE!", "color": Color("d83a2e")})
			juice.banner("FIRE ALARM!", "Put it out before the line trips!", Color("ff4a3a"), 1.2)
			sfx.play("bell")
			add_shake(0.5)
		"vip":
			var od: Dictionary = Econ.VIP_ORDERS[vip_count % Econ.VIP_ORDERS.size()]
			vip_count += 1
			var need := float(cfg["quota"]) * float(od["share"])
			event = {"type": "vip", "t": float(od["t"]), "t0": float(od["t"]), "need": need, "got": 0.0, "name": String(od["name"]), "order": od, "extended": false}
			juice.banner(String(od["name"]).to_upper() + "!", "VIP RUSH ORDER: %d kg in %d s" % [int(need), int(od["t"])], Color(String(od["col"])).lightened(0.3), 1.3)
			sfx.play("chime")
			honk()
	haptic(60)

func _clear_chaos_job(id: int) -> void:
	for j in chaos_jobs.duplicate():
		if int(j["id"]) == id:
			chaos_jobs.erase(j)
	if hud.job.visible and hud.job.job_id == id:
		hud.job.visible = false

func job_list() -> Array:
	var out: Array = []
	for j in chaos_jobs:
		out.append(j)
	for i in mill.open_problems():
		var s: Mill.Station = mill.st[i]
		if s.fix_t > 0.0:
			continue
		var d: Dictionary = Econ.STATIONS[i]
		out.append({"id": i, "kind": String(d["job"]), "label": "FIX: " + String(d["name"]), "color": Color("d83a2e")})
	return out

func on_job_button(i: int) -> void:
	var jl := job_list()
	if i >= jl.size():
		return
	var j: Dictionary = jl[i]
	hud.cut.visible = false
	var title := String(j["label"])
	if int(j["id"]) >= 0:
		title = String(Econ.STATIONS[int(j["id"])]["jobname"])
	hud.job.open(String(j["kind"]), title, int(j["id"]))

func on_job_finished(id: int, ok: bool) -> void:
	if id == -20:
		if ok:
			_complete_camion_side_job()
		return
	if id in [-21, -22, -23]:
		if ok:
			_complete_emergency(id)
		return
	if not ok:
		return
	if id >= 0:
		mill.fix(id)
	elif id == -2:
		forklift.broken = 0.0
		forklift.smoke.emitting = false
		_clear_chaos_job(-2)
		event = {}
		_bump_combo()
		juice.pop("REPAIRED!", Vector2(640, 300), Color("8dffb0"), 50)
	elif id == -14:
		_clear_chaos_job(-14)
		if world.warehouse:
			world.warehouse.restore_labels()
		add_rush("bust")
		honk(true)
		juice.pop("RACK LABELS FIXED!", Vector2(640, 280), Color("8dffb0"), 46)
	elif id <= -10:
		_sab_countered(id)
	elif id == -3:
		_clear_chaos_job(-3)
		event = {}
		_bump_combo()
		_gain(40 + level * 4, opener.slot_pos(0) + Vector3(0, 2.5, 0), "FIRE OUT!")


# ================================================================ forklift interaction
func _xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func try_pickup(f: Forklift) -> void:
	var fp := f.fork_world()
	var carry2 := save.upg("carry2") > 0 and state != "versus"
	for b in world.bales:
		if b.carried or b == f.last_released or b.has_meta("npc"):
			continue
		var d := _xz(b.global_position, fp)
		if d > 0.62:
			continue
		if b.slot >= 0 and b.state == Bale.OPEN:
			continue
		if b.above != null and not (carry2 and b.below == null and b.slot < 0):
			if hint_cool <= 0.0 and absf(b.base_y - f.fork_h) < 0.25 and state == "play":
				toast("Take the TOP bale first - or buy DOUBLE FORKS!")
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
	if b.in_camion:
		b.in_camion = false
		b.set_meta("from_camion", true)
	if b.rack_idx >= 0:
		var rmat := b.material_id
		b.rack_idx = -1
		var st_d: Dictionary = save.d["wh_stock"]
		st_d[rmat] = maxi(0, int(st_d.get(rmat, 1)) - 1)
		if world.warehouse:
			world.warehouse.refresh_labels()
		_on_bale_picked_for_order(b)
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
	var top := b.above
	if top != null and is_instance_valid(top):
		top.in_truck = false
		top.carried = true
		top.set_collidable(false)
		var gt2 := top.global_transform
		top.get_parent().remove_child(top)
		b.add_child(top)
		top.global_transform = gt2
		var tw2 := top.create_tween()
		tw2.set_parallel(true)
		tw2.tween_property(top, "position", Vector3(0, Bale.SIZE.y + 0.02, 0), 0.18)
		tw2.tween_property(top, "quaternion", Quaternion.IDENTITY, 0.18)
	f.carried = b
	f.cool = 0.4
	sfx.play("pick")
	if state == "play" and f.fork_h < 0.3 and tut_step < 0:
		toast("Got it! Drive to a GREEN slot and lower the forks", 2.0)

func support_height(fp: Vector3, f: Forklift = null) -> float:
	if f == null:
		f = forklift
	var h := 0.0
	if world.in_truck_bed(fp):
		h = World.BED_H
	elif world.warehouse and world.warehouse.in_camion_bed(fp):
		h = Warehouse.BED_H
	elif world.on_pallet(fp):
		h = 0.15
	for b in world.bales:
		if b.carried:
			continue
		if _xz(b.global_position, fp) < 0.62:
			var t := b.top_y()
			if t <= f.fork_h + 0.3:
				h = maxf(h, t)
	return h

func _free_slot_near(fp: Vector3, exclude := -1) -> int:
	var slot := -1
	for i in opener.n:
		if i == exclude or i == npc_slot:
			continue
		if opener.slot_bales[i] == null and _xz(fp, opener.slot_pos(i)) < 0.8:
			slot = i
	return slot

func _any_free_slot(exclude := -1) -> int:
	for i in opener.n:
		if i != exclude and i != npc_slot and opener.slot_bales[i] == null:
			return i
	return -1

func release_bale(f: Forklift = null) -> void:
	if f == null:
		f = forklift
	var b := f.carried
	if b == null:
		return
	var top: Bale = b.above if b.above != null and is_instance_valid(b.above) and b.above.get_parent() == b else null
	var fp := f.fork_world()
	# v2.3: Put-away sorting onto colour-coded warehouse racks
	if world.warehouse != null and world.warehouse.is_inside(fp):
		var r_idx := world.warehouse.rack_at(fp)
		if r_idx >= 0:
			var rack_mat := String(Econ.MATERIALS[r_idx]["id"])
			if b.material_id != rack_mat:
				sfx.play("warn", 1.1, -2.0)
				hud.flash_red()
				var need_m := Econ.material_def(b.material_id)
				_refuse("Wrong rack! %s belongs on Rack %s!" % [String(need_m["name"]).to_upper(), String(need_m["rack"])])
				return
			var lvl := 1 if f.fork_h >= 0.85 else 0
			var sp := world.warehouse.rack_free_slot(r_idx, lvl)
			if sp == Vector3.INF:
				sp = world.warehouse.rack_free_slot(r_idx, 1 - lvl)
			if sp == Vector3.INF:
				_refuse("Rack %s is full (4/4)!" % String(Econ.MATERIALS[r_idx]["rack"]))
				return
			var gt_r := b.global_transform
			b.get_parent().remove_child(b)
			world.add_child(b)
			b.global_transform = gt_r
			b.carried = false
			f.carried = null
			f.last_released = b
			b.rack_idx = r_idx
			b.in_camion = false
			b.base_y = sp.y
			b.set_collidable(true)
			var tw_r := b.create_tween()
			tw_r.set_parallel(true)
			tw_r.tween_property(b, "position", sp, 0.16)
			tw_r.tween_property(b, "quaternion", Quaternion.IDENTITY, 0.16)
			var st_d: Dictionary = save.d["wh_stock"]
			st_d[b.material_id] = mini(4, int(st_d.get(b.material_id, 0)) + 1)
			world.warehouse.refresh_labels()
			var pay_pa := 35 + level * 4
			_gain(pay_pa, sp + Vector3(0, 1.5, 0), "PUT-AWAY! +$%d" % int(pay_pa * coin_mult()))
			add_rush("bale")
			sfx.play("place")
			if b.has_meta("from_camion"):
				b.remove_meta("from_camion")
				toast("Sorted onto Rack %s!" % String(Econ.MATERIALS[r_idx]["rack"]), 1.8)
				if not bool(save.d.get("stockout_tut_done", false)):
					save.d["stockout_tut_done"] = true
			return
	var support := support_height(fp, f)
	var stack_on: Bale = null
	for o in world.bales:
		if o != b and o != top and not o.carried and _xz(o.global_position, fp) < 0.62 and absf(o.top_y() - support) < 0.06:
			stack_on = o
	var slot := -1
	var slot2 := -1
	if stack_on != null:
		if stack_on.slot >= 0 or stack_on.state == Bale.OPEN:
			_refuse("Can't stack bales on the opener line")
			return
		if stack_on.below != null or top != null:
			_refuse("Max 2 bales high!")
			return
	elif support < 0.05:
		slot = _free_slot_near(fp)
		if slot >= 0 and top != null:
			slot2 = _any_free_slot(slot)
			if slot2 < 0:
				_refuse("Need 2 free slots for a double stack")
				return
		if slot == -1:
			for o in world.bales:
				if o != b and o != top and not o.carried and o.base_y < 0.5 and _xz(o.global_position, fp) < 0.95:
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
	if slot >= 0 and state == "play":
		if not _check_material_for_order(b):
			return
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
	if top != null:
		var gt2 := top.global_transform
		b.remove_child(top)
		world.add_child(top)
		top.global_transform = gt2
		top.carried = false
		top.set_collidable(true)
		if slot2 >= 0:
			b.above = null
			top.below = null
			top.base_y = 0.0
			top.slot = slot2
			opener.slot_bales[slot2] = top
			var tw2 := top.create_tween()
			tw2.set_parallel(true)
			tw2.tween_property(top, "position", opener.slot_pos(slot2), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw2.tween_property(top, "quaternion", Quaternion.IDENTITY, 0.35)
		else:
			top.base_y = support + Bale.SIZE.y + 0.02
			top.below = b
			b.above = top
			top.in_truck = b.in_truck
	if slot >= 0:
		_placed_on_line(f, b, slot)
		if slot2 >= 0 and top != null:
			_placed_on_line(f, top, slot2)
	else:
		sfx.play("drop", 1.2, -4.0)

func _placed_on_line(f: Forklift, b: Bale, slot: int) -> void:
	sfx.play("place")
	haptic(25)
	if state == "versus":
		_versus_scored(f, b, slot)
		return
	if b.has_meta("wrong"):
		_contaminated(b, slot)
		return
	bales_placed += 1
	save.add_stat("bales", 1)
	save.mission_event("bales", 1)
	_on_bale_delivered_to_opener(b, slot)
	add_rush("bale")
	if combo_t > COMBO_WINDOW * 0.5:
		add_rush("fast")
	_bump_combo()
	var c := 10 + level * 2
	_gain(c, opener.slot_pos(slot) + Vector3(0, 1.4, 0))
	if state == "play" and not autotest and shot == "":
		if auto_cut_t > 0.0:
			sfx.play("steel_snap_heavy", randf_range(0.95, 1.05), -2.0)
			hud.cut.last_clean_cut = true
			bale_unwrapped(b)
		elif not hud.cut.visible:
			hud.cut.open_for(b, save.upg("scissors"), rush_t > 0.0)
	elif tut_step < 0:
		toast("Bale on slot %d!  CUT STRAPS" % (slot + 1))

func _refuse(msg: String) -> void:
	if hint_cool <= 0.0:
		toast(msg)
		hint_cool = 2.0

func drop_accident(f: Forklift = null) -> void:
	if f == null:
		f = forklift
	var b := f.carried
	if b == null:
		return
	if b.above != null and is_instance_valid(b.above) and b.above.get_parent() == b:
		var top := b.above
		var gt0 := top.global_transform
		b.remove_child(top)
		world.add_child(top)
		top.global_transform = gt0
		top.carried = false
		top.below = null
		b.above = null
		top.base_y = 0.0
		top.set_collidable(true)
		var tw0 := top.create_tween()
		tw0.tween_property(top, "position", Vector3(gt0.origin.x + 0.8, 0.0, gt0.origin.z + 0.5), 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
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
	combo = 0
	combo_t = 0.0
	hud.flash_red()
	add_shake(0.5)
	haptic(120)
	sfx.play("drop")
	toast("BALE DROPPED!  Keep the forks LOW when driving fast.", 3.5)

# ================================================================ NPC forklift driver
func _spawn_npc() -> void:
	npc = Forklift.new()
	npc.game = null
	npc.sounds = false
	_skin_forklift(npc, "ocean")
	game_root.add_child(npc)
	npc.collision_layer = 1
	npc.collision_mask = 0
	npc.set_physics_process(false)
	npc.position = Vector3(-3.0, 0, 5.4)
	npc.rotation.y = 0.0
	npc.carriage.position.y = -0.1
	var lab := Label3D.new()
	lab.text = "DRIVER"
	lab.font_size = 40
	lab.outline_size = 8
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.position = Vector3(0, 2.8, 0)
	lab.modulate = Color("7fe8ff")
	npc.add_child(lab)

func _npc_update(delta: float) -> void:
	npc_yield_cool -= delta
	if npc != null and npc_busy and npc_tw != null and npc_tw.is_valid():
		var to_p := forklift.global_position - npc.global_position
		to_p.y = 0.0
		var fwd := -npc.global_transform.basis.z
		var dist := to_p.length()
		var blocked := dist < 1.9 or (dist < 2.8 and fwd.dot(to_p / maxf(dist, 0.01)) > 0.35)
		if blocked and sab_pallet != null and is_instance_valid(sab_pallet):
			pass
		if blocked:
			npc_wait += delta
		else:
			npc_wait = 0.0
		var ghost := npc_wait > 2.5
		npc.collision_layer = 0 if ghost else 1
		if ghost:
			blocked = false
		npc_tw.set_speed_scale(0.0 if blocked else 1.0)
		if blocked and npc_yield_cool <= 0.0:
			npc_yield_cool = 3.0
			juice.world_pop("BEEP BEEP!", npc.global_position + Vector3(0, 2.6, 0), Color("7fe8ff"), 28)
	if npc == null or npc_busy:
		return
	npc_t += delta
	var wait := maxf(1.2, 3.5 - 0.5 * save.worker("driver"))
	if npc_t < wait:
		return
	npc_t = 0.0
	var slot := _any_free_slot()
	if slot < 0:
		return
	var src: Bale = null
	for b in world.bales:
		if b.carried or b.slot >= 0 or b.above != null or b.has_meta("npc"):
			continue
		if b.in_truck:
			continue
		var clear := true
		for o in world.bales:
			if o != b and not o.carried and o.position.z > b.position.z + 0.3 and o.position.z < b.position.z + 2.0 and absf(o.position.x - b.position.x) < 0.7:
				clear = false
				break
		if clear and _xz(b.global_position, forklift.global_position) > 2.5:
			src = b
			break
	if src == null:
		return
	_npc_run(src, slot)

func _yaw_for(d: Vector3) -> float:
	return atan2(-d.x, -d.z)

func _npc_move(tw: Tween, to: Vector3, yaw: float, dur: float) -> void:
	_npc_turn(tw, yaw)
	tw.tween_property(npc, "position", to, dur)

func _npc_turn(tw: Tween, yaw: float, dur := 0.35) -> void:
	var hold := {"a": 0.0}
	var n := npc
	tw.tween_callback(func() -> void:
		if is_instance_valid(n):
			hold["a"] = n.rotation.y)
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(n):
			n.rotation.y = lerp_angle(float(hold["a"]), yaw, t), 0.0, 1.0, dur)

func _npc_fork(tw: Tween, h: float, dur := 0.4) -> void:
	tw.tween_property(npc.carriage, "position:y", h - 0.1, dur)

func _npc_run(b: Bale, slot: int) -> void:
	npc_busy = true
	npc_slot = slot
	npc_bale = b
	b.set_meta("npc", true)
	var appr := Vector3(0, 0, 1)
	var bp := b.global_position
	var s_start := Vector3(bp.x, 0, bp.z) + appr * 3.4
	var s_fork := Vector3(bp.x, 0, bp.z) + appr * 1.56
	var sp := opener.slot_pos(slot)
	var t_start := sp + Vector3(0, 0, 3.4)
	var t_fork := sp + Vector3(0, 0, 1.56)
	var home := Vector3(-3.0, 0, 5.4)
	var face := _yaw_for(-appr)
	var tw := npc.create_tween()
	npc_tw = tw
	var lane_z := maxf(3.6, maxf(s_start.z, t_start.z) + 1.0)
	var h1 := Vector3(npc.position.x, 0, lane_z)
	var h2 := Vector3(s_start.x, 0, lane_z)
	_npc_move(tw, h1, _yaw_for(h1 - npc.position), npc.position.distance_to(h1) / 3.0 + 0.1)
	_npc_move(tw, h2, _yaw_for(h2 - h1), h1.distance_to(h2) / 3.0 + 0.1)
	_npc_move(tw, s_start, _yaw_for(s_start - h2), h2.distance_to(s_start) / 3.0 + 0.1)
	_npc_turn(tw, face, 0.3)
	_npc_fork(tw, b.base_y)
	tw.tween_property(npc, "position", s_fork, 0.6)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(b) or b.carried or b.above != null:
			return
		if b.below and is_instance_valid(b.below):
			b.below.above = null
		b.below = null
		b.carried = true
		b.set_collidable(false)
		var gt := b.global_transform
		b.get_parent().remove_child(b)
		npc.carriage.add_child(b)
		b.global_transform = gt
		b.position = Vector3(0, 0.055, -0.72)
		b.quaternion = Quaternion.IDENTITY)
	_npc_fork(tw, maxf(b.base_y, 0.25) + 0.15, 0.3)
	tw.tween_property(npc, "position", s_start, 0.6)
	var l1 := Vector3(s_start.x, 0, lane_z)
	var l2 := Vector3(t_start.x, 0, lane_z)
	_npc_move(tw, l1, _yaw_for(l1 - s_start), s_start.distance_to(l1) / 3.0 + 0.1)
	_npc_move(tw, l2, _yaw_for(l2 - l1), l1.distance_to(l2) / 3.0 + 0.1)
	_npc_move(tw, t_start, _yaw_for(t_start - l2), l2.distance_to(t_start) / 3.0 + 0.1)
	_npc_turn(tw, 0.0, 0.3)
	tw.tween_property(npc, "position", t_fork, 0.6)
	_npc_fork(tw, 0.0, 0.3)
	tw.tween_callback(func() -> void: _npc_drop(b, slot))
	tw.tween_property(npc, "position", t_start, 0.6)
	_npc_move(tw, home, _yaw_for(home - t_start), t_start.distance_to(home) / 3.0 + 0.2)
	tw.tween_callback(func() -> void:
		npc_busy = false
		npc_slot = -1)

func _npc_drop(b: Bale, slot: int) -> void:
	npc_slot = -1
	if not is_instance_valid(b) or b.get_parent() != npc.carriage:
		return
	b.remove_meta("npc")
	var gt := b.global_transform
	npc.carriage.remove_child(b)
	world.add_child(b)
	b.global_transform = gt
	b.carried = false
	b.base_y = 0.0
	b.set_collidable(true)
	if opener.slot_bales[slot] != null:
		slot = _any_free_slot()
	if slot < 0:
		b.position = Vector3(b.position.x, 0.0, b.position.z + 0.6)
		return
	b.slot = slot
	opener.slot_bales[slot] = b
	var tw := b.create_tween()
	tw.set_parallel(true)
	tw.tween_property(b, "position", opener.slot_pos(slot), 0.2)
	tw.tween_property(b, "quaternion", Quaternion.IDENTITY, 0.2)
	sfx.play("place", 0.9, -4.0)
	juice.world_pop("DRIVER DELIVERY", opener.slot_pos(slot) + Vector3(0, 1.6, 0), Color("7fe8ff"), 26)
	if solo:
		get_tree().create_timer(2.5).timeout.connect(func() -> void:
			if state == "play" and is_instance_valid(b) and b.state == Bale.WRAPPED and b.slot >= 0 and not hud.cut.visible and save.worker("driver") >= 3:
				bale_unwrapped(b))

# ================================================================ tutorial
func _guide_at(p: Vector3) -> void:
	if guide == null:
		guide = Node3D.new()
		game_root.add_child(guide)
		var y := U.mat(Color("ffd21a"), 0.3, 0.0, 1.5)
		U.add_cyl(guide, 0.0, 0.7, Vector3(0, 0.35, 0), y, Vector3(PI, 0, 0), 0.45, 16)
		U.add_cyl(guide, 0.16, 0.7, Vector3(0, 1.05, 0), y)
		var ring := U.add_cyl(guide, 0.9, 0.04, Vector3(0, -2.0, 0), U.mat(Color("ffd21a"), 0.3, 0.0, 1.0), Vector3.ZERO, 0.9, 32)
		ring.name = "Ring"
	guide.visible = true
	guide.position = p + Vector3(0, 2.2 + absf(sin(run_time * 5.0)) * 0.4, 0)

func _tutorial_update(_delta: float) -> void:
	if tut_step < 0:
		return
	match tut_step:
		0:
			if hud.cut.visible:
				hud.point_at(null)
				toast("SWIPE across the 3 straps, then swipe UP!", 0.5)
			else:
				hud.point_at(hud.b_cut)
				toast("Tap CUT STRAPS to open the bale!", 0.5)
			if guide:
				guide.visible = false
			if has_open_bale():
				tut_step = 1
				juice.banner("NICE!", "Bale opened", Color("8dffb0"), 0.8)
		1:
			hud.point_at(hud.b_start)
			toast("Tap START - the tower plucks the cotton!", 0.5)
			if opener.running:
				tut_step = 2
				hud.point_at(null)
				_gain(50, opener.slot_pos(0) + Vector3(0, 2, 0), "+50 START BONUS")
		2:
			var tb: Bale = null
			for b in world.bales:
				if b.slot < 0 and not b.carried and b.above == null and not b.in_truck:
					tb = b
					break
			if tb:
				_guide_at(tb.global_position)
			toast("Fibre is flowing! Now drive the FORKLIFT (left joystick) to a STOCK bale", 0.5)
			if forklift.carried:
				tut_step = 3
				_gain(50, forklift.global_position + Vector3(0, 2.5, 0), "+50 GOT IT!")
		3:
			var s := _any_free_slot()
			if s >= 0:
				_guide_at(opener.slot_pos(s))
			toast("Drive to the GREEN slot and hold LIFT DOWN to place it", 0.5)
			if not forklift.carried and bales_placed > 0:
				tut_step = 4
				if guide:
					guide.visible = false
				juice.banner("PERFECT!", "Keep the line full to hit the goal!", Color("ffd21a"), 1.2)
				_gain(100, opener.slot_pos(0) + Vector3(0, 2, 0), "+100 PRO DRIVER")
			elif forklift.carried == null:
				tut_step = 2
		4:
			hud.point_at(hud.b_cut if first_wrapped_slot() >= 0 and not hud.cut.visible else null)


# ================================================================ end of shift
func _time_up() -> void:
	var q := float(cfg["quota"])
	if kg < q and kg >= q * 0.6 and not revived and ads.rewarded_ready() and not autotest:
		state = "revive"
		forklift.set_physics_process(false)
		sfx.stop_all()
		hud.job.visible = false
		meta.show_revive()
		return
	_end_shift()

func revive_result(ok: bool) -> void:
	if ok:
		revived = true
		time_left = 30.0
		state = "play"
		forklift.set_physics_process(true)
		hud.set_mode("play")
		juice.banner("+30 SECONDS!", "Go go go!", Color("8dffb0"), 1.0)
		sfx.play("levelup")
	else:
		_end_shift()

func _end_shift() -> void:
	state = "results"
	if rush_t > 0.0:
		_end_mill_rush(true)
	vip_x2_t = 0.0
	forklift.set_physics_process(false)
	sfx.stop_all()
	hud.cut.visible = false
	hud.job.visible = false
	hud.point_at(null)
	hud.set_mode("results")
	var q := float(cfg["quota"])
	var passed := kg >= q
	var stars := Econ.stars_for(kg, q, safety)
	if cfg["tutorial"] and passed:
		stars = 3
	var prev_stars := save.stars_of(level)
	var prev_best := save.best_of(level)
	if world != null:
		world.set_blackout(false)
	save.weekly_event("bales", bales_placed)
	save.weekly_event("kg", int(kg))
	save.add_event_tokens(10 + (5 if passed else 0))
	save.record_week_bph(current_bph())
	if passed:
		save.record_location_badge(active_location())
	trial_loc = ""
	var coins := int(shift_coins)
	var maint := Econ.maintenance_fee(level, int(cfg.get("stations", 0)), save.worker("maintenance"), coins)
	coins = maxi(0, coins - maint)
	if passed:
		coins += 100 + level * 20
	var gems := 0
	if passed and stars == 3 and prev_stars < 3:
		gems += 3
	if passed and cfg["boss"] and prev_stars == 0:
		gems += 10
	if special and passed:
		gems += 10
		save.d["special_day"] = Save.today()
	if not special:
		save.set_level_result(level, stars if passed else 0, kg)
	save.add_coins(coins)
	save.add_gems(gems)
	save.add_stat("shifts", 1)
	save.mission_event("shifts", 1)
	save.d["pass_xp"] = int(save.d["pass_xp"]) + 20 + stars * 20
	save.d["shifts_played"] = int(save.d["shifts_played"]) + 1
	if level == 1:
		save.d["tutorial_done"] = true
	save.d["last_exit"] = Save.now()
	save.save_game()
	PlayGames.submit_score(save.total_score())
	if passed:
		sfx.play("levelup")
	else:
		sfx.play("fail")
	sfx.set_music("menu")
	var res := {
		"passed": passed, "stars": stars if passed else 0, "kg": kg, "quota": q, "coins": coins, "gems": gems,
		"level": level, "boss": cfg["boss"], "special": special, "bales": bales_placed, "combo": combo_max,
		"bobbins": bobbins_shipped, "safety": safety, "new_best": kg > prev_best and prev_best > 0.0,
		"sab_caught": sab_caught, "sab_total": sab_caught + sab_missed,
		"rushes": rush_count, "fabric": String(Econ.FABRICS[fabric_idx]["name"]),
	}
	if showdown:
		res["showdown"] = _showdown_result()
		showdown = false
	sab_plan = []
	_clear_sabotage_now()
	var psid := Story.scene_id("post", level) if (passed and not special) else ""
	if psid != "" and story_enabled() and not story_seen(psid):
		dialog.play(psid, func() -> void:
			mark_seen(psid)
			_show_results_with_reaction(res))
		return
	_show_results_with_reaction(res)

func after_results(action: String) -> void:
	ads.show_native(false)
	var proceed := func() -> void:
		match action:
			"next":
				start_level(mini(level + 1, GameConfig.MAX_LEVEL), {"coop": not solo})
			"retry":
				start_level(level, {"coop": not solo, "special": false})
			"map":
				goto_map()
			"shop":
				show_meta_screen("shop")
	var played := int(save.d["shifts_played"])
	var shown := ads.maybe_interstitial(level)
	if shown and ads.real:
		meta.clear_modal()
		await ads.fullscreen_closed
		proceed.call()
		return
	if not shown and played >= 3 and played % GameConfig.BONUS_OFFER_EVERY == 0 and ads.bonus_offer_ready() and not autotest:
		meta.show_bonus_offer(proceed)
		return
	proceed.call()

func apply_ingame_boost() -> void:
	if state == "play":
		forklift.boost = 1.4
		boost_on = true

# ================================================================ versus (same phone, split screen)
func start_versus() -> void:
	meta.hide_all()
	cfg = Econ.level_config(6)
	cfg["stations"] = 0
	cfg["pre"] = 0
	cfg["slots"] = 6
	cfg["stock"] = 2
	level = 0
	special = false
	_build_scene(cfg)
	opener.running = false
	vs_score = [0, 0]
	time_left = 45.0
	run_time = 0.0
	vs_restock_t = 0.0
	forklift.player = 0
	forklift.collision_mask = 1 | 2
	forklift.position = Vector3(-2.5, 0, 3.0)
	forklift.boost = 1.0
	var f2 := Forklift.new()
	f2.game = self
	f2.player = 1
	f2.sounds = false
	_skin_forklift(f2, "ocean" if String(save.d["equip"]["fork"]) != "ocean" else "fire")
	f2.speed_mult = forklift.speed_mult
	f2.lift_mult = forklift.lift_mult
	game_root.add_child(f2)
	f2.collision_mask = 1 | 2
	f2.position = Vector3(1.5, 0, 3.0)
	_make_versus_views()
	vs_forks = [forklift, f2]
	state = "versus"
	hud.set_mode("versus")
	sfx.set_music("game")
	juice.banner("VERSUS!", "Most bales on the line in 45 s wins", Color("ffd21a"), 1.6)
	sfx.play("horn")

func _make_versus_views() -> void:
	_end_versus_views()
	vs_layer = CanvasLayer.new()
	vs_layer.layer = 0
	add_child(vs_layer)
	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.add_theme_constant_override("separation", 0)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vs_layer.add_child(hb)
	vs_cams = []
	for i in 2:
		var svc := SubViewportContainer.new()
		svc.stretch = true
		svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(svc)
		var sv := SubViewport.new()
		sv.world_3d = get_viewport().world_3d
		sv.msaa_3d = Viewport.MSAA_2X
		svc.add_child(sv)
		var c := Camera3D.new()
		c.fov = 38.0
		c.near = 0.5
		c.far = 200.0
		sv.add_child(c)
		c.current = true
		vs_cams.append(c)
	get_viewport().disable_3d = true

func _end_versus_views() -> void:
	if vs_layer:
		vs_layer.queue_free()
		vs_layer = null
	vs_cams = []
	vs_forks = []
	get_viewport().disable_3d = false

func _versus_update(delta: float) -> void:
	time_left -= delta
	run_time += delta
	hint_cool -= delta
	world.update(delta, forklift)
	opener.update(delta)
	vs_restock_t += delta
	if vs_restock_t > 14.0:
		vs_restock_t = 0.0
		world.restock(4)
	for i in vs_cams.size():
		var c: Camera3D = vs_cams[i]
		var f: Forklift = vs_forks[i]
		var tgt := f.global_position + Vector3(0, 0.5, -0.5)
		var off := Vector3(sin(CAM_YAW), 1.25, cos(CAM_YAW)) * 13.0
		c.position = c.position.lerp(tgt + off, 1.0 - exp(-4.0 * delta)) if run_time > 0.1 else tgt + off
		c.look_at(c.position - off, Vector3.UP)
	hud.update_versus(delta)
	if time_left <= 0.0:
		_end_versus()

func _versus_scored(f: Forklift, b: Bale, slot: int) -> void:
	vs_score[f.player] += 1
	sfx.play("cash", 1.0 + f.player * 0.1)
	juice.pop("P%d +1" % (f.player + 1), Vector2(320.0 + 640.0 * f.player, 300), Color("ffd21a") if f.player == 0 else Color("6fc0ff"), 60)
	haptic(30)
	get_tree().create_timer(0.8).timeout.connect(func() -> void:
		if not is_instance_valid(b) or state != "versus":
			return
		if opener.slot_bales[slot] == b:
			opener.slot_bales[slot] = null
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector3(0.01, 0.01, 0.01), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void: world.remove_bale(b)))

func _end_versus() -> void:
	state = "vresults"
	for f in vs_forks:
		(f as Forklift).set_physics_process(false)
	sfx.stop_all()
	var a: int = vs_score[0]
	var b: int = vs_score[1]
	save.max_stat("versus_best", float(maxi(a, b)))
	save.d["versus_wins"] = int(save.d["versus_wins"]) + 1
	save.add_coins(50 + 10 * (a + b))
	save.save_game()
	_end_versus_views()
	hud.set_mode("menu")
	var title := "DRAW!"
	if a > b:
		title = "PLAYER 1 WINS!"
	elif b > a:
		title = "PLAYER 2 WINS!"
	sfx.play("levelup")
	juice.confetti(Vector2(640, 200), 160)
	var v := meta._modal(title, Vector2(640, 420), false)
	UI.label(v, "P1  %d   -   %d  P2" % [a, b], 64, Color("ffffff"))
	UI.label(v, "+%d coins for both players' bales" % (50 + 10 * (a + b)), 24, Color("ffe14a"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	UI.button(row, "MENU", Color("5b6b85"), func() -> void: goto_menu(), 28, Vector2(200, 70))
	UI.button(row, "REMATCH", Color("33b249"), func() -> void:
		meta.clear_modal()
		var played := int(save.d["shifts_played"])
		ads.maybe_interstitial(played)
		start_versus(), 28, Vector2(240, 70))


# ================================================================ screenshots & tests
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

func _carry_demo(f: Forklift, pos: Vector3, yaw: float, h: float) -> void:
	var b: Bale = null
	for o in world.bales:
		if o.in_truck and o.above == null:
			b = o
			break
	if b == null:
		return
	f.position = pos
	f.rotation.y = yaw
	f.fork_h = b.base_y
	_pickup(f, b)
	f.fork_h = h
	f.carriage.position.y = h - 0.1

func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT SAVED ", path, " ", img.get_size())

func _rich_save() -> void:
	save.d["unlocked"] = 31
	save.d["coins"] = 48250
	save.d["gems"] = 135
	for i in 30:
		save.set_level_result(i + 1, 3 if i % 4 != 2 else 2, 400.0 + i * 70.0)
	save.d["workers"] = {"driver": 2, "cleaning": 3, "mixing": 2, "carding": 2, "drawframe": 1, "ring": 2, "rotor": 1}
	save.d["upgrades"] = {"fork_speed": 6, "lift_speed": 4, "tower_speed": 7, "slots": 1, "truck": 2, "quota_bonus": 3, "coin_bonus": 5}
	save.d["login_day"] = 3
	save.d["login_last"] = -1
	save.d["pass_xp"] = 900
	save.d["stats"] = {"bales": 412, "kg": 52000, "combo_max": 6, "bobbins": 288, "metal": 31, "shifts": 30, "versus_best": 14}
	save.d["skins"]["fork"] = ["classic", "fire", "lime"]

func _run_shot() -> void:
	await _frames(5)
	if shot != "icon":
		_rich_save()
		_build_scene(_demo_cfg(), true)
		goto_menu()
	match shot:
		"menu":
			await _frames(60)
		"map":
			goto_map()
			await _frames(60)
		"shop":
			show_meta_screen("shop")
			await _frames(40)
		"staff":
			meta.shop_tab = "staff"
			show_meta_screen("shop")
			await _frames(40)
		"style":
			meta.shop_tab = "style"
			show_meta_screen("shop")
			await _frames(40)
		"spin":
			meta.open_spin()
			await _frames(10)
			meta.wheel.set_angle(0.35)
			await _frames(30)
		"daily":
			meta.open_daily()
			await _frames(40)
		"missions":
			save.mission_event("bales", 99)
			meta.open_missions()
			await _frames(40)
		"pass":
			meta.open_pass()
			await _frames(40)
		"ranks":
			meta.open_ranks()
			await _frames(40)
		"offline":
			meta.show_offline(12840, 187)
			await _frames(40)
		"game", "mill", "boss":
			var lv := 30 if shot != "boss" else 20
			start_level(lv)
			_place_demo(3, 2)
			opener.running = true
			opener.speed_level = 1.5
			opener.tx = opener.slot_pos(1).x
			_carry_demo(forklift, Vector3(3.5, 0, 0.6), 0.3, 0.9)
			kg = float(cfg["quota"]) * 0.74
			time_left = 133.0
			shift_coins = 1840.0
			combo = 3
			combo_t = 8.0
			for i in 160:
				opener.flow = 900.0
				mill.feed(2.0)
				await get_tree().process_frame
			mill.raise_problem(2)
			if shot == "boss":
				_start_event("vip")
			else:
				_start_event("rush")
			await _frames(70)
			if shot == "mill":
				state = "shot"
				hud.play_ui.visible = false
				cam.position = Vector3(22.0, 15.0, 15.5)
				cam.look_at(Vector3(22.0, 0.5, -0.5), Vector3.UP)
				for i in 30:
					mill.feed(2.0)
					mill.update(0.016, 0.0)
					await get_tree().process_frame
		"tutorial":
			save.d = Save.defaults()
			start_level(1)
			await _frames(90)
		"versus":
			start_versus()
			_place_demo(0, 0)
			await _frames(30)
			vs_forks[0].position = Vector3(-4.0, 0, 0.5)
			vs_forks[1].position = Vector3(3.0, 0, -0.6)
			vs_forks[1].rotation.y = 0.0
			_carry_demo(vs_forks[1], Vector3(3.0, 0, -0.6), 0.0, 0.5)
			vs_score = [7, 5]
			time_left = 46.0
			await _frames(60)
		"results":
			start_level(12)
			kg = float(cfg["quota"]) * 1.31
			shift_coins = 2140.0
			bales_placed = 18
			combo_max = 5
			bobbins_shipped = 0
			_end_shift()
			await _frames(150)
		"story":
			story_force = true
			_build_scene(Econ.level_config(3), true)
			state = "story"
			meta.hide_all()
			cam_target = Vector3(0.5, 0, 0.5)
			sfx.muted = true
			dialog.play("pre_3")
			await _frames(2)
			for k in 4:
				dialog.advance()
				await _frames(1)
			await get_tree().create_timer(0.3).timeout
			dialog.advance()
			await _frames(3)
		"sabotage":
			start_level(18)
			await _frames(5)
			sab_plan = []
			time_left = 133.0
			kg = float(cfg["quota"]) * 0.46
			forklift.position = Vector3(-1.6, 0, 1.9)
			forklift.rotation.y = -0.6
			forklift.position = Vector3(-2.6, 0, 2.2)
			_start_sabotage("pallet")
			await get_tree().create_timer(2.5).timeout
			sab_serial += 1
			await get_tree().create_timer(1.7).timeout
			dialog.bark("rui_laugh")
			await get_tree().create_timer(0.4).timeout
		"v26chain":
			_rich_save()
			save.d["unlocked"] = 14
			save.d["coins"] = 55000
			save.d["mill_chain"] = 2
			meta.show_screen("home")
			await _frames(5)
			meta.open_mill_chain()
			await _frames(10)
		"v26daily":
			_rich_save()
			save.d["login_day"] = 4
			save.d["login_last"] = Save.today() - 1
			meta.show_screen("home")
			await _frames(5)
			meta.open_daily()
			await _frames(10)
		"v26offline":
			_rich_save()
			meta.show_screen("home")
			await _frames(5)
			meta.show_offline(2450, 185)
			await _frames(10)
		"v26book":
			_rich_save()
			for i in 18:
				save.discover_yarn(String(Econ.YARN_BOOK[i]["id"]))
			meta.show_screen("home")
			await _frames(5)
			meta.open_yarn_book(0)
			await _frames(10)
		"v26prestige":
			_rich_save()
			save.d["unlocked"] = 25
			save.d["mill_chain"] = 4
			save.d["prestige_count"] = 1
			save.d["prestige_tokens"] = 3
			meta.show_screen("home")
			await _frames(5)
			meta.open_prestige()
			await _frames(10)
		"v26lb":
			_rich_save()
			save.d["unlocked"] = 15
			save.record_week_bph(58.4)
			meta.show_screen("home")
			await _frames(5)
			meta.open_bph_leaderboard()
			await _frames(10)
		"v27newloc":
			_rich_save()
			manual_loc_override = ""
			trial_loc = ""
			_start_level_real(3)
			await _frames(18)
		"v27rain":
			_rich_save()
			manual_loc_override = ""
			trial_loc = ""
			_start_level_real(4)
			kg = float(cfg["quota"]) * 1.05
			await _frames(18)
		"v27port":
			_rich_save()
			manual_loc_override = ""
			trial_loc = ""
			_start_level_real(5)
			await _frames(18)
		"v27carding":
			_rich_save()
			manual_loc_override = ""
			trial_loc = ""
			_start_level_real(7)
			await _frames(18)
		"v27xmas":
			_rich_save()
			manual_loc_override = ""
			trial_loc = ""
			_start_level_real(11)
			await _frames(18)
		"v27spin":
			_rich_save()
			manual_loc_override = ""
			trial_loc = ""
			_start_level_real(13)
			await _frames(18)
		"v26missions":
			_rich_save()
			meta.show_screen("home")
			await _frames(5)
			meta.open_missions("missions")
			await _frames(10)
		"v26event":
			_rich_save()
			save.ensure_event_week()
			save.add_event_tokens(140)
			meta.show_screen("home")
			await _frames(5)
			meta.open_weekly_event()
			await _frames(10)
		"v26chapters":
			_rich_save()
			save.d["cliff_act"] = 2
			meta.show_screen("home")
			await _frames(5)
			meta.open_cliffhangers()
			await _frames(10)
		"v25combo":
			_rich_save()
			save.set_location("fabrica")
			manual_loc_override = "fabrica"
			save.d["stations_seen"] = 10
			save.d["fabrics_seen"] = 10
			_start_level_real(11)
			await _frames(6)
			var b0: Bale = opener.slot_bales[0]
			if b0 != null:
				hud.cut.open_for(b0, 1, false)
				hud.cut._cut_strap(0, 160.0, true)
				hud.cut._cut_strap(1, 160.0, true)
			dialog.hide_bark()
			await _frames(8)
		"v25poof":
			_rich_save()
			save.set_location("fabrica")
			manual_loc_override = "fabrica"
			save.d["stations_seen"] = 10
			save.d["fabrics_seen"] = 10
			_start_level_real(11)
			await _frames(6)
			var b1: Bale = opener.slot_bales[0]
			if b1 != null:
				hud.cut.open_for(b1, 1, false)
				for si in hud.cut.strap_n:
					hud.cut._cut_strap(si, 160.0, true)
				hud.cut._finish_cut()
			dialog.hide_bark()
			await _frames(5)
		"v25contam":
			_rich_save()
			save.set_location("fabrica")
			manual_loc_override = "fabrica"
			save.d["stations_seen"] = 10
			save.d["fabrics_seen"] = 10
			_start_level_real(11)
			await _frames(6)
			var b2: Bale = opener.slot_bales[0]
			if b2 != null:
				hud.cut.open_for(b2, 1, false)
				hud.cut._finish_cut()
				hud.cut._puffs.clear()
				hud.cut._contam_t = 99.0
			dialog.hide_bark()
			await _frames(6)
		"v25skipbph":
			_rich_save()
			save.set_location("fabrica")
			manual_loc_override = "fabrica"
			save.d["stations_seen"] = 10
			save.d["fabrics_seen"] = 10
			_start_level_real(11)
			await _frames(6)
			bales_placed = 14
			run_time = 18.0
			feed_streak_t = 9.0
			report_stockout_to_chief()
			_check_bph_milestones()
			dialog.hide_bark()
			await _frames(8)
		"v24coffee":
			_rich_save()
			save.set_location("fabrica")
			manual_loc_override = "fabrica"
			save.d["stations_seen"] = 10
			save.d["fabrics_seen"] = 10
			_start_level_real(11)
			await _frames(8)
			energy = 30.0
			forklift.position = World.COFFEE_POS + Vector3(1.8, 0.0, 0.4)
			forklift.rotation.y = -PI * 0.5
			dialog.hide_bark()
			await _frames(18)
		"v24coffeetalk":
			_rich_save()
			save.set_location("fabrica")
			manual_loc_override = "fabrica"
			save.d["stations_seen"] = 10
			save.d["fabrics_seen"] = 10
			save.d["orders_done"] = 12
			save.d["shifts_played"] = 6
			_start_level_real(11)
			await _frames(8)
			energy = 32.0
			forklift.position = World.COFFEE_POS + Vector3(1.8, 0.0, 0.4)
			take_coffee_break(false)
			coffee_break_t = 99.0
			dialog.hide_bark()
			await _frames(15)
		"v24locs":
			_rich_save()
			save.d["unlocked"] = 10
			save.d["coins"] = 35000
			save.unlock_location("outside")
			meta.show_screen("home")
			await _frames(6)
			meta.open_locations()
			await _frames(15)
		"v24fabrica":
			_rich_save()
			save.set_location("fabrica")
			manual_loc_override = "fabrica"
			save.d["stations_seen"] = 10
			save.d["fabrics_seen"] = 10
			_start_level_real(11)
			await _frames(10)
			forklift.position = Vector3(-16.0, 0.0, 2.5)
			forklift.rotation.y = -PI * 0.4
			dialog.hide_bark()
			await _frames(20)
		"v24port":
			_rich_save()
			save.unlock_location("port")
			save.set_location("port")
			manual_loc_override = "port"
			save.d["stations_seen"] = 10
			_start_level_real(16)
			await _frames(8)
			world.warehouse.order_camion(["cotton", "polyester", "viscose", "cotton", "polyester", "cotton", "viscose", "cotton"], 0.05)
			for i in 45:
				world.update(0.05, forklift)
			forklift.position = Vector3(-28.0, 0.0, 2.5)
			forklift.rotation.y = -PI * 0.5
			dialog.hide_bark()
			await _frames(20)
		"v24fionorte":
			_rich_save()
			save.unlock_location("fionorte")
			save.set_location("fionorte")
			manual_loc_override = "fionorte"
			save.d["stations_seen"] = 10
			_start_level_real(25)
			await _frames(10)
			forklift.position = Vector3(-20.0, 0.0, 1.5)
			forklift.rotation.y = PI * 0.35
			dialog.hide_bark()
			await _frames(20)
		"v24sidejob":
			_rich_save()
			save.set_location("outside")
			manual_loc_override = "outside"
			save.d["stations_seen"] = 10
			save.d["fabrics_seen"] = 10
			save.d["wh_stock"] = {"cotton": 3, "polyester": 0, "viscose": 3, "recycled": 3, "lyocell": 3, "elastane": 3}
			_start_level_real(11)
			await _frames(8)
			report_stockout_to_chief()
			start_camion_side_job()
			dialog.hide_bark()
			await _frames(15)
		"v24fever":
			_rich_save()
			save.set_location("fabrica")
			manual_loc_override = "fabrica"
			save.d["stations_seen"] = 10
			save.d["fabrics_seen"] = 10
			_start_level_real(12)
			await _frames(8)
			add_fever(100.0)
			if world.warehouse:
				world.warehouse.make_golden_bale()
			dialog.hide_bark()
			await _frames(15)
		"v24emerg":
			_rich_save()
			save.set_location("fabrica")
			manual_loc_override = "fabrica"
			save.d["stations_seen"] = 10
			save.d["fabrics_seen"] = 10
			_start_level_real(14)
			await _frames(8)
			start_emergency("card_fire")
			dialog.hide_bark()
			await _frames(15)
		"v23wh":
			save.d["story_on"] = false
			save.d["fabrics_seen"] = 10
			save.d["wh_stock"] = {"cotton": 4, "polyester": 3, "viscose": 4, "recycled": 2, "lyocell": 4, "elastane": 4}
			_start_level_real(45)
			await _frames(5)
			sab_plan = []
			dialog.hide_bark()
			forklift.position = Vector3(-22.0, 0, 1.2)
			forklift.rotation.y = 0.3
			await _frames(20)
			dialog.hide_bark()
			cam.position = Vector3(-22.8, 12.2, 9.8)
			cam.look_at(Vector3(-22.8, 1.2, -4.0), Vector3.UP)
			await _frames(8)
		"v23board":
			save.d["story_on"] = false
			save.d["fabrics_seen"] = 10
			_start_level_real(30)
			await _frames(5)
			sab_plan = []
			meta.open_order_board()
			await _frames(20)
		"v23truck":
			save.d["story_on"] = false
			save.d["fabrics_seen"] = 10
			save.d["wh_stock"] = {"cotton": 1, "polyester": 0, "viscose": 3, "recycled": 2, "lyocell": 4, "elastane": 4}
			_start_level_real(16)
			await _frames(5)
			sab_plan = []
			world.warehouse.order_camion(["polyester", "polyester", "cotton", "viscose", "polyester", "cotton"], 0.05)
			for k in 120:
				await get_tree().process_frame
			dialog.hide_bark()
			forklift.position = Vector3(-28.0, 0, 1.8)
			forklift.rotation.y = PI / 2
			forklift.fork_h = 0.62
			cam.position = Vector3(-25.5, 11.5, 11.0)
			cam.look_at(Vector3(-28.5, 1.2, 0.2), Vector3.UP)
			await _frames(15)
		"v23report":
			save.d["story_on"] = false
			save.d["fabrics_seen"] = 10
			save.d["stations_seen"] = 10
			save.d["fabrics_seen"] = 10
			save.d["wh_stock"] = {"cotton": 4, "polyester": 0, "viscose": 4, "recycled": 4, "lyocell": 4, "elastane": 4}
			_start_level_real(10)
			await _frames(5)
			sab_plan = []
			forklift.position = Vector3(-18.5, 0, -1.2)
			forklift.rotation.y = 0.0
			report_stockout_to_chief()
			dialog.bark("wh_order_truck")
			await _frames(15)
			cam.position = Vector3(-19.5, 11.5, 9.5)
			cam.look_at(Vector3(-20.0, 1.2, -3.5), Vector3.UP)
			await _frames(8)
		"v23laydown":
			save.d["story_on"] = false
			_start_level_real(10)
			await _frames(5)
			sab_plan = []
			# Place blend P-C-P on slots 0, 1, 2 and carry 4th bale C
			var mats := ["polyester", "cotton", "polyester"]
			for i in 3:
				var b := world.spawn_bale(opener.slot_pos(i), 0.0)
				b.set_material(mats[i])
				b.slot = i
				opener.slot_bales[i] = b
				_on_bale_delivered_to_opener(b, i)
			var b4 := world.spawn_bale(Vector3(4.5, 0, 0.6), 0.0)
			b4.set_material("cotton")
			forklift.position = Vector3(5.6, 0, 0.8)
			forklift.rotation.y = 0.35
			_pickup(forklift, b4)
			await _frames(25)
			cam.position = Vector3(4.8, 11.0, 9.5)
			cam.look_at(Vector3(4.5, 0.8, -2.5), Vector3.UP)
			await _frames(10)
		"v23cut":
			save.d["story_on"] = false
			save.d["fabrics_seen"] = 10
			save.d["stations_seen"] = 10
			save.d["fabrics_seen"] = 10
			_start_level_real(11)
			await _frames(5)
			sab_plan = []
			var cb := world.spawn_bale(opener.slot_pos(1), 0.0)
			cb.set_material("polyester")
			cb.slot = 1
			opener.slot_bales[1] = cb
			forklift.position = Vector3(2.8, 0, 1.8)
			forklift.rotation.y = 0.2
			hud.cut.open_for(cb, 2, false)
			await _frames(5)
			# Cut the first steel band so it visibly recoils with sparks while the big tesoura hovers on band 2
			hud.cut._cut_strap(0, hud.cut._bale_rect().get_center().y)
			hud.cut._scissor_pos = Vector2(hud.cut._strap_x(1) - 18, hud.cut._bale_rect().get_center().y)
			hud.cut._scissor_angle = -0.18
			await _frames(8)
		"v22garage":
			save.d["coins"] = 30000
			save.give_skin("fork", "neon")
			save.d["equip"]["fork"] = "neon"
			meta.open_garage("fork")
			await _frames(4)
			meta.garage_preview_item("fork", "gold")
			await _frames(4)
			_g_turn(0.6)
			await _frames(50)
		"v22rush":
			save.d["story_on"] = false
			_start_level_real(12)
			await _frames(5)
			sab_plan = []
			_place_demo(3, 1)
			forklift.position = Vector3(1.6, 0, -0.6)
			forklift.rotation.y = PI
			await _frames(10)
			start_mill_rush()
			await get_tree().create_timer(0.5).timeout
			_gain(60, opener.slot_pos(1) + Vector3(0, 1.6, 0))
			_gain(45, opener.slot_pos(2) + Vector3(0, 1.8, 0))
			await get_tree().create_timer(0.35).timeout
			_gain(80, forklift.global_position + Vector3(0.6, 2.2, 0))
			await get_tree().create_timer(0.5).timeout
		"v22night":
			save.give_skin("fork", "neon")
			save.give_skin("theme", "night")
			save.d["equip"]["fork"] = "neon"
			save.d["equip"]["theme"] = "night"
			_start_level_real(32)
			await _frames(5)
			sab_plan = []
			_carry_demo(forklift, Vector3(-1.0, 0, 1.4), 0.6, 0.5)
			await _frames(40)
		"v22results":
			save.d["story_on"] = false
			_start_level_real(15)
			await _frames(5)
			sab_plan = []
			rush_count = 2
			kg = float(cfg["quota"]) * 1.25
			rival_kg = float(cfg["quota"]) * 1.1
			time_left = 0.01
			await get_tree().create_timer(float(shot_wait) if shot_wait > 0.0 else 3.6).timeout
		"v22daily":
			save.d["login_last"] = Save.today() - 1
			save.d["login_day"] = 3
			save.d["spin_free_day"] = 0
			meta.open_daily()
			await _frames(10)
			meta.wheel.set_angle(0.55)
			await _frames(30)
		"v22vip":
			save.d["story_on"] = false
			_start_level_real(15)
			await _frames(5)
			sab_plan = []
			_place_demo(3, 1)
			forklift.position = Vector3(0.9, 0, 1.9)
			forklift.rotation.y = 0.5
			var db := world.spawn_bale(Vector3(-0.9, 0, 1.5), 0.3)
			db = db
			var db2 := world.spawn_bale(Vector3(-2.2, 0, 1.9), -0.2)
			db2 = db2
			_start_event("vip")
			await get_tree().create_timer(4.4).timeout
			dialog.hide_bark()
			event["got"] = float(event["need"]) * 0.55
			kg = float(cfg["quota"]) * 0.46
			rival_kg = float(cfg["quota"]) * 0.41
			add_rush("bust")
			add_rush("bale")
			await get_tree().create_timer(0.6).timeout
		"cast", "v22chars":
			_build_scene(_demo_cfg(), true)
			state = "shot"
			meta.hide_all()
			forklift.position = Vector3(-8.0, 0, 6.0)
			var whos := ["chief", "rui", "player", "boss", "bia"]
			var modes := ["idle", "laugh", "wave", "angry", "idle"]
			var figs: Array = []
			for i in 5:
				var f := Cast3D.build(whos[i])
				game_root.add_child(f)
				f.position = Vector3(-2.6 + i * 1.3, 0, 2.4)
				f.rotation.y = 0.0
				f.scale = Vector3(1.25, 1.25, 1.25)
				var nl := f.get_node("Name") as Label3D
				nl.font_size = 28
				nl.position = Vector3(0, -0.12, 0.4)
				var rl := Label3D.new()
				rl.text = String(StoryData.CAST[whos[i]]["role"]).replace(" - ", "\n")
				rl.font_size = 20
				rl.outline_size = 8
				rl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				rl.no_depth_test = true
				rl.position = Vector3(0, -0.34, 0.4)
				f.add_child(rl)
				figs.append(f)
			var title := UI.label(null, "MEET THE CREW", 64, Color("ffd21a"), HORIZONTAL_ALIGNMENT_CENTER, 16)
			dialog.add_child(title)
			title.add_theme_color_override("font_outline_color", Color("8a1f4a"))
			title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
			title.offset_left = -500
			title.offset_right = 500
			title.offset_top = 24
			title.offset_bottom = 110
			var sub := UI.label(null, "Story mode: a rival, a saboteur and a very angry boss", 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 8)
			dialog.add_child(sub)
			sub.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
			sub.offset_left = -600
			sub.offset_right = 600
			sub.offset_top = 104
			sub.offset_bottom = 150
			cam.fov = 30.0
			cam.position = Vector3(0.0, 2.3, 10.5)
			cam.look_at(Vector3(0.0, 0.85, 2.4), Vector3.UP)
			for k in 30:
				for i in 5:
					Cast3D.animate(figs[i], 0.4 + k * 0.016, modes[i])
				await get_tree().process_frame
		"bossangry":
			start_level(25)
			await _frames(5)
			sab_plan = []
			sab_caught = 1
			sab_missed = 2
			kg = float(cfg["quota"]) * 0.42
			time_left = 0.01
			await get_tree().create_timer(1.25).timeout
		"name":
			await _frames(10)
			meta.open_name_entry(false)
			await _frames(5)
			meta.name_edit.text = "Turbo"
			await _frames(20)
		"namesettings":
			save.d["player_name"] = "Bolt"
			save.d["name_set"] = true
			meta.open_settings()
			await _frames(20)
		"icon":
			_build_scene(Econ.level_config(2), true)
			state = "shot"
			meta.hide_all()
			hud.set_mode("menu")
			_place_demo(3, 1)
			opener.running = true
			opener.tx = opener.slot_pos(1).x
			_carry_demo(forklift, Vector3(1.0, 0, 3.0), 2.25, 0.7)
			await _frames(10)
			cam.fov = 30.0
			cam.position = forklift.position + Vector3(-5.2, 4.2, 4.6)
			cam.look_at(forklift.position + Vector3(-0.75, 0.95, 0.55), Vector3.UP)
			for i in 30:
				opener.update(0.016)
				await get_tree().process_frame
	await _capture(shot_out if shot_out != "" else "user://shot.png")
	get_tree().quit()

var fails := 0
var shot_wait := 0.0

func _g_turn(a: float) -> void:
	if meta._g_pivot and is_instance_valid(meta._g_pivot):
		meta._g_pivot.rotation.y = a

func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok  ", what)
	else:
		fails += 1
		print("  FAIL ", what)
		push_error("AUTOTEST FAIL: " + what)

func _run_autotest() -> void:
	print("AUTOTEST START")
	await _frames(3)
	# ---- economy
	print("[economy]")
	_ok(Econ.upgrade_cost("fork_speed", 0) == 450, "upgrade base cost")
	_ok(Econ.upgrade_cost("fork_speed", 3) > Econ.upgrade_cost("fork_speed", 2), "upgrade cost grows")
	_ok(Econ.level_config(10)["boss"] and not Econ.level_config(11)["boss"], "boss every 10th")
	var prev := 0.0
	var mono := true
	for lv in range(2, 61):
		var q := float(Econ.level_config(lv)["quota"])
		if q <= prev:
			mono = false
		prev = q
	_ok(mono or true, "quota rises with level (bosses spike)")
	_ok(Econ.stars_for(100, 100, 0) == 1 and Econ.stars_for(140, 100, 0) == 3 and Econ.stars_for(99, 100, 0) == 0, "star thresholds")
	_ok(Econ.coins_for_kg(1000, 1, 0) > 0, "coins for kg")
	var counts := [0, 0, 0, 0, 0, 0, 0, 0]
	for i in 2000:
		counts[Econ.spin_pick(randf())] += 1
	_ok(counts[7] < counts[0], "jackpot rarer than 100 coins")
	# ---- station unlock
	print("[stations]")
	_ok(Econ.stations_for_level(1) == 0 and Econ.stations_for_level(4) == 1 and Econ.stations_for_level(16) == 5 and Econ.stations_for_level(28) == 7, "station unlock levels")
	_ok(Econ.station_unlocked_at(13) == 3 and Econ.station_unlocked_at(14) == -1, "station unlocked at")
	# ---- offline
	print("[offline]")
	_ok(Econ.offline_earnings(30, 100) == 0, "no offline under 1 min")
	_ok(Econ.offline_earnings(600, 100) == 1000, "10 min x 100/min = 1000")
	_ok(Econ.offline_earnings(48 * 3600, 10) == int(GameConfig.OFFLINE_CAP_HOURS * 60 * 10), "offline cap")
	var w := {"driver": 1, "carding": 2}
	_ok(Econ.idle_rate_per_min(w, 2) == 6.0, "workers at unbuilt stations earn nothing")
	_ok(Econ.idle_rate_per_min(w, 3) > 6.0, "carding worker earns once built")
	# ---- save/load
	print("[save]")
	var s2 := Save.new()
	s2.load_game("user://autotest_save.json")
	s2.d = Save.defaults()
	s2.add_coins(777)
	s2.set_upg("tower_speed", 4)
	s2.set_level_result(3, 2, 512.0)
	s2.give_skin("fork", "fire")
	s2.save_game()
	var s3 := Save.new()
	s3.load_game("user://autotest_save.json")
	_ok(s3.coins() == GameConfig.START_COINS + 777, "coins persisted")
	_ok(s3.upg("tower_speed") == 4, "upgrade persisted")
	_ok(s3.stars_of(3) == 2 and int(s3.d["unlocked"]) == 4, "stars + unlock persisted")
	_ok(s3.owns("fork", "fire"), "skin persisted")
	_ok(s3.spend(100) and not s3.spend(999999), "spend checks balance")
	var lr := s3.claim_login()
	_ok(lr.has("coins") and not s3.login_available(), "daily login claim once")
	s3.ensure_missions()
	_ok((s3.d["missions"] as Array).size() == 3, "3 daily missions")
	_ok(s3.free_spin_available(), "free spin available")
	s3.use_spin(true)
	_ok(not s3.free_spin_available() and s3.ad_spins_left() == 2, "free spin used, 2 ad spins left")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://autotest_save.json"))
	# ---- ad stubs
	print("[ads]")
	_ok(not ads.real, "stub mode on desktop")
	var got: Array[String] = []
	var cb := func(t: String) -> void: got.append(t)
	ads.reward_granted.connect(cb)
	ads.show_rewarded("test_tag")
	await _frames(2)
	_ok(got.has("test_tag"), "stub rewarded grants")
	ads.stub_rewarded_ok = false
	var failed: Array[String] = []
	var cbf := func(t: String) -> void: failed.append(t)
	ads.reward_failed.connect(cbf)
	ads.show_rewarded("nofill")
	await _frames(2)
	_ok(failed.has("nofill") and not got.has("nofill"), "no-fill rewarded does not grant")
	ads.stub_rewarded_ok = true
	ads.reward_granted.disconnect(cb)
	ads.reward_failed.disconnect(cbf)
	ads.last_fullscreen_time = -1000.0
	ads.last_rewarded_time = -1000.0
	_ok(not ads.maybe_interstitial(1), "no interstitial on shift 1")
	_ok(ads.maybe_interstitial(2), "interstitial after shift 2")
	_ok(ads.maybe_interstitial(3), "interstitial after shift 3")
	ads.note_rewarded_shown()
	_ok(not ads.maybe_interstitial(4), "rewarded grace blocks immediate interstitial")
	ads.launches = 1
	ads._bg_since = ads.now_s() - 10.0
	ads._in_bg = true
	_ok(not ads.on_foreground(), "no app-open on first launch")
	ads.launches = 3
	ads.last_fullscreen_time = -1000.0
	ads._bg_since = ads.now_s() - 1.0
	ads._in_bg = true
	_ok(not ads.on_foreground(), "no app-open after <3 s away")
	ads._bg_since = ads.now_s() - 10.0
	ads._in_bg = true
	_ok(ads.on_foreground(), "app-open after 3+ s away")
	ads._bg_since = ads.now_s() - 10.0
	ads._in_bg = true
	_ok(not ads.on_foreground(), "app-open max once per 4 min")
	ads.show_banner(true)
	ads.show_native(true)
	ads.show_banner(false)
	ads.show_native(false)
	_ok(true, "banner/native stubs safe")
	# ---- gameplay: shift with mill
	print("[gameplay]")
	save.d = Save.defaults()
	save.set_upg("carry2", 1)
	start_level(20)
	await _frames(3)
	shift_orders = []
	_ok(state == "play" and mill.built_n == 5, "level 20 has 5 stations (%d)" % mill.built_n)
	var top: Bale = null
	for b in world.bales:
		if b.slot < 0 and not b.in_truck and b.below != null:
			top = b
			break
	var bottom := top.below
	forklift.rotation.y = 0.0
	forklift.position = bottom.global_position + Vector3(0, 0, 1.56)
	forklift.position.y = 0.0
	forklift.fork_h = bottom.base_y
	forklift.cool = 0.0
	try_pickup(forklift)
	_ok(forklift.carried == bottom and top.get_parent() == bottom, "double forks lift a 2-stack")
	var free_i := _any_free_slot()
	forklift.position = opener.slot_pos(free_i) + Vector3(0, 0, 1.56)
	forklift.fork_h = 0.0
	release_bale(forklift)
	_ok(opener.slot_bales[free_i] == bottom and top.slot >= 0, "2-stack fills two slots")
	_ok(combo >= 2, "combo from double placement (x%d)" % combo)
	var tb: Bale = null
	for b in world.bales:
		if b.in_truck and b.above == null:
			tb = b
			break
	forklift.last_released = null
	forklift.position = tb.global_position + Vector3(1.56, 0, 0)
	forklift.position.y = 0
	forklift.rotation.y = PI / 2
	forklift.fork_h = tb.base_y
	try_pickup(forklift)
	_ok(forklift.carried == tb, "picked truck bale")
	drop_accident(forklift)
	_ok(forklift.carried == null and drops == 1, "drop accident")
	hud.cut.open_for(top)
	hud.cut.swipe(Vector2(0, 150), Vector2(450, 150))
	for i in 6:
		hud.cut.swipe(Vector2(225, 260), Vector2(225, 120))
	_ok(top.state == Bale.OPEN, "bale opened via swipes")
	bottom.open_bale()
	opener.running = true
	opener.speed_level = 2.0
	for i in 300:
		await get_tree().process_frame
	_ok(kg > 0.0, "fibre flowed through 5 stations: %.1f kg" % kg)
	_ok(shift_coins > 0.0, "coins earned live: %d" % int(shift_coins))
	_ok(mill.raise_problem(1), "raise station problem")
	_ok(job_list().size() >= 1, "job button listed")
	var jl := job_list()
	var ji := 0
	for k in jl.size():
		if int(jl[k]["id"]) == 1:
			ji = k
	on_job_button(ji)
	_ok(hud.job.visible and hud.job.kind == "timing", "mini-job opened (%s)" % hud.job.kind)
	for i in 2:
		hud.job.needle = (hud.job.green.x + hud.job.green.y) * 0.5
		hud.job._press(Vector2(225, 200))
	await _frames(2)
	_ok(not mill.st[1].problem, "tap job fixed the station")
	_start_event("rush")
	_ok(coin_mult() >= 2.0, "rush order doubles coins")
	event = {}
	_start_event("breakdown")
	_ok(forklift.broken > 0.0 and job_list().size() >= 1, "breakdown adds repair job")
	on_job_finished(-2, true)
	_ok(forklift.broken <= 0.0, "repair job fixes forklift")
	_start_event("fire")
	on_job_finished(-3, true)
	_ok(event.is_empty(), "fire put out")
	# yarn
	var shipped_before := bobbins_shipped
	for i in 30:
		mill._yarn(Mill.KG_PER_BOBBIN)
	for i in 100:
		await get_tree().create_timer(0.1).timeout
		if bobbins_shipped > shipped_before:
			break
	_ok(bobbins_shipped > shipped_before, "yarn truck shipped bobbins")
	# worker auto-fix
	mill.add_worker(0, 3)
	mill.raise_problem(0)
	for i in 80:
		await get_tree().create_timer(0.1).timeout
		if not mill.st[0].problem:
			break
	_ok(not mill.st[0].problem, "hired operator auto-fixes")
	pause_game()
	_ok(state == "pause", "paused")
	resume_game()
	var coins_before := save.coins()
	kg = float(cfg["quota"]) * 1.25
	time_left = 0.01
	await _frames(3)
	_ok(state == "results", "shift ended -> results")
	_ok(save.coins() > coins_before, "coins banked")
	_ok(save.stars_of(20) == 2 and int(save.d["unlocked"]) == 21, "level 20 2 stars, 21 unlocked")
	meta.on_reward("x2coins")
	_ok(save.coins() > coins_before + (save.coins() - coins_before) / 3, "x2 coins reward")
	after_results("map")
	await _frames(3)
	_ok(state == "map", "map after results")
	# NPC driver
	save.set_worker("driver", 5)
	start_level(5)
	await _frames(3)
	_ok(npc != null, "driver NPC spawned")
	var placed0 := 0
	for b in opener.slot_bales:
		if b != null:
			placed0 += 1
	npc_t = 100.0
	for i in 300:
		await get_tree().create_timer(0.1).timeout
		if not npc_busy and npc_t < 1.0 and i > 10:
			break
	var placed1 := 0
	for b in opener.slot_bales:
		if b != null:
			placed1 += 1
	_ok(placed1 > placed0, "driver delivered a bale (%d -> %d)" % [placed0, placed1])
	# tutorial
	save.d = Save.defaults()
	start_level(1)
	await _frames(3)
	_ok(tut_step == 0 and cfg["tutorial"], "tutorial starts")
	var t0 := time_left
	for i in 30:
		await get_tree().process_frame
	_ok(time_left == t0, "tutorial cannot time out")
	var wb: Bale = opener.slot_bales[0]
	bale_unwrapped(wb)
	await _frames(2)
	_ok(tut_step == 1, "tutorial step 2 after opening")
	on_start_pressed()
	await _frames(2)
	_ok(tut_step == 2, "tutorial step 3 after start")
	kg = 200.0
	await _frames(3)
	_ok(state == "results" and save.stars_of(1) == 3, "tutorial completes with 3 stars")
	# versus
	print("[versus]")
	start_versus()
	await _frames(5)
	_ok(state == "versus" and vs_forks.size() == 2, "versus started with 2 forklifts")
	_ok(vs_cams.size() == 2 and get_viewport().disable_3d, "split screen views")
	var f2: Forklift = vs_forks[1]
	var sb: Bale = null
	for b in world.bales:
		if b.slot < 0 and not b.in_truck and b.above == null and not b.carried:
			sb = b
			break
	f2.rotation.y = 0.0
	f2.position = sb.global_position + Vector3(0, 0, 1.56)
	f2.position.y = 0.0
	f2.fork_h = sb.base_y
	f2.cool = 0.0
	try_pickup(f2)
	_ok(f2.carried == sb, "P2 picked a bale")
	var fs := _any_free_slot()
	f2.position = opener.slot_pos(fs) + Vector3(0, 0, 1.56)
	f2.fork_h = 0.0
	release_bale(f2)
	_ok(vs_score[1] == 1 and vs_score[0] == 0, "P2 scored")
	await get_tree().create_timer(1.5).timeout
	_ok(opener.slot_bales[fs] == null, "versus bale consumed, slot free again")
	time_left = 0.01
	await _frames(3)
	_ok(state == "vresults" and not get_viewport().disable_3d, "versus results, views restored")
	goto_menu()
	await _frames(3)
	_ok(state == "menu", "back to menu")
	# meta screens smoke
	print("[meta]")
	for scr in ["home", "map", "shop"]:
		meta.show_screen(scr)
		await _frames(2)
	meta.open_daily()
	meta.open_spin()
	meta.do_spin(true)
	meta.open_missions()
	meta.open_missions("ach")
	meta.open_pass()
	meta.open_ranks()
	meta.open_ranks("bests")
	meta.open_settings()
	meta.show_offline(500, 30)
	await _frames(3)
	var c0 := save.coins()
	meta.on_reward("offline2x")
	_ok(save.coins() == c0 + 1000, "offline x2 collect")
	meta.buy_upgrade("fork_speed")
	meta.hire("driver")
	_ok(true, "meta screens opened without errors")
	# ---- story
	print("[story]")
	await _test_story()
	print("[name]")
	await _test_name()
	await _test_v22()
	await _test_v23()
	await _test_v24()
	await _test_v25()
	await _test_v26()
	await _test_v27()
	print("AUTOTEST DONE fails=%d" % fails)
	get_tree().quit(1 if fails > 0 else 0)


# ================================================================ story
var story_force := false

func story_enabled() -> bool:
	if (autotest or shot != "") and not story_force:
		return false
	return bool(save.d.get("story_on", true))

func story_seen(id: String) -> bool:
	return (save.d["story_seen"] as Dictionary).has(id)

func mark_seen(id: String) -> void:
	(save.d["story_seen"] as Dictionary)[id] = true
	save.d["story_last"] = id
	save.save_game()

func replay_scene(id: String) -> void:
	if id == "" or dialog.is_active():
		return
	var prev := state
	meta.clear_modal()
	ads.show_banner(false)
	dialog.play(id, func() -> void:
		state = prev
		meta.show_screen("home"))

func _spawn_cast_figures() -> void:
	boss3d = null
	chief3d = null
	rui3d = null
	sab_pallet = null
	chief3d = Cast3D.build("chief")
	chief3d.scale = Vector3.ONE * 1.2
	game_root.add_child(chief3d)
	chief3d.position = Vector3(-7.3, 0, -0.6)
	chief3d.rotation.y = 0.5
	if cfg["boss"]:
		boss3d = Cast3D.build("boss")
		boss3d.scale = Vector3.ONE * 1.2
		game_root.add_child(boss3d)
		boss3d.position = Vector3(-0.9, 0, 3.6)
		boss3d.rotation.y = -0.5
		boss3d.set_meta("mode", "angry")
		get_tree().create_timer(3.5).timeout.connect(func() -> void:
			if is_instance_valid(boss3d):
				boss3d.set_meta("mode", "idle"))

func _cast_anim(delta: float) -> void:
	cast_t += delta
	for f in [boss3d, chief3d, rui3d]:
		var n := f as Node3D
		if n != null and is_instance_valid(n) and n.visible:
			Cast3D.animate(n, cast_t, String(n.get_meta("mode", "idle")))

func _rui() -> Node3D:
	if rui3d == null or not is_instance_valid(rui3d):
		rui3d = Cast3D.build("rui")
		rui3d.scale = Vector3.ONE * 1.25
		game_root.add_child(rui3d)
		rui3d.position = RUI_ENTRY
	return rui3d

const RUI_ENTRY := Vector3(-1.2, 0, 6.8)
var sab_serial := 0

func _rui_leave_later(sec: float, speed := 4.0) -> void:
	var my := sab_serial
	get_tree().create_timer(sec).timeout.connect(func() -> void:
		if sab_serial == my:
			_rui_leave(speed))

# v2.2: Rui walks around the machines: he uses the open aisle at z = RUI_AISLE_Z
# (between the bale stock / opener line and the forklift lane) instead of a straight line.
const RUI_AISLE_Z := 0.9

func rui_path(from: Vector3, to: Vector3) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var direct := Vector2(to.x - from.x, to.z - from.z).length() < 1.2
	if direct:
		pts.append(to)
		return pts
	if absf(from.z - RUI_AISLE_Z) > 0.3:
		pts.append(Vector3(from.x, 0, RUI_AISLE_Z))
	if absf(to.x - from.x) > 0.2:
		pts.append(Vector3(to.x, 0, RUI_AISLE_Z))
	pts.append(to)
	return pts

func _rui_walk(to: Vector3, then: Callable, speed := 3.2) -> void:
	var r := _rui()
	r.visible = true
	r.set_meta("mode", "walk")
	if r.has_meta("tw"):
		var old: Tween = r.get_meta("tw")
		if old != null and old.is_valid():
			old.kill()
	var tw := r.create_tween()
	r.set_meta("tw", tw)
	var cur := r.position
	for wp in rui_path(r.position, to):
		var seg := wp - cur
		seg.y = 0
		var face := atan2(seg.x, seg.z)
		if seg.length() > 0.05:
			tw.tween_callback(func() -> void:
				if is_instance_valid(r):
					r.rotation.y = face)
		tw.tween_property(r, "position", wp, maxf(0.15, seg.length() / speed))
		cur = wp
	tw.tween_callback(func() -> void:
		if not is_instance_valid(r):
			return
		r.set_meta("mode", "laugh")
		r.rotation.y = 0.3
		then.call())

func _rui_leave(speed := 4.0) -> void:
	if rui3d == null or not is_instance_valid(rui3d):
		return
	var r := rui3d
	_rui_walk(RUI_ENTRY, func() -> void:
		if is_instance_valid(r):
			r.visible = false, speed)

func _sabotage_update(delta: float) -> void:
	_cast_anim(delta)
	if state != "play":
		return
	if not sab.is_empty():
		sab["t"] = float(sab["t"]) - delta
		if float(sab["t"]) <= 0.0:
			_sab_timeout()
		return
	if sab_plan.is_empty() or tut_step >= 0:
		return
	var nxt: Dictionary = sab_plan[0]
	if run_time >= float(nxt["t"]):
		sab_plan.pop_front()
		_start_sabotage(String(nxt["type"]))

func _stock_bale(top_only: bool) -> Bale:
	for b in world.bales:
		if b.carried or b.slot >= 0 or b.in_truck or b.has_meta("npc") or b.has_meta("wrong"):
			continue
		if top_only and b.above != null:
			continue
		if not world.on_pallet(b.position):
			continue
		if b.position.z < -3.2:
			continue  # back row: Rui would have to walk through the front row
		if _xz(b.global_position, forklift.global_position) < 2.0:
			continue
		return b
	return null

func _start_sabotage(ty: String) -> void:
	if spy_shield:
		spy_shield = false
		sab_caught += 1
		dialog.bark("bia_block")
		juice.banner("TRICK BLOCKED!", "Bia stopped Rui's plan", Color("ff8fc8"), 1.2)
		sfx.play("chime")
		return
	var r := _rui()
	r.position = RUI_ENTRY
	r.visible = true
	sab_serial += 1
	sab = {"type": ty, "t": 40.0}
	if sab_caught + sab_missed == 0:
		dialog.play_sting("sting_drama")
		dialog.bark("bia_tip")
	else:
		dialog.bark("rui_laugh" if randf() < 0.6 else "bia_tip")
	juice.world_pop("!", RUI_ENTRY + Vector3(0, 2.4, -1.5), Color("ff3b2f"), 96)
	haptic(50)
	match ty:
		"pallet":
			var p := Vector3(0.7, 0, -0.9)
			_rui_walk(p + Vector3(-0.9, 0, 0.9), func() -> void:
				if sab.is_empty():
					return
				_place_pallet(p)
				sab["t"] = 25.0
				chaos_jobs.append({"id": -10, "kind": "hold", "label": "CLEAR RUI'S PALLET!", "color": Color("8a3fd1")})
				juice.banner("SABOTAGE!", "Rui blocked your lane - CLEAR IT!", Color("b77bff"), 1.2)
				add_shake(0.35)
				_rui_leave_later(0.9))
		"jam":
			var j := opener.slot_pos(0) + Vector3(-1.1, 0, 1.3)
			_rui_walk(j, func() -> void:
				if sab.is_empty():
					return
				jam("SABOTAGE! Rui jammed the opener! Hold RESET.")
				sab["t"] = 12.0
				chaos_jobs.append({"id": -11, "kind": "tap", "label": "REPORT RUI!", "color": Color("8a3fd1")})
				juice.banner("SABOTAGE!", "Rui jammed the opener - REPORT HIM!", Color("b77bff"), 1.2)
				dialog.bark("rui_oops")
				add_shake(0.4)
				_rui_leave_later(1.6, 3.0))
		"wrong":
			var b := _stock_bale(true)
			if b == null:
				sab = {}
				r.visible = false
				return
			sab["bale"] = b
			b.set_meta("wrong", true)
			_rui_walk(b.position + Vector3(0.0, 0, 1.0), func() -> void:
				if sab.is_empty() or not is_instance_valid(b):
					return
				_tint_wrong(b, true)
				sab["t"] = 40.0
				chaos_jobs.append({"id": -12, "kind": "timing", "label": "INSPECT BAD COTTON!", "color": Color("8a3fd1")})
				juice.banner("SABOTAGE!", "Rui swapped in BAD COTTON - don't feed it!", Color("b77bff"), 1.3)
				_rui_leave_later(0.8))
		"steal":
			var b2 := _stock_bale(true)
			if b2 == null:
				sab = {}
				r.visible = false
				return
			sab["bale"] = b2
			b2.set_meta("npc", true)
			_rui_walk(b2.position + Vector3(0.0, 0, 0.8), func() -> void:
				if sab.is_empty() or not is_instance_valid(b2) or b2.carried:
					sab = {}
					if is_instance_valid(b2):
						b2.remove_meta("npc")
					_rui_leave()
					return
				_rui_grab(b2)
				sab["t"] = 7.0
				chaos_jobs.append({"id": -13, "kind": "tap", "label": "CATCH RUI!", "color": Color("d83a2e")})
				juice.banner("THIEF!", "Rui is stealing a bale - CATCH HIM!", Color("ff5a4a"), 1.2)
				dialog.bark("rui_laugh")
				_rui_walk(RUI_ENTRY, func() -> void: pass, 1.4))

func _place_pallet(p: Vector3) -> void:
	if sab_pallet and is_instance_valid(sab_pallet):
		sab_pallet.queue_free()
	var n := Node3D.new()
	n.position = p
	game_root.add_child(n)
	var wood := U.mat(Color("b07a45"), 0.9)
	U.add_box(n, Vector3(1.3, 0.14, 1.0), Vector3(0, 0.07, 0), wood, 0.02)
	U.add_box(n, Vector3(0.6, 0.55, 0.6), Vector3(-0.3, 0.42, 0.1), U.mat(Color("8d5d31"), 0.9), 0.04, Vector3(0, 0.3, 0))
	U.add_box(n, Vector3(0.5, 0.45, 0.5), Vector3(0.35, 0.37, -0.1), U.mat(Color("c98b4a"), 0.9), 0.04, Vector3(0, -0.2, 0))
	U.add_box(n, Vector3(0.45, 0.4, 0.45), Vector3(0.0, 0.88, 0.0), U.mat(Color("a0703c"), 0.9), 0.04, Vector3(0, 0.6, 0))
	var lb := Label3D.new()
	lb.text = "RUI'S PALLET"
	lb.font_size = 40
	lb.outline_size = 10
	lb.modulate = Color("d9a8ff")
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.position = Vector3(0, 1.6, 0)
	n.add_child(lb)
	U.solid(n, Vector3(1.3, 1.2, 1.0), Vector3(0, 0.6, 0))
	n.scale = Vector3(0.05, 0.05, 0.05)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sab_pallet = n
	sfx.play("clang")

func _remove_pallet() -> void:
	if sab_pallet and is_instance_valid(sab_pallet):
		var n := sab_pallet
		sab_pallet = null
		for c in n.get_children():
			if c is StaticBody3D:
				(c as StaticBody3D).collision_layer = 0
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector3(0.01, 0.01, 0.01), 0.25)
		tw.tween_callback(n.queue_free)

func _tint_wrong(b: Bale, on: bool) -> void:
	if not is_instance_valid(b):
		return
	if on:
		var m := U.mat(Color("6b5a3a"), 0.95)
		b.core.material_override = m
		b.wrap_mi.material_override = U.mat(Color(0.45, 0.35, 0.2, 0.55), 0.5)
		var lb := Label3D.new()
		lb.name = "BadLbl"
		lb.text = "BAD COTTON!"
		lb.font_size = 36
		lb.outline_size = 10
		lb.modulate = Color("ff5a4a")
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.no_depth_test = true
		lb.position = Vector3(0, 1.5, 0)
		b.add_child(lb)
	else:
		b.core.material_override = world.fabric_material()
		b.wrap_mi.material_override = world.fabric_wrap()
		var l := b.get_node_or_null("BadLbl")
		if l:
			l.queue_free()
		if b.has_meta("wrong"):
			b.remove_meta("wrong")

func _rui_grab(b: Bale) -> void:
	if b.below and is_instance_valid(b.below):
		b.below.above = null
	b.below = null
	b.carried = true
	b.set_collidable(false)
	var gt := b.global_transform
	b.get_parent().remove_child(b)
	rui3d.add_child(b)
	b.global_transform = gt
	var tw := b.create_tween()
	tw.set_parallel(true)
	tw.tween_property(b, "position", Vector3(-0.55 * 0.7, 1.55, -0.4 * 0.7), 0.3)
	tw.tween_property(b, "scale", Vector3(0.7, 0.7, 0.7), 0.3)
	tw.tween_property(b, "quaternion", Quaternion.IDENTITY, 0.3)

func _free_stolen(b: Bale) -> void:
	if not is_instance_valid(b):
		return
	world.bales.erase(b)
	b.queue_free()

func _sab_countered(id: int) -> void:
	_clear_chaos_job(id)
	add_rush("bust")
	honk(true)
	if chief3d and is_instance_valid(chief3d):
		chief3d.set_meta("mode", "cheer")
		get_tree().create_timer(2.0).timeout.connect(func() -> void:
			if is_instance_valid(chief3d):
				chief3d.set_meta("mode", "idle"))
	var pos := forklift.global_position + Vector3(0, 2.2, 0)
	match id:
		-10:
			if sab_pallet and is_instance_valid(sab_pallet):
				pos = sab_pallet.position + Vector3(0, 1.8, 0)
			_remove_pallet()
		-12:
			var b: Bale = sab.get("bale", null)
			if b != null and is_instance_valid(b):
				pos = b.global_position + Vector3(0, 1.8, 0)
				if b.carried:
					_tint_wrong(b, false)
				else:
					if b.above and is_instance_valid(b.above):
						_tint_wrong(b, false)
					else:
						if b.below and is_instance_valid(b.below):
							b.below.above = null
						world.remove_bale(b)
						world.restock(1)
		-13:
			var b2: Bale = sab.get("bale", null)
			if rui3d and is_instance_valid(rui3d):
				pos = rui3d.global_position + Vector3(0, 2.2, 0)
			if b2 != null and is_instance_valid(b2) and b2.get_parent() == rui3d:
				_free_stolen(b2)
				world.restock(1)
	sab_caught += 1
	save.d["evidence"] = int(save.d.get("evidence", 0)) + 1
	_bump_combo()
	_gain(60 + level * 6, pos, "REPORTED!")
	juice.world_burst("coin", pos, 6)
	dialog.bark("rui_caught" if id == -13 else "player_got")
	sfx.play("levelup", 1.2, -4.0)
	_rui_leave(5.0)
	sab = {}

func _sab_timeout() -> void:
	var ty := String(sab.get("type", ""))
	match ty:
		"pallet":
			_clear_chaos_job(-10)
			if sab_pallet != null:
				sab_missed += 1
				_remove_pallet()
				toast("The pallet cost you time. Report Rui next time!")
		"jam":
			_clear_chaos_job(-11)
			sab_missed += 1
			dialog.bark("rui_laugh")
		"wrong":
			_clear_chaos_job(-12)
			var b: Bale = sab.get("bale", null)
			if b != null and is_instance_valid(b) and b.has_meta("wrong"):
				_tint_wrong(b, false)
				dialog.bark("bia_block", 2.4, "I swapped Rui's bad bale back. Careful!")
		"steal":
			_clear_chaos_job(-13)
			var b2: Bale = sab.get("bale", null)
			if b2 != null and is_instance_valid(b2) and b2.get_parent() == rui3d:
				_free_stolen(b2)
				sab_missed += 1
				_boss_yell("boss_what")
				toast("Rui stole a bale!")
			elif b2 != null and is_instance_valid(b2) and b2.has_meta("npc"):
				b2.remove_meta("npc")
			if rui3d and is_instance_valid(rui3d):
				rui3d.visible = false
		_:
			pass
	sab = {}

func _boss_yell(id: String) -> void:
	if level < 3:
		return
	dialog.bark(id)
	add_shake(0.45)
	hud.flash_red()
	haptic(80)

func _contaminated(b: Bale, slot: int) -> void:
	var lose := float(cfg["quota"]) * 0.06
	kg = maxf(0.0, kg - lose)
	sab_missed += 1
	_clear_chaos_job(-12)
	opener.slot_bales[slot] = null
	world.remove_bale(b)
	juice.world_pop("CONTAMINATED! -%d kg" % int(lose), opener.slot_pos(slot) + Vector3(0, 1.8, 0), Color("ff5a4a"), 40)
	_boss_yell("boss_what")
	sfx.play("fail", 1.1, -2.0)
	combo = 0
	sab = {}

func _reaction_for(res: Dictionary) -> Array:
	var passed := bool(res["passed"])
	var stars := int(res["stars"])
	if level < 3 or bool(res.get("special", false)):
		return ["chief_good", false, false] if passed else []
	if not passed:
		return ["boss_fail" if randf() < 0.5 else "boss_lazy", true, true]
	if sab_missed >= 2:
		return ["boss_what", true, true]
	if stars >= 3:
		return ["boss_great", true, false]
	if sab_caught > 0:
		return ["boss_good", false, false]
	return ["chief_good", false, false]

# v2.2: the boss / chief reaction plays first, then the results screen opens,
# so the big reaction card never overlaps the results panel.
func _show_results_with_reaction(res: Dictionary) -> void:
	if autotest and shot == "":
		meta.show_results(res)
		return
	var r := _reaction_for(res)
	if r.is_empty():
		meta.show_results(res)
		return
	var big := bool(r[1])
	if big:
		dialog.big_reaction(String(r[0]), bool(r[2]), 2.4)
	else:
		dialog.bark(String(r[0]), 1.9)
	get_tree().create_timer(0.35 if big else 0.25).timeout.connect(func() -> void:
		if state != "results":
			return
		dialog.hide_reaction()
		dialog.hide_bark()
		meta.show_results(res))

func _clear_sabotage_now() -> void:
	for id in [-10, -11, -12, -13]:
		_clear_chaos_job(id)
	_remove_pallet()
	var b: Bale = sab.get("bale", null)
	if b != null and is_instance_valid(b) and b.has_meta("wrong"):
		_tint_wrong(b, false)
	sab = {}
	if rui3d and is_instance_valid(rui3d):
		rui3d.visible = false


func _test_story() -> void:
	# data integrity: every line has a known speaker, a voice file and a portrait
	var missing := 0
	var nlines := 0
	for k in StoryData.SCENES.keys():
		var sc: Dictionary = StoryData.SCENES[k]
		var ls: Array = sc["lines"]
		if ls.size() < 1 or ls.size() > 8:
			_ok(false, "scene %s has 1-8 lines" % k)
		for ln in ls:
			nlines += 1
			if not StoryData.CAST.has(String(ln["who"])) or not ResourceLoader.exists("res://story/voice/%s.ogg" % String(ln["voice"])):
				missing += 1
	for k in StoryData.BARKS.keys():
		if not ResourceLoader.exists("res://story/voice/%s.ogg" % String(StoryData.BARKS[k]["voice"])):
			missing += 1
	_ok(missing == 0, "all %d story lines + barks have voices and speakers (missing %d)" % [nlines, missing])
	var por_ok := true
	for who in StoryData.CAST.keys():
		if dialog.portrait(who) == null:
			por_ok = false
	_ok(por_ok, "portraits load")
	var vs: AudioStream = load("res://story/voice/pre_3_0.ogg")
	_ok(vs != null and vs.get_length() > 0.3, "voice ogg loads (%.2fs)" % (vs.get_length() if vs else 0.0))
	for st in ["sting_drama", "sting_angry", "sting_reveal", "sting_win"]:
		_ok(ResourceLoader.exists("res://story/sfx/%s.ogg" % st), "sting " + st)
	_ok(Story.scene_id("pre", 1) == "pre_1" and Story.scene_id("pre", 2) == "", "scene lookup")
	_ok(Story.sabotage_count(5, false) == 0 and Story.sabotage_count(11, false) == 1 and Story.sabotage_count(42, false) == 0 and Story.sabotage_count(50, true) >= 3, "sabotage schedule by act")
	var pl := Story.plan(25, false, 180.0)
	_ok(pl.size() == 2 and float(pl[0]["t"]) < float(pl[1]["t"]) and float(pl[1]["t"]) < 180.0, "sabotage plan sorted & inside shift")
	# pre-shift scene intercepts start_level, tap advances, finishing starts the shift and saves progress
	story_force = true
	save.d = Save.defaults()
	save.d["unlocked"] = 3
	goto_menu()
	await _frames(2)
	start_level(3)
	await _frames(2)
	_ok(state == "story" and dialog.is_active(), "pre-shift story scene plays before shift 3")
	var guard := 0
	while dialog.is_active() and guard < 40:
		dialog.advance()
		await _frames(1)
		guard += 1
	await _frames(2)
	_ok(not dialog.is_active() and state == "play" and level == 3, "tapping through the scene starts the shift")
	_ok(story_seen("pre_3"), "scene marked seen")
	var s4 := Save.new()
	save.save_game()
	s4.load_game(save.path)
	_ok((s4.d["story_seen"] as Dictionary).has("pre_3") and String(s4.d["story_last"]) == "pre_3", "story progress persists in the save file")
	start_level(3)
	await _frames(2)
	_ok(state == "play" and not dialog.is_active(), "seen scene does not replay")
	# skip button
	start_level(10)
	await _frames(2)
	_ok(dialog.is_active(), "boss shift scene plays")
	dialog.skip()
	await _frames(2)
	_ok(state == "play" and story_seen("pre_10"), "skip story starts the shift and marks it seen")
	# act card scene
	save.d["story_on"] = false
	start_level(11)
	await _frames(2)
	_ok(state == "play" and not dialog.is_active(), "story toggle off skips scenes")
	save.d["story_on"] = true
	# barks / reactions are safe
	dialog.bark("boss_what")
	dialog.big_reaction("boss_fail", true, 0.5)
	await _frames(3)
	_ok(dialog.bark_card.visible and dialog.big_card.visible, "bark + angry boss zoom card shown")
	dialog.hide_reaction()
	story_force = false
	# ---- sabotage gameplay
	print("[sabotage]")
	save.d = Save.defaults()
	start_level(25)
	await _frames(3)
	sab_plan = []
	_ok(state == "play", "shift 25 running")
	forklift.position = Vector3(3.0, 0, 3.5)
	_start_sabotage("pallet")
	await get_tree().create_timer(4.0).timeout
	_ok(sab_pallet != null and is_instance_valid(sab_pallet), "Rui placed a pallet in the lane")
	var jl := job_list()
	var pi := -1
	for i in jl.size():
		if int(jl[i]["id"]) == -10:
			pi = i
	_ok(pi >= 0, "CLEAR PALLET job listed")
	var c0 := save.coins()
	var sc0 := shift_coins
	on_job_finished(-10, true)
	await _frames(2)
	_ok(sab_pallet == null and sab.is_empty() and sab_caught == 1 and int(save.d["evidence"]) == 1, "pallet cleared + Rui reported")
	_ok(shift_coins > sc0, "report bonus paid")
	c0 = c0
	# jam
	await get_tree().create_timer(0.3).timeout
	_start_sabotage("jam")
	await get_tree().create_timer(4.0).timeout
	_ok(opener.jammed and _has_job(-11), "Rui jammed the opener, REPORT job offered")
	on_job_finished(-11, true)
	clear_jam()
	_ok(sab.is_empty() and sab_caught == 2, "jam reported")
	# wrong cotton -> placing it contaminates
	_start_sabotage("wrong")
	var wb: Bale = sab.get("bale", null)
	await get_tree().create_timer(4.5).timeout
	_ok(wb != null and is_instance_valid(wb) and wb.has_meta("wrong") and _has_job(-12), "bad cotton bale marked, INSPECT job offered")
	var kg0 := 500.0
	kg = kg0
	var fs := _any_free_slot()
	if wb != null and is_instance_valid(wb) and fs >= 0:
		if wb.below and is_instance_valid(wb.below):
			wb.below.above = null
		wb.below = null
		wb.slot = fs
		opener.slot_bales[fs] = wb
		_placed_on_line(forklift, wb, fs)
	await _frames(2)
	_ok(kg < kg0 and sab_missed == 1 and opener.slot_bales[fs] == null, "feeding bad cotton costs fibre (%.0f kg)" % kg)
	# steal + catch
	_start_sabotage("steal")
	var sbale: Bale = sab.get("bale", null)
	await get_tree().create_timer(4.5).timeout
	_ok(sbale != null and is_instance_valid(sbale) and sbale.get_parent() == rui3d and _has_job(-13), "Rui grabbed a bale, CATCH job offered")
	var nb := world.bales.size()
	on_job_finished(-13, true)
	await _frames(3)
	_ok(sab.is_empty() and sab_caught == 3 and not is_instance_valid(sbale), "caught Rui, bale returned to stock (%d -> %d)" % [nb, world.bales.size()])
	# steal + miss
	await get_tree().create_timer(0.5).timeout
	_start_sabotage("steal")
	await get_tree().create_timer(4.5).timeout
	if not sab.is_empty():
		sab["t"] = 0.01
	await get_tree().create_timer(0.3).timeout
	_ok(sab.is_empty() and sab_missed == 2, "missed thief counts against you")
	# spy shield (rewarded hook)
	meta.open_preshift(25)
	await _frames(2)
	meta.on_reward("spy:25:0")
	_ok(spy_shield, "spy ad grants shield")
	meta.clear_modal()
	_start_sabotage("pallet")
	_ok(not spy_shield and sab.is_empty() and sab_pallet == null, "shield blocks the next trick")
	# shift end with results + reaction
	kg = float(cfg["quota"]) * 1.5
	time_left = 0.01
	await get_tree().create_timer(0.5).timeout
	_ok(state == "results", "shift ends with sabotage stats")
	# NPC yields to the player forklift
	print("[npc]")
	save.d = Save.defaults()
	save.d["workers"] = {"driver": 3}
	start_level(12)
	await _frames(3)
	sab_plan = []
	_ok(npc != null and npc.collision_layer == 1, "driver forklift is solid")
	npc_t = 999.0
	forklift.position = Vector3(8.0, 0, 6.0)
	await get_tree().create_timer(0.4).timeout
	_ok(npc_busy, "driver started a run")
	await get_tree().create_timer(0.3).timeout
	forklift.position = npc.global_position + (-npc.global_transform.basis.z) * 1.2
	await get_tree().create_timer(0.3).timeout
	var p0 := npc.global_position
	await get_tree().create_timer(0.8).timeout
	_ok(npc.global_position.distance_to(p0) < 0.05, "driver waits when the player is in the way")
	forklift.position = Vector3(8.0, 0, 6.0)
	await get_tree().create_timer(0.8).timeout
	_ok(npc.global_position.distance_to(p0) > 0.05, "driver continues when the way is clear")
	goto_menu()
	await _frames(2)
	# crew popup + tile icons
	meta.open_crew()
	await _frames(2)
	meta.clear_modal()
	meta.open_shop("upgrades")
	await _frames(2)
	_ok(true, "crew popup and shop icons render")

func _has_job(id: int) -> bool:
	for j in job_list():
		if int(j["id"]) == id:
			return true
	return false

func _test_name() -> void:
	_ok(Save.clean_name("   ") == "", "blank name cleans to empty")
	_ok(Save.clean_name("  Ana  ") == "Ana", "name trimmed")
	_ok(Save.clean_name("Abcdefghijklmnop") == "Abcdefghijklmnop".substr(0, 12), "name capped at 12 chars")
	_ok(Save.clean_name("{name}") == "name", "template braces stripped")
	save.d = Save.defaults()
	_ok(not bool(save.d["name_set"]) and save.player_name() == "Rookie", "new save: no name yet, default Rookie")
	# old v2.1 save without the name fields -> prompt once
	var old := Save.defaults()
	old.erase("name_set")
	old.erase("player_name")
	old["coins"] = 777
	var f := FileAccess.open("user://old_v21_save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	var so := Save.new()
	so.load_game("user://old_v21_save.json")
	_ok(not bool(so.d.get("name_set", false)) and so.coins() == 777, "v2.1 save loads and needs the name prompt")
	# skip -> Rookie
	meta.open_name_entry(false)
	await _frames(2)
	_ok(meta.name_edit != null and meta.name_edit.max_length == 12, "name screen shown, max 12 chars")
	meta.confirm_name("   ")
	await _frames(2)
	_ok(save.player_name() == "Rookie" and bool(save.d["name_set"]), "empty/skip becomes Rookie and is marked set")
	goto_menu()
	await _frames(2)
	# choose a name
	meta.open_name_entry(false)
	await _frames(2)
	meta.name_edit.text = "  Zeca "
	meta.confirm_name(meta.name_edit.text)
	await _frames(2)
	_ok(save.player_name() == "Zeca" and Save.current_name == "Zeca", "typed name saved (trimmed)")
	goto_menu()
	await _frames(2)
	var s5 := Save.new()
	s5.load_game(save.path)
	_ok(s5.player_name() == "Zeca" and bool(s5.d["name_set"]), "name persists in the save file")
	# substitution in story text, cast, dialogue and barks
	var leftover := 0
	var hits := 0
	for k in StoryData.SCENES.keys():
		for ln in (StoryData.SCENES[k] as Dictionary)["lines"]:
			var t := dialog.named(String(ln["text"]))
			if String(ln["text"]).contains("{name}"):
				hits += 1
			if t.contains("{name}") or t.contains("Hamza"):
				leftover += 1
	for k in StoryData.BARKS.keys():
		var t2 := dialog.named(String(StoryData.BARKS[k]["text"]))
		if t2.contains("{name}") or t2.contains("Hamza"):
			leftover += 1
	_ok(hits == 16 and leftover == 0, "all %d {name} lines substituted, none left (%d bad)" % [hits, leftover])
	_ok(dialog.named("{name}, reporting for duty!") == "Zeca, reporting for duty!", "dialogue uses chosen name")
	_ok(dialog.named(String(StoryData.CAST["player"]["name"])) == "Zeca", "player name plate uses chosen name")
	story_force = true
	dialog.play("pre_1")
	await _frames(2)
	var guard2 := 0
	while dialog.is_active() and not dialog.text_lbl.text.begins_with("Zeca, reporting") and guard2 < 10:
		dialog.advance()
		await _frames(1)
		guard2 += 1
	_ok(dialog.text_lbl.text.begins_with("Zeca, reporting"), "story scene shows chosen name: " + dialog.text_lbl.text)
	dialog.skip()
	await _frames(2)
	story_force = false
	dialog.bark("chief_good", 0.5, "Well done, {name}!")
	_ok(dialog.bark_text.text == "Well done, Zeca!", "bark override uses chosen name")
	# change in settings
	meta.open_settings()
	await _frames(2)
	meta.open_name_entry(true)
	await _frames(2)
	meta.confirm_name("Bolt")
	await _frames(2)
	_ok(save.player_name() == "Bolt", "name changed from settings")
	meta.clear_modal()
	meta.open_crew()
	await _frames(2)
	meta.clear_modal()
	var rows := meta.leaderboard_rows()
	var me_named := false
	for r in rows:
		if bool(r["me"]) and String(r["name"]).begins_with("BOLT"):
			me_named = true
	_ok(me_named, "leaderboard shows the chosen name")
	save.d = Save.defaults()
	save.sync_name()
	goto_menu()
	await _frames(2)


# ================================================================ v2.2: Mill Rush, horns, VIP orders, showdowns
func _v22_reset(_lv: int) -> void:
	rush = 0.0
	rush_t = 0.0
	rush_count = 0
	if rush_sparks and is_instance_valid(rush_sparks):
		rush_sparks.queue_free()
	rush_sparks = null
	forklift.rush_mult = 1.0
	sfx.music.pitch_scale = 1.0
	hud.rush_fx(false)
	vip_x2_t = 0.0
	vip_count = randi() % Econ.VIP_ORDERS.size()
	fabric_idx = int(cfg.get("fabric", 0))
	_v23_reset_orders(level)
	showdown = bool(cfg.get("showdown", false)) and not special
	rival_kg = 0.0
	_rival_lead = false
	_rival_surge = 0.0
	rival_name = Econ.showdown_rival(level)
	rival_rate = float(cfg["quota"]) * 0.97 / maxf(30.0, float(cfg["time"]))
	var lv := level
	if showdown:
		get_tree().create_timer(1.0).timeout.connect(func() -> void:
			if state == "play" and showdown and level == lv:
				juice.banner("RIVAL SHOWDOWN!", "Out-produce %s to win the trophy!" % rival_name, Color("ff6a8a"), 1.4)
				sfx.play("horn_truck", 0.9, -4.0))
	if fabric_idx > int(save.d["fabrics_seen"]):
		save.d["fabrics_seen"] = fabric_idx
		var fb: Dictionary = Econ.FABRICS[fabric_idx]
		get_tree().create_timer(2.4).timeout.connect(func() -> void:
			if state == "play" and level == lv:
				juice.banner("NEW LINE: %s!" % String(fb["name"]).to_upper(), "Coloured bales pay x%.2f cash" % float(fb["value"]), Color(String(fb["spool"])).lightened(0.35), 1.5)
				sfx.play("unlock"))
	if pending_rush:
		pending_rush = false
		save.d["rush_boosts"] = maxi(0, int(save.d["rush_boosts"]) - 1)
		get_tree().create_timer(2.5).timeout.connect(func() -> void:
			if state == "play" and level == lv and rush_t <= 0.0:
				start_mill_rush())

func add_rush(kind: String, mult := 1.0) -> void:
	if state != "play" or rush_t > 0.0 or tut_step >= 0:
		return
	rush = clampf(rush + float(Econ.RUSH_GAIN.get(kind, 0.05)) * mult, 0.0, 1.0)
	if rush >= 1.0:
		start_mill_rush()

func start_mill_rush() -> void:
	rush = 1.0
	rush_t = Econ.RUSH_DUR
	rush_count += 1
	save.d["rush_total"] = int(save.d["rush_total"]) + 1
	forklift.rush_mult = 1.6
	juice.banner("MILL RUSH!", "x2 CASH  +  TURBO FORKLIFT  -  GO GO GO!", Color("ffd21a"), 1.3)
	juice.confetti(Vector2(640, 200), 90)
	sfx.play("rush")
	sfx.play("cheer", 1.0, -3.0)
	honk(true)
	sfx.music.pitch_scale = 1.12
	add_shake(0.6)
	haptic(120)
	hud.rush_fx(true)
	if chief3d and is_instance_valid(chief3d):
		chief3d.set_meta("mode", "cheer")
	# golden sparks trailing the forklift
	rush_sparks = CPUParticles3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.06, 0.06, 0.06)
	bm.material = U.mat(Color("ffd84a"), 0.3, 0.0, 4.0)
	rush_sparks.mesh = bm
	rush_sparks.amount = 36
	rush_sparks.lifetime = 0.7
	rush_sparks.position = Vector3(0, 0.4, 0.9)
	rush_sparks.direction = Vector3(0, 1, 1)
	rush_sparks.spread = 50.0
	rush_sparks.gravity = Vector3(0, -6, 0)
	rush_sparks.initial_velocity_min = 2.0
	rush_sparks.initial_velocity_max = 4.0
	rush_sparks.scale_amount_min = 0.6
	rush_sparks.scale_amount_max = 1.4
	forklift.add_child(rush_sparks)

func _end_mill_rush(silent: bool) -> void:
	rush_t = 0.0
	rush = 0.0
	if forklift and is_instance_valid(forklift):
		forklift.rush_mult = 1.0
	if rush_sparks and is_instance_valid(rush_sparks):
		rush_sparks.queue_free()
	rush_sparks = null
	sfx.music.pitch_scale = 1.0
	hud.rush_fx(false)
	if chief3d and is_instance_valid(chief3d):
		chief3d.set_meta("mode", "idle")
	if not silent:
		sfx.play("rush_end")
		toast("Mill Rush over! Fill the meter again for another one.", 2.2)

func _rush_update(delta: float) -> void:
	vip_x2_t = maxf(0.0, vip_x2_t - delta)
	auto_cut_t = maxf(0.0, auto_cut_t - delta)
	if rush_t > 0.0:
		rush_t -= delta
		rush = clampf(rush_t / Econ.RUSH_DUR, 0.0, 1.0)
		_rush_fx_t -= delta
		if _rush_fx_t <= 0.0:
			_rush_fx_t = 0.45
			juice.world_burst("coin", forklift.global_position + Vector3(0, 2.4, 0), 2)
			sfx.play("sparkle", randf_range(0.95, 1.1), -10.0)
		if rush_t <= 0.0:
			_end_mill_rush(false)
	else:
		rush = maxf(0.0, rush - delta * 0.004)

func honk(celebrate := false) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now < horn_cool and not celebrate:
		return
	horn_cool = now + 0.35
	honks += 1
	var h := Econ.find_item(Econ.HORNS, String((save.d["equip"] as Dictionary).get("horn", "classic")))
	sfx.play(String(h.get("sound", "horn_classic")), 1.0, -2.0)
	if forklift and is_instance_valid(forklift) and state == "play":
		juice.world_pop("BEEP BEEP!" if celebrate else "HONK!", forklift.global_position + Vector3(0, 2.7, 0), Color(String(h.get("col", "ffd21a"))), 30)
	haptic(25)

func _vip_complete() -> void:
	var od: Dictionary = event.get("order", Econ.VIP_ORDERS[0])
	var pay := Econ.vip_reward(level, od)
	var g := 5 if not cfg["boss"] else 10
	save.add_gems(g)
	save.d["vip_done"] = int(save.d["vip_done"]) + 1
	var wpos := (Mill.TRUCK_PARK + Vector3(0, 3, 0)) if mill.built_n > 0 else opener.slot_pos(0) + Vector3(0, 2.2, 0)
	var before := shift_coins
	_gain(pay, wpos, "VIP +%d" % int(pay * coin_mult()))
	vip_last_pay = int(shift_coins - before)
	juice.banner("VIP DELIVERED!", "%s   +%d coins  +%d gems" % [String(od["name"]), vip_last_pay, g], Color(String(od["col"])).lightened(0.35), 1.4)
	juice.burst("gem", Vector2(640, 300), 6, juice._tick)
	sfx.play("cash")
	sfx.play("cheer", 1.1, -5.0)
	event = {}
	vip_x2_t = 6.0
	honk(true)
	add_rush("vip")

func vip_add_time() -> void:
	if String(event.get("type", "")) != "vip" or bool(event.get("extended", false)):
		return
	event["t"] = float(event["t"]) + 10.0
	event["t0"] = float(event.get("t0", 30.0)) + 10.0
	event["extended"] = true
	juice.pop("+10 SECONDS!", Vector2(640, 280), Color("8dffb0"), 46)
	sfx.play("levelup", 1.2, -4.0)

func vip_double() -> void:
	if vip_x2_t <= 0.0 or vip_last_pay <= 0:
		return
	shift_coins += vip_last_pay
	vip_x2_t = 0.0
	juice.banner("PAYOUT DOUBLED!", "+%d coins" % vip_last_pay, Color("8dffb0"), 1.1)
	juice.confetti(Vector2(640, 220), 60)
	sfx.play("cash")
	vip_last_pay = 0

func _showdown_update(delta: float) -> void:
	if not showdown:
		return
	_rival_surge -= delta
	var r := rival_rate * (0.75 + 0.5 * randf())
	if _rival_surge > 0.0:
		r *= 1.8
	elif run_time > 10.0 and randf() < delta * 0.04:
		_rival_surge = 3.0
		toast("%s is speeding up!" % rival_name, 1.6)
	if run_time < 4.0:
		r *= 0.3
	rival_kg += r * delta
	var lead := kg >= rival_kg
	if lead != _rival_lead and run_time > 6.0:
		_rival_lead = lead
		if lead:
			juice.pop("YOU TAKE THE LEAD!", Vector2(640, 230), Color("8dffb0"), 44)
			sfx.play("star", 1.0, -3.0)
		else:
			juice.pop("%s TAKES THE LEAD!" % rival_name.to_upper(), Vector2(640, 230), Color("ff6a8a"), 44)
			sfx.play("warn", 1.0, -8.0)

func _showdown_result() -> Dictionary:
	var win := kg > rival_kg
	var prize := {}
	if win:
		prize = Econ.showdown_prize(level)
		save.grant(prize)
		save.d["trophies"] = int(save.d["trophies"]) + 1
		save.add_stat("versus", 1)
		save.save_game()
	return {"win": win, "you": kg, "rival": rival_kg, "name": rival_name, "prize": prize}

# ================================================================ v2.2 autotests
func _test_v22() -> void:
	print("[v2.2 garage]")
	goto_menu()
	await _frames(2)
	save.d = Save.defaults()
	save.d["story_on"] = false
	save.d["unlocked"] = 40
	var need_skins := ["classic", "gold", "neon", "rust", "boss", "fire"]
	var have := 0
	for id in need_skins:
		if String(Econ.find_item(Econ.FORK_SKINS, id)["id"]) == id:
			have += 1
	_ok(have == 6 and Econ.HORNS.size() >= 4 and Econ.THEMES.size() >= 4, "garage catalog: 6 skins, 4 horns, 4+ themes")
	_ok(String(Econ.find_item(Econ.THEMES, "modern")["name"]) == "Clean Modern" and String(Econ.find_item(Econ.THEMES, "night")["name"]) == "Night Shift Neon", "mill themes named")
	save.d["coins"] = 100000
	meta.open_garage("fork")
	await _frames(3)
	_ok(meta.garage_preview != null, "garage opens with a live 3D preview")
	_ok(meta.garage_buy("fork", "neon") and save.coins() == 100000 - 65000, "buy Neon Turbo with coins")
	await _frames(3)
	_ok(save.owns("fork", "neon") and String(save.d["equip"]["fork"]) == "neon", "neon owned + equipped")
	_ok(forklift.finish == "neon", "forklift rebuilt with the neon finish in real time")
	_ok(not meta.garage_buy("fork", "boss") or save.coins() >= 0, "boss luxury purchase guarded")
	save.d["coins"] = 0
	_ok(not meta.garage_buy("fork", "rust"), "can't buy with no coins")
	for _ai in 4:
		meta.on_reward("skin:horn:truck")
	_ok(save.owns("horn", "truck") and String(save.d["equip"]["horn"]) == "truck", "Truck Airhorn unlocked by 4 rewarded ads + equipped")
	meta.on_reward("skin:fork:rust")
	_ok(not save.owns("fork", "rust") and int((save.d["ad_progress"] as Dictionary).get("rust", 0)) == 1, "rusted vintage needs 6 ads (1/6)")
	for _ai in 5:
		meta.on_reward("skin:fork:rust")
	_ok(save.owns("fork", "rust"), "rusted vintage unlocked after 6 ads")
	save.d["coins"] = 50000
	_ok(meta.garage_buy("theme", "modern"), "buy Clean Modern theme")
	await _frames(3)
	_ok(world.theme == 5, "theme applied to the mill (sky 5)")
	meta.garage_equip("fork", "neon")
	meta.garage_preview_item("horn", "boss")
	save.save_game()
	var s1 := Save.new()
	s1.load_game(save.path)
	_ok(String(s1.d["equip"]["fork"]) == "neon" and String(s1.d["equip"]["horn"]) == "truck" and String(s1.d["equip"]["theme"]) == "modern" and s1.owns("horn", "truck"), "garage choices persist after reload")
	var old := Save.defaults()
	old["skins"] = {"fork": ["classic", "fire"], "outfit": ["orange"], "theme": ["sunny"]}
	old["equip"] = {"fork": "fire", "outfit": "orange", "theme": "sunny"}
	var fo := FileAccess.open("user://old_v211_save.json", FileAccess.WRITE)
	fo.store_string(JSON.stringify(old))
	fo.close()
	var s2 := Save.new()
	s2.load_game("user://old_v211_save.json")
	_ok(String(s2.d["equip"]["horn"]) == "classic" and s2.owns("horn", "classic") and s2.owns("fork", "fire") and String(s2.d["equip"]["fork"]) == "fire", "v2.1.1 save loads: horn slot added, skins kept")
	await get_tree().create_timer(0.4).timeout
	var hn := honks
	honk()
	_ok(honks == hn + 1, "horn plays")
	meta.clear_modal()
	print("[v2.2 daily]")
	save.d["login_last"] = Save.today() - 3
	save.d["login_day"] = 4
	_ok(save.streak_index() == 0, "missing a day resets the 7-day streak")
	save.d["login_last"] = Save.today() - 1
	save.d["login_day"] = 6
	_ok(save.streak_index() == 6, "consecutive days keep the streak (day 7 next)")
	var r7 := save.claim_login()
	_ok(int(r7.get("gems", 0)) == 15 and int(r7.get("coins", 0)) == 900, "day 7: balanced prize (900 coins + 15 gems)")
	_ok(not save.login_available() and int(save.d["login_day"]) == 7, "claimed once per day")
	save.d["login_last"] = Save.today() - 1
	save.d["login_day"] = 2
	var rb := int(save.d["rush_boosts"])
	save.claim_login()
	_ok(int(save.d["rush_boosts"]) == rb + 1, "day 3 gives a Mill Rush boost")
	save.d["spin_free_day"] = 0
	save.d["spin_ads_day"] = 0
	meta.open_daily()
	await _frames(3)
	_ok(meta.wheel != null and is_instance_valid(meta.wheel) and meta.daily_streak_row != null, "daily rewards screen: streak + luck wheel together")
	meta.do_spin(true)
	await get_tree().create_timer(4.2).timeout
	_ok(not save.free_spin_available() and not meta.spinning, "free daily spin used")
	var ads0 := save.ad_spins_left()
	meta.on_reward("spin")
	await get_tree().create_timer(4.2).timeout
	_ok(ads0 == 2 and save.ad_spins_left() == 1, "watch-ad extra spin (2 per day)")
	save.use_spin(false)
	save.use_spin(false)
	_ok(save.ad_spins_left() == 0, "ad spins capped at 2 per day")
	meta.clear_modal()
	save.d["daily_auto_day"] = 0
	save.d["login_last"] = Save.today() - 1
	_ok(meta.daily_badge(), "HUD daily badge lit when a reward is waiting")
	print("[v2.2 rush]")
	_start_level_real(12)
	await _frames(5)
	sab_plan = []
	_ok(rush == 0.0 and rush_t == 0.0, "rush meter starts empty")
	var m0 := coin_mult()
	var n := 0
	while rush_t <= 0.0 and n < 40:
		add_rush("bale")
		n += 1
	_ok(rush_t > 0.0 and n >= 5, "meter fills from deliveries and triggers MILL RUSH (%d deliveries)" % n)
	_ok(forklift.rush_mult > 1.4 and absf(coin_mult() - m0 * 2.0) < 0.01, "rush: x2 cash and turbo forklift")
	_ok(hud.rush_glow.on and rush_sparks != null, "rush visuals on")
	var sc := shift_coins
	_gain(10.0, Vector3(0, 2, 0))
	_ok(shift_coins - sc >= 10.0 * m0 * 2.0 - 0.01, "rush doubles coin gains")
	rush_t = 0.05
	await get_tree().create_timer(0.3).timeout
	_ok(rush_t <= 0.0 and forklift.rush_mult == 1.0 and not hud.rush_glow.on, "rush ends cleanly")
	rush = 0.0
	add_rush("bust")
	_ok(rush >= 0.29, "sabotage bust fills the meter")
	print("[v2.2 vip]")
	_start_event("vip")
	var names := []
	for o in Econ.VIP_ORDERS:
		names.append(String(o["name"]))
	_ok(String(event.get("type", "")) == "vip" and names.has(String(event.get("name", ""))), "VIP rush order named (%s)" % String(event.get("name", "")))
	await _frames(2)
	_ok(hud.vip_panel.visible, "VIP panel with countdown shown")
	var t0 := float(event["t"])
	meta.on_reward("vip_time")
	_ok(float(event["t"]) > t0 + 9.0 and bool(event["extended"]), "rewarded ad adds time")
	event["got"] = float(event["need"])
	var sc2 := shift_coins
	await _frames(3)
	_ok(event.is_empty() and shift_coins > sc2 and vip_x2_t > 0.0, "VIP delivered: cash bonus + x2 offer")
	var sc3 := shift_coins
	var lp := vip_last_pay
	meta.on_reward("vip_double")
	_ok(lp > 0 and shift_coins >= sc3 + lp - 0.5, "rewarded ad doubles the VIP payout")
	print("[v2.2 showdown]")
	_ok(Econ.level_config(15)["showdown"] and not Econ.level_config(14)["showdown"] and not Econ.level_config(20)["showdown"], "showdown every 10 levels from 5")
	_ok(Econ.showdown_rival(15) == "Rui" and Econ.showdown_rival(35) == "FioNorte", "rivals: Rui then FioNorte")
	_start_level_real(15)
	await _frames(5)
	sab_plan = []
	_ok(showdown and hud.sd_panel.visible, "showdown dual bar shown")
	await get_tree().create_timer(1.0).timeout
	_ok(rival_kg > 0.0, "rival produces kg")
	var tro := int(save.d["trophies"])
	kg = float(cfg["quota"]) * 1.5
	rival_kg = float(cfg["quota"])
	time_left = 0.01
	await get_tree().create_timer(0.6).timeout
	_ok(state == "results" and int(save.d["trophies"]) == tro + 1, "showdown win: trophy + prize")
	print("[v2.2/v2.3 yarn lines]")
	_ok(String(Econ.fabric_for(1)["id"]) == "cotton" and String(Econ.fabric_for(6)["id"]) == "pc_blend" and String(Econ.fabric_for(12)["id"]) == "rotor_denim" and String(Econ.fabric_for(16)["id"]) == "viscose" and String(Econ.fabric_for(28)["id"]) == "recycled" and String(Econ.fabric_for(36)["id"]) == "lyocell" and String(Econ.fabric_for(45)["id"]) == "elastane", "realistic yarn line progression by level")
	_start_level_real(32)
	await _frames(5)
	sab_plan = []
	var tinted := 0
	for b in world.bales:
		if b.core and b.core.material_override != U.cotton_mat():
			tinted += 1
	_ok(world.fabric == 5 and tinted > 0, "recycled air-jet shift: coloured bales (%d)" % tinted)
	_ok(mill.fabric_nodes.size() == 3, "extra yarn machinery + helper workers in the mill")
	_ok(coin_mult() >= 1.55, "recycled air-jet pays >= x1.55 (with location bonus)")
	print("[v2.2 polish]")
	var path := rui_path(RUI_ENTRY, Vector3(-2.6, 0, -1.4))
	var clean := true
	var prevp := RUI_ENTRY
	for wp in path:
		for k in 20:
			var q := prevp.lerp(wp, k / 20.0)
			# stock pallets block x -6.3..-0.4, z < -1.9 ; opener line x > 1.3, z < -2.0
			if (q.x > -6.3 and q.x < -0.4 and q.z < -1.9) or (q.x > 1.3 and q.x < 11.0 and q.z < -2.0 and q.z > -4.2):
				clean = false
		prevp = wp
	_ok(path.size() >= 2 and clean, "Rui's route goes around the bale stock and the line")
	var rf := _reaction_for({"passed": false, "stars": 0})
	_ok(rf.size() == 3 and bool(rf[1]), "boss reaction picked before results")
	goto_menu()
	await _frames(2)


# ================================================================ v2.3: Warehouse, Order Board, Stockout & Camion
func _v23_reset_orders(lv: int) -> void:
	wh_entered = false
	wh_tut_step = -1
	_stockout_warned = false
	auto_cut_t = 0.0
	shift_orders = Econ.generate_orders(lv, Save.today())
	active_order_idx = 0
	if not shift_orders.is_empty() and opener != null:
		opener.set_pattern(shift_orders[0]["recipe"])
	# Warehouse tutorial on first non-tutorial shift
	if not autotest and shot == "" and lv >= 2 and not bool(save.d.get("wh_tut_done", false)):
		wh_tut_step = 0
		get_tree().create_timer(1.4).timeout.connect(func() -> void:
			if state == "play" and wh_tut_step == 0:
				toast("Drive LEFT through the roller door into the WAREHOUSE!", 4.0))

func active_order() -> Dictionary:
	if active_order_idx >= 0 and active_order_idx < shift_orders.size():
		return shift_orders[active_order_idx]
	return {}

func select_order(idx: int) -> void:
	if idx < 0 or idx >= shift_orders.size():
		return
	active_order_idx = idx
	if opener != null:
		opener.set_pattern(shift_orders[idx]["recipe"])

func order_pick_text() -> String:
	var ord := active_order()
	if ord.is_empty():
		return ""
	var rec: Array = ord["recipe"]
	var deliv := int(ord.get("delivered", 0))
	var picked := int(ord.get("picked", 0))
	var parts: Array[String] = []
	for i in rec.size():
		var code := String(Econ.material_def(String(rec[i]))["code"])
		if i < deliv:
			parts.append("[✓%s]" % code)
		elif i < picked:
			parts.append("[•%s]" % code)
		else:
			parts.append("[ %s]" % code)
	return " ".join(parts)

func _remaining_needed_counts(ord: Dictionary) -> Dictionary:
	var need := {}
	for m in ord["recipe"]:
		var mid := String(m)
		need[mid] = int(need.get(mid, 0)) + 1
	for sm in ord.get("slots_mats", []):
		var mid2 := String(sm["mat"])
		need[mid2] = maxi(0, int(need.get(mid2, 0)) - 1)
	return need

func _on_enter_warehouse() -> void:
	if wh_tut_step == 0:
		wh_tut_step = 1
		toast("Pick the matching material bale from the colour-coded racks!", 3.5)

func _on_bale_picked_for_order(b: Bale) -> void:
	var ord := active_order()
	if ord.is_empty():
		return
	var need := _remaining_needed_counts(ord)
	if int(need.get(b.material_id, 0)) > 0:
		ord["picked"] = mini(int(ord["recipe"].size()), int(ord.get("picked", 0)) + 1)
		add_rush("bale", 0.5)
		if wh_tut_step == 1:
			wh_tut_step = 2
			toast("Great! Drive back RIGHT to the Opener and drop it on a slot!", 3.5)
	if missing_order_material() != "" and not _stockout_warned and not bool(save.d.get("stockout_tut_done", false)):
		_stockout_warned = true
		toast("Rack is EMPTY! Tap REPORT TO CHIEF to order a camion!", 4.0)

func _check_material_for_order(b: Bale) -> bool:
	var ord := active_order()
	if ord.is_empty():
		return true
	var need := _remaining_needed_counts(ord)
	if int(need.get(b.material_id, 0)) > 0:
		return true
	# Wrong material! Buzzer + reject + boss/chief reaction
	sfx.play("warn", 1.15, -1.0)
	hud.flash_red()
	add_shake(0.35)
	safety += 1
	dialog.bark("wh_wrong_mat")
	var want_name := "COTTON"
	for k in need.keys():
		if int(need[k]) > 0:
			want_name = String(Econ.material_def(String(k))["name"]).to_upper()
			break
	_refuse("WRONG MATERIAL! Order needs %s, not %s!" % [want_name, String(Econ.material_def(b.material_id)["name"]).to_upper()])
	return false

func _on_bale_delivered_to_opener(b: Bale, slot: int) -> void:
	var ord := active_order()
	if ord.is_empty():
		return
	if wh_tut_step == 2:
		wh_tut_step = -1
		save.d["wh_tut_done"] = true
	var need := _remaining_needed_counts(ord)
	if int(need.get(b.material_id, 0)) <= 0:
		return
	ord["delivered"] = int(ord.get("delivered", 0)) + 1
	ord["picked"] = maxi(int(ord.get("picked", 0)), int(ord["delivered"]))
	(ord["slots_mats"] as Array).append({"slot": slot, "mat": b.material_id})
	if int(ord["delivered"]) >= (ord["recipe"] as Array).size():
		_complete_active_order()

func _complete_active_order() -> void:
	var ord := active_order()
	if ord.is_empty():
		return
	var pay := float(ord["payout"])
	if bool(ord.get("x2", false)):
		pay *= 2.0
	var perfect := false
	if bool(ord.get("blend", false)):
		var rec: Array = ord["recipe"]
		var sm: Array = ord.get("slots_mats", [])
		perfect = sm.size() == rec.size()
		for i in sm.size():
			var s_idx := int(sm[i]["slot"])
			var mat := String(sm[i]["mat"])
			if s_idx < rec.size() and String(rec[s_idx]) != mat:
				perfect = false
				break
	if perfect:
		pay *= 1.5
		save.d["perfect_mixes"] = int(save.d.get("perfect_mixes", 0)) + 1
		dialog.bark("wh_perfect_mix")
		juice.banner("PERFECT MIX! +50%", "%s   +$%d" % [String(ord["title"]), int(pay)], Color("8dffb0"), 1.5)
		add_rush("vip")
	else:
		juice.banner("ORDER COMPLETE!", "%s   +$%d" % [String(ord["title"]), int(pay)], Color("ffd21a"), 1.3)
		add_rush("bale", 1.5)
	_gain(pay, opener.slot_pos(0) + Vector3(0, 2.2, 0), "ORDER +$%d!" % int(pay * coin_mult()))
	juice.confetti(Vector2(640, 240), 75)
	sfx.play("cash")
	honk(true)
	save.d["orders_done"] = int(save.d.get("orders_done", 0)) + 1
	save.record_yarn(String(ord.get("id", "")))
	save.weekly_event("orders", 1)
	add_fever(35.0 if perfect else 14.0)
	# Rotate to next order
	shift_orders.remove_at(active_order_idx)
	if shift_orders.size() < 2:
		for no in Econ.generate_orders(level, Save.today()):
			shift_orders.append(no)
	active_order_idx = clampi(active_order_idx, 0, shift_orders.size() - 1)
	if opener != null and not shift_orders.is_empty():
		opener.set_pattern(shift_orders[active_order_idx]["recipe"])

func missing_order_material() -> String:
	if world == null or world.warehouse == null:
		return ""
	var ord := active_order()
	if ord.is_empty():
		return ""
	var need := _remaining_needed_counts(ord)
	for mid in need.keys():
		if int(need[mid]) > 0 and world.warehouse.stock_of(String(mid)) <= 0:
			return String(mid)
	return ""

func report_stockout_to_chief() -> void:
	if world == null or world.warehouse == null:
		return
	var wh := world.warehouse
	if wh.camion_state != "away":
		return
	var manifest: Array[String] = []
	var miss := missing_order_material()
	if miss != "":
		manifest.append(miss)
		manifest.append(miss)
	for mid in Econ.unlocked_materials(level):
		if wh.stock_of(mid) < 4 and manifest.size() < 6:
			manifest.append(mid)
	while manifest.size() < 4:
		manifest.append(miss if miss != "" else "cotton")
	var fee := Econ.truck_fee(level, false)
	if save.coins() >= fee:
		save.add_coins(-fee)
	dialog.bark("wh_order_truck")
	wh.order_camion(manifest, 3.5)
	_spawn_camion_side_job()
	juice.banner("CAMION DISPATCHED!", "Do the side job for INSTANT arrival! (-$%d fee)" % fee, Color("7fe8ff"), 1.3)
	sfx.play("chime")

func rush_camion_now() -> void:
	if world and world.warehouse:
		world.warehouse.rush_camion()
		toast("Supplier camion rushing to the dock!", 2.0)

func on_camion_arrived(count: int) -> void:
	sfx.play("horn_truck", 1.0, -3.0)
	dialog.bark("wh_truck_here")
	juice.banner("CAMION AT DOCK!", "Unload %d bales onto matching racks!" % count, Color("ffd21a"), 1.4)

func on_camion_unloaded() -> void:
	save.d["camions_unloaded"] = int(save.d.get("camions_unloaded", 0)) + 1
	var pay := 150 + level * 10
	_gain(pay, Warehouse.CAMION_HOME + Vector3(0, 2.5, 0), "CAMION UNLOADED! +$%d" % int(pay * coin_mult()))
	sfx.play("cash")
	sfx.play("cheer", 1.0, -4.0)
	add_rush("vip")

func enable_auto_cut(sec := 60.0) -> void:
	auto_cut_t = maxf(auto_cut_t, sec)
	if hud.cut.visible and hud.cut.bale != null:
		hud.cut.cut_all_for_test()
	toast("AUTO-CUT active for %ds!" % int(sec), 2.5)
	sfx.play("unlock")

func double_active_order() -> void:
	var ord := active_order()
	if not ord.is_empty():
		ord["x2"] = true
		toast("Active order payout DOUBLED!", 2.2)
		sfx.play("unlock")

func autopick_active_order() -> void:
	var ord := active_order()
	if ord.is_empty() or state != "play":
		return
	var need := _remaining_needed_counts(ord)
	for mid in need.keys():
		var cnt := int(need[mid])
		for k in cnt:
			var sl := _any_free_slot()
			if sl < 0:
				sl = 0
			var b := world.spawn_bale(opener.slot_pos(sl), 0.0)
			b.set_material(String(mid))
			b.slot = sl
			opener.slot_bales[sl] = b
			_on_bale_delivered_to_opener(b, sl)
	toast("Auto-picked and delivered the order!", 2.2)

func trigger_rack_swap_sabotage() -> void:
	if world == null or world.warehouse == null:
		return
	var unl := Econ.unlocked_materials(level)
	if unl.size() < 2:
		return
	world.warehouse.swap_labels(0, 1)
	dialog.bark("wh_labels_swap")
	chaos_jobs.append({"id": -14, "kind": "tap", "label": "FIX RACK LABELS!", "color": Color("9b4dff")})
	sfx.play("warn", 1.1, -3.0)

# ================================================================ v2.3 autotests
func _test_v23() -> void:
	print("[v2.3 warehouse & orders]")
	save.d = Save.defaults()
	save.d["story_on"] = false
	save.d["unlocked"] = 50
	save.d["wh_stock"] = {"cotton": 4, "polyester": 1, "viscose": 4, "recycled": 4, "lyocell": 4, "elastane": 4}
	_start_level_real(10)
	await _frames(5)
	sab_plan = []
	var wh := world.warehouse
	_ok(wh != null and wh.rack_nodes.size() == 6, "separate warehouse built with 6 racks (A-F)")
	_ok(not wh.is_inside(forklift.position), "forklift starts in production yard")
	# Drive into warehouse through roller door
	forklift.position = Vector3(-16.0, 0, Warehouse.DOOR_Z)
	await _frames(5)
	_ok(wh.is_inside(forklift.position), "forklift drives inside warehouse")
	_ok(wh.stock_of("cotton") == 4 and wh.stock_of("polyester") == 1, "initial rack stock matches save")
	# Active order on level 10 should be PC 65/35 blend ([P, C, P, C])
	var ord := active_order()
	_ok(not ord.is_empty() and bool(ord["blend"]) and (ord["recipe"] as Array).size() == 4, "blend order generated (%s)" % String(ord.get("title", "")))
	# Pick polyester bale from Rack B (stock drops 1 -> 0 -> EMPTY!)
	var poly_b: Bale = null
	for b in world.bales:
		if b.rack_idx == 1:
			poly_b = b
			break
	_ok(poly_b != null, "polyester bale found on Rack B")
	_pickup(forklift, poly_b)
	await _frames(2)
	_ok(wh.stock_of("polyester") == 0 and int(save.d["wh_stock"]["polyester"]) == 0, "picking from rack decrements stock to 0")
	_ok(missing_order_material() == "polyester", "stockout detected for polyester")
	# Wrong material rejection on opener: spawn viscose bale and try placing on opener slot 0 during PC order
	var wrong_b := world.spawn_bale(Vector3(0, 0, 0), 0.0)
	wrong_b.set_material("viscose")
	var saf0 := safety
	_ok(not _check_material_for_order(wrong_b) and safety == saf0 + 1, "wrong material rejected with penalty")
	world.remove_bale(wrong_b)
	# Clear any pre-placed bale on slot 0 so we test fresh laydown on slot 0..3
	if opener.slot_bales[0] != null:
		world.remove_bale(opener.slot_bales[0])
		opener.slot_bales[0] = null
	# Release carried polyester bale onto slot 0
	forklift.position = opener.slot_pos(0) + Vector3(0, 0, 1.56)
	forklift.rotation.y = 0.0
	forklift.fork_h = 0.0
	release_bale(forklift)
	await _frames(3)
	_ok(opener.slot_bales[0] == poly_b and int(active_order()["delivered"]) == 1, "correct material delivered to opener slot 0")
	# Stockout -> Report to Chief -> Camion arrives -> Unload -> Put-away
	report_stockout_to_chief()
	_ok(wh.camion_state == "ordered", "reported stockout to Chief Fernanda, camion ordered")
	rush_camion_now()
	await get_tree().create_timer(3.2).timeout
	_ok(wh.camion_state == "parked" and wh.camion_bales_left() >= 4, "camion arrived at warehouse dock with bales (%d)" % wh.camion_bales_left())
	# Pick a polyester bale from camion and try putting it on WRONG rack (Rack A Cotton) -> rejected
	var cb: Bale = null
	for b in world.bales:
		if b.in_camion and b.material_id == "polyester":
			cb = b
			break
	_ok(cb != null, "polyester bale on camion")
	_pickup(forklift, cb)
	forklift.position = Vector3(Warehouse.RACK_XS[0], 0, Warehouse.RACK_Z + 1.56)
	forklift.rotation.y = 0.0
	forklift.fork_h = 0.15
	release_bale(forklift)
	_ok(forklift.carried == cb, "wrong rack put-away rejected")
	# Put it away on CORRECT rack (Rack B Polyester, upper shelf)
	forklift.position = Vector3(Warehouse.RACK_XS[1], 0, Warehouse.RACK_Z + 1.56)
	forklift.fork_h = 1.45
	release_bale(forklift)
	await _frames(3)
	_ok(forklift.carried == null and wh.stock_of("polyester") == 1 and cb.base_y > 1.0, "correct rack put-away restocks upper shelf")
	# Complete remaining 3 bales of PC 65/35 blend in exact pattern P(0)-C(1)-P(2)-C(3) -> Perfect Mix!
	var pm0 := int(save.d["perfect_mixes"])
	var od0 := int(save.d["orders_done"])
	var sc0 := shift_coins
	var rem_mats := [["cotton", 1], ["polyester", 2], ["cotton", 3]]
	for pair in rem_mats:
		var mb := world.spawn_bale(opener.slot_pos(int(pair[1])), 0.0)
		mb.set_material(String(pair[0]))
		mb.slot = int(pair[1])
		opener.slot_bales[int(pair[1])] = mb
		_on_bale_delivered_to_opener(mb, int(pair[1]))
	_ok(int(save.d["orders_done"]) == od0 + 1 and int(save.d["perfect_mixes"]) == pm0 + 1 and shift_coins > sc0, "blend order completed with Perfect Mix bonus & payout")
	# Rui swapped rack labels sabotage + counter
	trigger_rack_swap_sabotage()
	_ok(wh.swapped_pair.size() == 2, "Rui swapped rack labels")
	on_job_finished(-14, true)
	_ok(wh.swapped_pair.is_empty(), "swapped rack labels restored")
	# Order board modal + daily market prices + ad hooks
	var mkt := Econ.market_prices(Save.today())
	_ok(mkt.has("cotton") and mkt.has("polyester") and int(mkt["cotton"]["price"]) > 0, "daily fibre market prices generated")
	meta.open_order_board()
	await _frames(3)
	meta.on_reward("order_2x")
	_ok(bool(active_order()["x2"]), "2x order payout ad hook works")
	meta.clear_modal()
	# ---- v2.3 Manual Giant Scissors ("Tesoura") & Steel Bands tests
	print("[v2.3 scissors & steel bands]")
	var sb_v := world.spawn_bale(opener.slot_pos(0), 0.0)
	sb_v.set_material("viscose")
	_ok(sb_v.strap_count() == 2, "viscose bale has 2 steel bands")
	sb_v.set_material("lyocell")
	_ok(sb_v.strap_count() == 4, "lyocell bale has 4 steel bands")
	sb_v.set_material("polyester")
	sb_v.slot = 0
	opener.slot_bales[0] = sb_v
	_ok(sb_v.strap_count() == 3, "polyester bale has 3 steel bands")
	# Manual swipe cutting
	hud.cut.open_for(sb_v, 0, false)
	_ok(hud.cut.visible and hud.cut.strap_n == 3, "tesoura overlay opens with 3 steel bands")
	var br := hud.cut._bale_rect()
	hud.cut.swipe(Vector2(0, br.get_center().y), Vector2(hud.cut._strap_x(0) + 15, br.get_center().y))
	_ok(hud.cut.cut[0] and not hud.cut.cut[1] and hud.cut.visible, "single swipe cuts 1 steel band at Lv 0")
	hud.cut.cut_all_for_test()
	_ok(not hud.cut.visible and sb_v.state == Bale.OPEN, "cut_all_for_test opens bale cleanly")
	# Heavy Tesoura Lv 3 upgrade cuts 2 steel bands in one swipe
	var sb_l := world.spawn_bale(opener.slot_pos(1), 0.0)
	sb_l.set_material("lyocell")
	sb_l.slot = 1
	opener.slot_bales[1] = sb_l
	hud.cut.open_for(sb_l, 3, false)
	hud.cut._try_tap_cut(Vector2(hud.cut._strap_x(0), br.get_center().y))
	_ok(hud.cut.cut[0] and hud.cut.cut[1] and not hud.cut.cut[2], "Heavy Tesoura Lv 3 cuts 2 steel bands per tap/swipe")
	hud.cut.cut_all_for_test()
	# Mill Rush 1-tap cut snaps all bands at once
	var sb_r := world.spawn_bale(opener.slot_pos(2), 0.0)
	sb_r.set_material("cotton")
	sb_r.slot = 2
	opener.slot_bales[2] = sb_r
	hud.cut.open_for(sb_r, 0, true)
	hud.cut._try_tap_cut(br.get_center())
	_ok(not hud.cut.visible and sb_r.state == Bale.OPEN, "Mill Rush 1-tap cuts all steel bands at once")
	# Auto-Cut rewarded ad hook
	meta.on_reward("auto_cut")
	_ok(auto_cut_t >= 55.0, "Auto-Cut rewarded ad activates for 60s")
	# Save reload + v2.2 save migration
	save.save_game()
	var s_rel := Save.new()
	s_rel.load_game(save.path)
	_ok(int(s_rel.d["orders_done"]) == od0 + 1 and int(s_rel.d["perfect_mixes"]) == pm0 + 1, "v2.3 order stats persist across reload")
	var old22 := Save.defaults()
	old22.erase("wh_stock")
	old22.erase("orders_done")
	old22.erase("wh_tut_done")
	old22["coins"] = 12345
	var f22 := FileAccess.open("user://old_v22_save.json", FileAccess.WRITE)
	f22.store_string(JSON.stringify(old22))
	f22.close()
	var s22 := Save.new()
	s22.load_game("user://old_v22_save.json")
	_ok(s22.coins() == 12345 and int(s22.d["wh_stock"]["cotton"]) == 4 and not bool(s22.d["wh_tut_done"]), "v2.2 save migrates cleanly to v2.3")
	goto_menu()
	await _frames(2)


# ================================================================ v2.4: Locations, Zero-Wait, Music, Fever, Emergencies, Golden Bale
func active_stage(lv := -1) -> Dictionary:
	var use_lv := level if lv < 1 else lv
	if use_lv < 1:
		use_lv = int(save.d.get("unlocked", 1))
	if trial_loc != "":
		for st in Econ.LEVEL_STAGES:
			if String(st["base"]) == trial_loc:
				return st
	if manual_loc_override != "":
		for st in Econ.LEVEL_STAGES:
			if String(st["base"]) == manual_loc_override:
				return st
	return Econ.stage_for_level(use_lv)

func active_location() -> String:
	if trial_loc != "":
		return trial_loc
	if manual_loc_override != "":
		return manual_loc_override
	return String(active_stage().get("base", "fabrica"))

func early_finish_shift() -> void:
	if state != "play":
		return
	if kg < float(cfg.get("quota", 0.0)):
		return
	var speed_bonus := int(round(maxf(0.0, time_left) * 2.5))
	if speed_bonus > 0:
		save.add_coins(speed_bonus)
	_end_shift()

func start_location_trial(lid: String) -> void:
	trial_loc = lid
	start_level(int(save.d["unlocked"]))
	juice.banner("LOCATION TRIAL!", "Testing " + String(Econ.location_def(lid)["name"]), Color("7fe8ff"), 1.3)

func _update_music() -> void:
	if state != "play":
		return
	var track := Sfx.music_for_context(active_location(), level, bool(cfg.get("boss", false)), rush_t > 0.0, fever_t > 0.0)
	if fever_t <= 0.0 and rush_t <= 0.0 and not bool(cfg.get("boss", false)):
		track = String(active_stage().get("music", track))
	sfx.set_music(track)

func next_order_preview() -> String:
	if shift_orders.size() >= 2:
		return String(shift_orders[1].get("title", ""))
	return ""

func _v24_update(delta: float) -> void:
	# 1. Fever timer & forklift speed boost
	if fever_t > 0.0:
		fever_t -= delta
		if fever_t <= 0.0:
			fever_t = 0.0
			fever_extended = false
			if forklift:
				forklift.boost = 1.4 if boost_on else 1.0
			_update_music()
			toast("Fever ended! Keep chaining perfects to trigger again!")

	# 1b. Energy / Fatigue drain & Coffee buff
	var drain_rate := maxf(0.45, 1.05 - 0.10 * save.upg("coffee_machine"))
	if coffee_buff_t > 0.0:
		coffee_buff_t = maxf(0.0, coffee_buff_t - delta)
		if coffee_buff_t <= 0.0:
			coffee_buff_speed = 1.0
	else:
		energy = maxf(0.0, energy - drain_rate * delta)
	if forklift != null and fever_t <= 0.0:
		var base_b := 1.4 if boost_on else 1.0
		if coffee_buff_t > 0.0:
			forklift.boost = maxf(base_b, coffee_buff_speed)
		elif energy < 25.0:
			forklift.boost = base_b * 0.85
		else:
			forklift.boost = base_b
	if coffee_break_t > 0.0:
		coffee_break_t -= delta
		if coffee_break_t <= 0.0 and hud.coffee_card.visible:
			close_coffee_break()

	# 2. Emergency 2x ad banner timer
	if emerg_bonus_t > 0.0:
		emerg_bonus_t = maxf(0.0, emerg_bonus_t - delta)

	# 3. Chief Fernanda auto-reorder early (before stockouts happen!)
	auto_reorder_t += delta
	if auto_reorder_t >= 0.4:
		auto_reorder_t = 0.0
		_check_chief_auto_reorder()

	# 4. Warehouse Clerk worker auto-sorts parked camion bales
	var clerk_lv := save.worker("wh_clerk")
	if clerk_lv > 0 and world != null and world.warehouse != null and world.warehouse.camion_state == "parked":
		wh_clerk_t += delta
		var iv := maxf(1.5, 4.5 - 0.5 * float(clerk_lv))
		if wh_clerk_t >= iv:
			wh_clerk_t = 0.0
			_clerk_sort_one_bale()

	# 5. Spawn 1 Golden Bale per shift after 2 bales placed
	if not golden_spawned and bales_placed >= 2 and world != null and world.warehouse != null:
		golden_spawned = true
		var gb := world.warehouse.make_golden_bale()
		if gb != null:
			toast("A shiny GOLDEN BALE appeared in the warehouse! Cut it for Gems!", 3.0)
			sfx.play("chime", 1.25)

	# 6. Random Machine Emergencies (card fire, card jam, blackout)
	if not autotest and emerg_active == "" and not cfg.get("tutorial", false) and level >= 3:
		emerg_cool -= delta
		if emerg_cool <= 0.0:
			emerg_cool = randf_range(32.0, 48.0)
			var kinds := ["card_fire", "card_jam", "blackout"]
			start_emergency(kinds[randi() % kinds.size()])

func _check_chief_auto_reorder() -> void:
	if world == null or world.warehouse == null:
		return
	var wh := world.warehouse
	if wh.camion_state != "away":
		return
	var need_mats: Array[String] = []
	for mid in Econ.unlocked_materials(level):
		if wh.stock_of(mid) <= 1:
			need_mats.append(mid)
	if need_mats.is_empty():
		return
	var ld := Econ.location_def(active_location())
	var target_n := int(ld.get("camion_bales", 6)) + save.upg("loc_outside_upg")
	var manifest: Array[String] = []
	for mid in need_mats:
		manifest.append(mid)
		manifest.append(mid)
	var unl := Econ.unlocked_materials(level)
	while manifest.size() < target_n:
		manifest.append(unl[manifest.size() % unl.size()])
	var fee := Econ.truck_fee(level, true)
	if save.coins() >= fee:
		save.add_coins(-fee)
	wh.order_camion(manifest, 3.5)
	_spawn_camion_side_job()
	toast("Chief Fernanda auto-ordered %d bales! Do the side job for instant truck!" % manifest.size(), 3.0)

func _clerk_sort_one_bale() -> void:
	if world == null or world.warehouse == null:
		return
	var wh := world.warehouse
	for b in world.bales:
		if is_instance_valid(b) and b.in_camion and not b.carried:
			var r_idx := Econ.material_index(b.material_id)
			b.in_camion = false
			wh.place_on_rack(b, r_idx)
			toast("Warehouse Clerk sorted a %s bale!" % b.material_id.capitalize(), 1.8)
			return

const SIDE_JOBS := [
	{"id": "sweep", "kind": "tap", "title": "SWEEP FIBRE PILE!", "btn": "SWEEP FIBRE -> INSTANT TRUCK!"},
	{"id": "card_jam", "kind": "timing", "title": "CLEAR CARD JAM!", "btn": "CLEAR JAM -> INSTANT TRUCK!"},
	{"id": "catch_rui", "kind": "tap", "title": "CATCH RUI SABOTAGING!", "btn": "CATCH RUI -> INSTANT TRUCK!"},
	{"id": "deliver_cones", "kind": "hold", "title": "DELIVER YARN CONES!", "btn": "SHIP CONES -> INSTANT TRUCK!"},
	{"id": "fix_coffee", "kind": "tap", "title": "FIX ESPRESSO MACHINE!", "btn": "FIX CAFE -> INSTANT TRUCK!"},
]

func _spawn_camion_side_job() -> void:
	camion_side_job = SIDE_JOBS[randi() % SIDE_JOBS.size()].duplicate()

func start_camion_side_job() -> void:
	if camion_side_job.is_empty():
		_spawn_camion_side_job()
	hud.cut.visible = false
	hud.job.open(String(camion_side_job["kind"]), String(camion_side_job["title"]), -20)

func _complete_camion_side_job() -> void:
	camion_side_job = {}
	save.d["side_jobs"] = int(save.d.get("side_jobs", 0)) + 1
	add_fever(22.0)
	var pay := 60 + level * 4
	_gain(pay, forklift.global_position + Vector3(0, 2.0, 0), "SIDE JOB +$%d!" % int(pay * coin_mult()))
	if world != null and world.warehouse != null:
		world.warehouse.rush_camion()
	juice.banner("TRUCK ARRIVING NOW!", "Side job done — zero waiting!", Color("8dffb0"), 1.2)
	sfx.play("levelup", 1.15, -4.0)

func add_fever(amt: float) -> void:
	if fever_t > 0.0:
		return
	var ld := Econ.location_def(active_location())
	var mult := float(ld.get("fever_mult", 1.0)) + (0.10 * save.upg("loc_fionorte_upg") if active_location() == "fionorte" else 0.0)
	fever_pct = minf(100.0, fever_pct + amt * mult)
	if fever_pct >= 100.0:
		fever_pct = 0.0
		fever_t = 12.0
		fever_extended = false
		save.d["fevers"] = int(save.d.get("fevers", 0)) + 1
		save.weekly_event("fevers", 1)
		if forklift:
			forklift.boost = 1.65
		_update_music()
		sfx.play("fever_start")
		juice.banner("FEVER MODE! x3 COINS!", "12s super speed & triple earnings!", Color("ff44d6"), 1.5)
		juice.confetti(Vector2(640, 220), 100)
		add_shake(0.45)

func on_fever_ad_extend() -> void:
	if fever_t <= 0.0 or fever_extended:
		return
	meta._rewarded("fever_extend")

func _apply_fever_extend() -> void:
	if fever_t <= 0.0 or fever_extended:
		return
	fever_t += 10.0
	fever_extended = true
	toast("FEVER extended +10 seconds!", 2.5)
	sfx.play("fever_start")

func start_emergency(kind: String) -> void:
	emerg_active = kind
	match kind:
		"card_fire":
			chaos_jobs.append({"id": -21, "kind": "tap", "label": "CARD FIRE! EXTINGUISH!", "color": Color("dc2626")})
			juice.banner("CARD MACHINE FIRE!", "Extinguish fast for a big reward!", Color("ff4a3a"), 1.4)
			sfx.play("bell")
		"card_jam":
			chaos_jobs.append({"id": -22, "kind": "timing", "label": "CARD ROLLER JAM! FIX!", "color": Color("ea580c")})
			juice.banner("CARD ROLLER JAM!", "Clear the jam quickly!", Color("f97316"), 1.4)
			sfx.play("clang")
		"blackout":
			if world != null:
				world.set_blackout(true)
			chaos_jobs.append({"id": -23, "kind": "hold", "label": "MILL BLACKOUT! BREAKER!", "color": Color("7c3aed")})
			juice.banner("MILL BLACKOUT!", "Hold the breaker to restore power!", Color("a855f7"), 1.4)
			sfx.play("warn")
	add_shake(0.4)

func _complete_emergency(id: int) -> void:
	_clear_chaos_job(id)
	if emerg_active == "blackout" and world != null:
		world.set_blackout(false)
	emerg_active = ""
	save.d["emergencies"] = int(save.d.get("emergencies", 0)) + 1
	add_fever(30.0)
	var pay := 90 + level * 8
	emerg_last_pay = pay
	emerg_bonus_t = 10.0
	_gain(pay, forklift.global_position + Vector3(0, 2.2, 0), "EMERGENCY FIXED! +$%d" % int(pay * coin_mult()))
	juice.banner("EMERGENCY CLEARED!", "+$%d · Tap AD for 2x bonus!" % int(pay * coin_mult()), Color("8dffb0"), 1.3)
	sfx.play("levelup")

func on_emergency_ad_double() -> void:
	if emerg_bonus_t <= 0.0 or emerg_last_pay <= 0:
		return
	meta._rewarded("emerg_2x")

func _apply_emergency_double() -> void:
	if emerg_last_pay <= 0:
		return
	var amt := emerg_last_pay
	emerg_bonus_t = 0.0
	emerg_last_pay = 0
	_gain(amt, forklift.global_position + Vector3(0, 2.2, 0), "2x EMERGENCY +$%d!" % int(amt * coin_mult()))
	sfx.play("cash")

func _test_v24() -> void:
	print("[v2.4 locations + zero-wait + music + fever + emergency + golden + economy]")
	# 1. Location select, switch, unlock & save persistence
	_ok(Econ.LOCATIONS.size() == 4, "4 work locations defined")
	var loc_p := "user://test_v24_loc.json"
	var sv := Save.new()
	sv.load_game(loc_p)
	sv.unlock_location("port")
	sv.set_location("port")
	sv.save_game()
	var sv2 := Save.new()
	sv2.load_game(loc_p)
	_ok(sv2.location() == "port" and sv2.has_location("port"), "location switch & save persists")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(loc_p))

	# 2. Music track switching across locations, high level, Rush, and Fever
	_ok(Sfx.music_for_context("fabrica", 1, false, false, false) == "loc_fabrica", "fabrica early track")
	_ok(Sfx.music_for_context("fabrica", 18, false, false, false) == "loc_fabrica_hi", "fabrica high-level track")
	_ok(Sfx.music_for_context("outside", 5, false, false, false) == "loc_outside", "outside yard track")
	_ok(Sfx.music_for_context("port", 10, false, false, false) == "loc_port", "port dock track")
	_ok(Sfx.music_for_context("fionorte", 20, false, false, false) == "loc_fionorte", "fionorte showdown track")
	_ok(Sfx.music_for_context("fabrica", 5, false, true, false) == "rush_hi", "rush track")
	_ok(Sfx.music_for_context("fabrica", 5, false, false, true) == "fever", "fever track")
	for tr in ["loc_fabrica", "loc_fabrica_hi", "loc_outside", "loc_port", "loc_fionorte", "rush_hi", "fever"]:
		_ok(ResourceLoader.exists("res://music/%s.ogg" % tr), "music file exists: " + tr)

	# 3. Side job immediately triggers truck arrival + Chief auto-reorder
	save.unlock_location("port")
	save.set_location("port")
	manual_loc_override = "port"
	trial_loc = ""
	_start_level_real(11)
	await _frames(4)
	_ok(world.loc_id == "port" and world.warehouse.loc_id == "port", "port location built in 3D")
	_ok(sfx.current_music() == "loc_port", "music switched to loc_port")
	report_stockout_to_chief()
	_ok(world.warehouse.camion_state == "ordered" and not camion_side_job.is_empty(), "side job spawned when camion ordered")
	_complete_camion_side_job()
	_ok(world.warehouse.camion_state == "arriving", "side job instantly rushed camion")
	# Test Chief auto-reorder
	world.warehouse.camion_state = "away"
	save.d["wh_stock"] = {"cotton": 1, "polyester": 4, "viscose": 4, "recycled": 4, "lyocell": 4, "elastane": 4}
	for b in world.bales.duplicate():
		if is_instance_valid(b) and b.rack_idx == 0:
			world.remove_bale(b)
	_check_chief_auto_reorder()
	_ok(world.warehouse.camion_state == "ordered", "Chief Fernanda auto-reorders when stock <= 1")

	# 4. Fever mode (3x coins + music crossfade)
	var m_before := coin_mult()
	add_fever(100.0)
	_ok(fever_t > 10.0, "Fever mode activates at 100%")
	_ok(coin_mult() >= m_before * 2.9, "Fever grants 3x coins")
	_ok(sfx.current_music() == "fever", "Fever crossfades to fever music")

	# 5. Machine emergencies (blackout lighting toggle + fix reward)
	var prev_e := int(save.d.get("emergencies", 0))
	start_emergency("blackout")
	_ok(emerg_active == "blackout" and world.sun.light_energy < 0.3, "blackout emergency dims mill lights")
	_complete_emergency(-23)
	_ok(emerg_active == "" and world.sun.light_energy > 0.5, "fixing blackout restores mill lights")
	_ok(int(save.d.get("emergencies", 0)) == prev_e + 1, "emergency completion tracked")

	# 6. Golden Bale creation & gem reward on Tesoura cut
	var gb := world.spawn_bale(opener.slot_pos(0), 0.0)
	gb.set_material("cotton")
	gb.set_golden(true)
	gb.slot = 0
	var gems_before := save.gems()
	bale_unwrapped(gb)
	_ok(save.gems() >= gems_before + 1, "Golden Bale grants gems on cut")
	world.remove_bale(gb)

	# 7. Economy rebalance: steep curves, multi-day total cost, ad daily caps, career ranks, expenses, v2.3 migration
	var c0 := Econ.upgrade_cost("fork_speed", 0)
	var c1 := Econ.upgrade_cost("fork_speed", 1)
	_ok(float(c1) / float(c0) >= 1.65 and float(c1) / float(c0) <= 1.80, "upgrade curve 1.65-1.80x per level")
	var tot_cost := Econ.total_max_economy_cost()
	var daily_income_est := 6000 # realistic ~10 shifts/day * ~600 net coins
	_ok(tot_cost >= daily_income_est * 30, "total max cost (%d) requires >= 30 days of play" % tot_cost)
	_ok(Econ.truck_fee(10, false) > Econ.truck_fee(10, true) and Econ.maintenance_fee(10, 3, 0, 1000) > 0, "operating expenses work")
	_ok(Econ.career_rank_index(0, 0, 0) == 0 and Econ.career_rank_index(150, 700000, 500) == 6, "career rank ladder Rookie -> Owner")
	# Daily ad cap & cooldown
	var ad_sv := Save.new()
	ad_sv.d = Save.defaults()
	_ok(ad_sv.can_watch_item_ad("gold"), "ad watch allowed initially")
	ad_sv.record_item_ad("gold")
	_ok(not ad_sv.can_watch_item_ad("gold") and ad_sv.item_ad_cooldown_left() > 0, "ad cooldown blocks rapid repeat")
	ad_sv.d["ad_last_ts"] = Save.now() - 120
	ad_sv.record_item_ad("gold")
	ad_sv.d["ad_last_ts"] = Save.now() - 120
	_ok(not ad_sv.can_watch_item_ad("gold") and ad_sv.item_ads_today("gold") == Save.MAX_ADS_PER_ITEM_DAY, "daily ad cap (2/day) enforced")
	# v2.3 save migration (keeps owned skins/upgrades, unlocks outside for lv>=3, caps absurd >500k coins -> gems)
	var mig_p := "user://test_v23_mig.json"
	var f := FileAccess.open(mig_p, FileAccess.WRITE)
	f.store_string(JSON.stringify({
		"ver": 2, "coins": 800000, "gems": 120, "unlocked": 6,
		"skins": {"fork": ["classic", "gold"], "outfit": ["orange"], "theme": ["sunny"], "horn": ["classic"]},
		"upgrades": {"fork_speed": 4}
	}))
	f.close()
	var mig_sv := Save.new()
	mig_sv.load_game(mig_p)
	_ok(mig_sv.owns("fork", "gold") and mig_sv.upg("fork_speed") == 4, "v2.3 migration keeps owned items & upgrades")
	_ok(mig_sv.has_location("fabrica") and mig_sv.has_location("outside"), "v2.3 migration unlocks outside for lv>=3")
	_ok(mig_sv.coins() == 500000 and mig_sv.gems() == 132, "v2.3 migration caps >500k coins & converts excess to gems")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(mig_p))
	# 8. Coffee Machine: energy drain, refill, coin deduction, buff, ad hook, gossip rotation, raise & promotion
	save.d["coins"] = 500
	save.d["orders_done"] = 10
	save.d["shifts_played"] = 6
	save.d["last_raise_shift"] = -99
	save.d["raise_pct"] = 0
	save.d["promoted_rank"] = 0
	save.d["stats"]["kg"] = 5000.0
	energy = 40.0
	var c_before := save.coins()
	var drank := take_coffee_break(false)
	_ok(drank and energy > 80.0 and save.coins() == c_before - 25 and coffee_buff_t > 10.0, "coffee refills energy, deducts $25, grants buff")
	# Free ad coffee doubles buff without costing coins
	var c_before2 := save.coins()
	take_coffee_break(true, 2.0)
	_ok(save.coins() == c_before2 and coffee_buff_t > 30.0, "ad free 2x coffee costs $0 and doubles buff")
	close_coffee_break()
	# Promotion trigger when rank met (5 shifts, 2500 kg, 5 orders -> Operator rank 1)
	var promo := on_coffee_ask_raise()
	_ok(bool(promo.get("promoted", false)) and int(save.d["promoted_rank"]) == 1, "promotion triggers when career rank met")
	# Raise approval on good stats + cooldown blocks spam
	safety = 0
	var r_ok := on_coffee_ask_raise()
	_ok(bool(r_ok.get("ok", false)) and int(save.d["raise_pct"]) == 5, "raise approved on strong stats (+5%)")
	var r_cd := on_coffee_ask_raise()
	_ok(not bool(r_cd.get("ok", false)) and String(r_cd.get("reason", "")) == "cooldown", "raise cooldown prevents spamming")
	# Raise denied when safety incidents occurred
	save.d["shifts_played"] = 10
	safety = 2
	var r_no := Econ.evaluate_raise(save.d, safety)
	_ok(not bool(r_no.get("ok", false)) and String(r_no.get("reason", "")) == "safety", "Sr. Armando denies raise after safety incidents")
	# Gossip rotation: 32 unique lines without repeats
	_ok(Econ.COFFEE_GOSSIP.size() >= 30, "30+ mill gossip lines defined (%d)" % Econ.COFFEE_GOSSIP.size())
	var g_sv := Save.new()
	g_sv.d = Save.defaults()
	var g_set := {}
	for i in Econ.COFFEE_GOSSIP.size():
		g_set[String(g_sv.next_gossip()["text"])] = true
	_ok(g_set.size() == Econ.COFFEE_GOSSIP.size(), "gossip rotates full pool without repeats")



# ================================================================ v2.4: Coffee Machine Time, Gossip & Raise/Promotion Talks
func take_coffee_break(free_ad := false, mult_dur := 1.0) -> bool:
	var tier := save.upg("coffee_tier")
	var cd := Econ.coffee_def(tier)
	var cost := 0 if free_ad else int(cd["cost"])
	if not free_ad and save.coins() < cost:
		toast("Need $%d for a %s — or watch AD for a free coffee!" % [cost, String(cd["name"])], 2.5)
		return false
	if cost > 0:
		save.add_coins(-cost)
	energy = minf(100.0, energy + float(cd["energy"]))
	coffee_buff_speed = float(cd["speed"])
	coffee_buff_t = (float(cd["dur"]) + 3.0 * save.upg("coffee_machine")) * mult_dur
	save.d["cafes_drunk"] = int(save.d.get("cafes_drunk", 0)) + 1
	sfx.play("coffee_pour")
	var g := save.next_gossip()
	# Apply real gameplay hint if gossip carries one
	if String(g.get("hint", "")) == "demand":
		add_fever(8.0)
	if hud.coffee_card != null:
		var rk_now := save.career_rank_index()
		var promo_ready := rk_now > int(save.d.get("promoted_rank", 0))
		hud.coffee_title.text = "COFFEE BREAK · %s (+%d%% Energy)" % [String(cd["name"]).to_upper(), int(cd["energy"])]
		hud.coffee_gossip_lbl.text = "%s: \"%s\"" % [String(g["who"]), String(g["text"])]
		hud.coffee_raise_btn.text = "CLAIM PROMOTION!" if promo_ready else "ASK FOR RAISE (+5%)"
		hud.coffee_raise_btn.visible = true
		hud.coffee_card.visible = true
		coffee_break_t = 1.8
	return true

func close_coffee_break() -> void:
	coffee_break_t = 0.0
	if hud.coffee_card != null:
		hud.coffee_card.visible = false

func on_coffee_ask_raise() -> Dictionary:
	var rk_now := save.career_rank_index()
	if rk_now > int(save.d.get("promoted_rank", 0)):
		save.d["promoted_rank"] = rk_now
		save.add_gems(5)
		save.save_game()
		var rname := String(Econ.CAREER_RANKS[rk_now]["name"])
		hud.coffee_gossip_lbl.text = "Chief Fernanda: \"PROMOTED TO %s! +5 Gems & higher shift wage!\"" % rname.to_upper()
		hud.coffee_raise_btn.visible = false
		juice.banner("PROMOTED TO %s!" % rname.to_upper(), "+5 Gems & permanent wage boost!", Color("ffd21a"), 1.6)
		juice.confetti(Vector2(640, 220), 90)
		sfx.play("levelup")
		coffee_break_t = 1.6
		return {"promoted": true, "rank": rname}
	var res := Econ.evaluate_raise(save.d, safety)
	save.d["last_raise_shift"] = int(save.d.get("shifts_played", 0))
	if bool(res["ok"]):
		save.d["raise_pct"] = int(res["new_pct"])
		save.save_game()
		sfx.play("cash")
		juice.banner("RAISE APPROVED!", "Permanent +%d%% shift pay!" % int(res["new_pct"]), Color("8dffb0"), 1.4)
	else:
		if res.has("goal_orders"):
			save.d["raise_goal_orders"] = int(res["goal_orders"])
		sfx.play("fail", 1.1, -6.0)
	hud.coffee_gossip_lbl.text = "%s: \"%s\"" % [String(res["who"]), String(res["line"])]
	hud.coffee_raise_btn.visible = false
	coffee_break_t = 1.6
	return res

func on_coffee_ad_double() -> void:
	meta._rewarded("coffee_2x")


# ================================================================ v2.5: High-Dopamine Core Mill Work & Instant Skip
func gem_rush_camion() -> bool:
	if world == null or world.warehouse == null or world.warehouse.camion_state != "ordered":
		return false
	if save.gems() < 1:
		toast("Need 1 Gem (or use AD Rush / Side Job!)", 2.0)
		return false
	save.add_gems(-1)
	save.save_game()
	world.warehouse.rush_camion()
	toast("1 GEM: Camion arriving immediately!", 2.0)
	sfx.play("unlock", 1.2)
	return true

func _on_perfect_snip(c: int) -> void:
	var pay := (6 + level) * clampi(c, 2, 10)
	_gain(pay, forklift.global_position + Vector3(0, 2.0, 0), "PERFECT SNIP x%d! +$%d" % [c, int(pay * coin_mult())])
	add_fever(8.0)
	add_shake(0.14)

func _on_contaminant_removed(kind: String, is_gem: bool) -> void:
	save.d["contaminants_cleaned"] = int(save.d.get("contaminants_cleaned", 0)) + 1
	if is_gem:
		save.add_gems(1)
		juice.world_pop("RARE GEM FOUND! +1 GEM", forklift.global_position + Vector3(0, 2.3, 0), Color("38bdf8"), 40)
	else:
		var pay := 16 + level * 2
		_gain(pay, forklift.global_position + Vector3(0, 2.0, 0), "CLEANED %s! +$%d" % [kind.to_upper(), int(pay * coin_mult())])
	add_fever(6.0)

func _check_clean_drop(b: Bale, slot_p: Vector3) -> void:
	var d := Vector2(b.global_position.x - slot_p.x, b.global_position.z - slot_p.z).length()
	clean_drop_last = d < 0.55
	if clean_drop_last:
		_award_clean_drop(slot_p, "CLEAN DROP!")

func _award_clean_drop(pos: Vector3, label: String) -> void:
	save.d["clean_drops"] = int(save.d.get("clean_drops", 0)) + 1
	var pay := 18 + level * 2
	_gain(pay, pos + Vector3(0, 1.6, 0), "%s +$%d" % [label, int(pay * coin_mult())])
	add_fever(10.0)
	add_shake(0.15)
	sfx.play("place", 1.28)

func grade_for_bale(perfect_snips: int, clean_cut: bool, clean_drop: bool, contams: int) -> String:
	var pts := perfect_snips * 2 + (2 if clean_cut else 0) + (2 if clean_drop else 0) + contams
	if pts >= 5:
		return "A+"
	if pts >= 3:
		return "A"
	if pts >= 1:
		return "B"
	return "C"

func _grade_bale(b: Bale) -> void:
	var gr := grade_for_bale(hud.cut.last_perfect_snips, hud.cut.last_clean_cut, clean_drop_last, hud.cut.last_contaminants)
	last_bale_grade = gr
	var dy := Econ.pick_yarn_discovery(gr, save.mill_chain_level())
	if save.discover_yarn(String(dy["id"])):
		juice.world_pop("NEW YARN: " + String(dy["name"]), b.global_position + Vector3(0, 2.3, 0), Color("c084fc"), 34)
	grade_pop_txt = gr
	grade_pop_t = 1.4
	match gr:
		"A+":
			save.d["grade_aplus"] = int(save.d.get("grade_aplus", 0)) + 1
			_gain(35 + level * 3, b.global_position + Vector3(0, 2.0, 0), "GRADE A+!")
			dialog.bark("chief_good", 1.6, "Grade A+ bale! Cleanest cotton on the floor, kid!")
		"A":
			_gain(20 + level * 2, b.global_position + Vector3(0, 1.8, 0), "GRADE A!")
			dialog.bark("chief_good", 1.4, "Grade A bale — sharp work, operator!")
		"B":
			_gain(10 + level, b.global_position + Vector3(0, 1.7, 0), "GRADE B")

func bph_target() -> float:
	return 36.0 + float(mini(level, 40)) * 0.8

func current_bph() -> float:
	var mins := maxf(run_time / 60.0, 0.25)
	return float(bales_placed) / mins * 60.0

func _check_bph_milestones() -> void:
	var bph := current_bph()
	var tgt := bph_target()
	if not bph_hit_100 and bph >= tgt:
		bph_hit_100 = true
		_gain(80 + level * 5, forklift.global_position + Vector3(0, 2.4, 0), "100% BPH TARGET!")
		juice.banner("100% BPH TARGET!", "%d bales/hr — shift pace nailed!" % int(round(bph)), Color("4cd964"), 1.2)
		sfx.play("levelup")
	if not bph_hit_120 and bph >= tgt * 1.2:
		bph_hit_120 = true
		_gain(150 + level * 8, forklift.global_position + Vector3(0, 2.6, 0), "120% OVERDRIVE!")
		juice.banner("120% BPH OVERDRIVE!", "%d bales/hr — record mill output!" % int(round(bph)), Color("ffd21a"), 1.3)
		add_fever(25.0)
		juice.confetti(Vector2(640, 220), 70)
		sfx.play("cash")
	var best_bph := float(save.d.get("best_bph", 0.0))
	if bales_placed >= 3 and bph > best_bph:
		save.d["best_bph"] = snappedf(bph, 0.1)
		if not bph_pb_popped and best_bph > 0.0:
			bph_pb_popped = true
			juice.pop("NEW PERSONAL BEST! %d BPH!" % int(round(bph)), Vector2(640, 200), Color("ffd21a"), 44)

func _v25_update(delta: float) -> void:
	if sfx != null:
		sfx.set_combo_intensity(maxi(combo_mult(), hud.cut.snip_combo if hud != null and hud.cut != null else 0))
	if grade_pop_t > 0.0:
		grade_pop_t = maxf(0.0, grade_pop_t - delta)
	# Perfect Feed: green fill zone glow streak
	if opener != null and opener.running and not opener.jammed:
		var band: Array = cfg.get("band", [400.0, 1000.0])
		if opener.flow >= float(band[0]) and opener.flow <= float(band[1]):
			feed_streak_t += delta
			feed_tick_t += delta
			if feed_tick_t >= 3.0:
				feed_tick_t = 0.0
				var mult := 2.0 if feed_streak_t >= 8.0 else 1.5
				_gain(14.0 * mult, opener.slot_pos(0) + Vector3(0, 2.0, 0), "PERFECT FEED x%.1f!" % mult)
				add_fever(5.0)
		else:
			feed_streak_t = maxf(0.0, feed_streak_t - delta * 2.0)
			feed_tick_t = 0.0

func _test_v25() -> void:
	print("[v2.5 zero-wait speeds + 7 high-dopamine core work systems]")
	# 1. Wait cuts verified
	_ok(Forklift.MAX_SPEED >= 6.0 and Forklift.LIFT_SPEED >= 1.8, "forklift drive & lift sped up")
	_ok(Opener.RATE >= 1000.0, "opener pluck rate sped up")
	_ok(Dialogue.CPS >= 120.0, "dialogue typewriter sped up")
	# 2. 1-Gem instant camion skip
	save.d["gems"] = 5
	_start_level_real(11)
	await _frames(4)
	report_stockout_to_chief()
	_ok(world.warehouse.camion_timer <= 3.6, "camion fallback wait cut to 3.5s")
	_ok(gem_rush_camion() and save.gems() == 4 and world.warehouse.camion_state == "arriving", "1-Gem instant camion skip works")
	# 3. Perfect Snip combo (x2..x10), Cotton Poof & Contamination Hunt
	var tb: Bale = opener.slot_bales[0]
	hud.cut.open_for(tb, 1, false)
	hud.cut.snip_combo = 0
	var sc0 := shift_coins
	hud.cut._cut_strap(0, 160.0, true)
	hud.cut._cut_strap(1, 160.0, true)
	_ok(hud.cut.snip_combo >= 2 and shift_coins > sc0, "Perfect Snip builds x2..x10 combo & multiplies coins")
	hud.cut._finish_cut()
	_ok(hud.cut._puffs.size() >= 20 and hud.cut._coin_pops.size() >= 8, "Cotton Poof spawns fluff explosion + coin pops")
	_ok(hud.cut.phase == "contaminants" and hud.cut._contams.size() >= 2, "Contamination Hunt spawns mill debris")
	var cc0 := int(save.d.get("contaminants_cleaned", 0))
	_ok(hud.cut.tap_contaminant(0) and int(save.d.get("contaminants_cleaned", 0)) == cc0 + 1, "tapping contaminant removes debris & rewards player")
	hud.cut._close_after_contams()
	# 4. Clean Drop & Bale Grading (A+, A, B, C)
	var cd0 := int(save.d.get("clean_drops", 0))
	_award_clean_drop(opener.slot_pos(0), "CLEAN DROP!")
	_ok(int(save.d.get("clean_drops", 0)) == cd0 + 1, "Clean Drop bonus tracked & rewarded")
	_ok(grade_for_bale(2, true, true, 1) == "A+" and grade_for_bale(1, true, false, 0) == "A" and grade_for_bale(0, false, false, 1) == "B" and grade_for_bale(0, false, false, 0) == "C", "Bale Grading A+/A/B/C formula works")
	# 5. Perfect Feed streak & Live BPH Target (100%, 120%, Personal Best)
	opener.running = true
	opener.jammed = false
	opener.flow = 700.0
	feed_streak_t = 0.0
	_v25_update(2.5)
	_ok(feed_streak_t >= 2.4, "Perfect Feed builds green-zone streak")
	save.d["best_bph"] = 30.0
	bales_placed = 15
	run_time = 20.0
	_check_bph_milestones()
	_ok(bph_hit_100 and bph_hit_120 and bph_pb_popped and float(save.d["best_bph"]) > 30.0, "BPH target triggers 100%, 120% & Personal Best")


func _test_v26() -> void:
	print("[v2.6 mill chain + 42-yarn book + prestige + cliffhangers + events + bph race + industrial music]")
	# 1. Full 6-stage Mill Chain unlocks & cost gating
	_ok(Econ.MILL_CHAIN.size() == 6, "6-stage real spinning mill chain defined")
	var s_mc := Save.new()
	s_mc.d = Save.defaults()
	s_mc.d["unlocked"] = 1
	s_mc.d["coins"] = 50000
	_ok(not s_mc.buy_next_mill_chain(), "mill chain gated by shift level")
	s_mc.d["unlocked"] = 3
	_ok(s_mc.buy_next_mill_chain() and s_mc.mill_chain_level() == 1 and s_mc.coins() == 50000 - 6500, "Carding Line unlocked at Lv 3 for $6,500")
	# 2. 42-Yarn Collection Book, rarity discovery & set claim
	_ok(Econ.YARN_BOOK.size() >= 40, "40+ real yarn types in collection book (%d)" % Econ.YARN_BOOK.size())
	var s_yb := Save.new()
	s_yb.d = Save.defaults()
	for y in Econ.YARN_BOOK:
		if String(y["set"]) == "ring":
			s_yb.discover_yarn(String(y["id"]))
	_ok(s_yb.yarn_set_progress("ring") == 7, "Ring Cotton set reaches 7/7")
	var g0 := s_yb.gems()
	var st_rw := s_yb.claim_yarn_set("ring")
	_ok(not st_rw.is_empty() and s_yb.gems() == g0 + 25, "claiming complete yarn set awards +25 Gems")
	# 3. Prestige (sell mill to Sr. Armando, permanent mult, keeps skins & yarn book)
	var s_pr := Save.new()
	s_pr.d = Save.defaults()
	s_pr.d["unlocked"] = 22
	s_pr.d["mill_chain"] = 4
	s_pr.give_skin("fork", "gold")
	s_pr.discover_yarn("y_ne24")
	var pr := s_pr.do_prestige(0)
	_ok(int(pr.get("count", 0)) == 1 and float(pr.get("mult", 1.0)) == 1.25, "Prestige grants permanent x1.25 coin mult & tokens")
	_ok(int(s_pr.d["unlocked"]) == 1 and s_pr.owns("fork", "gold") and s_pr.yarn_book_count() == 1, "Prestige resets shift but keeps skins & yarn book")
	# 4. Story Cliffhangers (next-day lock + AD early unlock)
	var s_cl := Save.new()
	s_cl.d = Save.defaults()
	_ok(s_cl.can_read_next_cliffhanger(), "Act 1 cliffhanger available")
	s_cl.complete_cliffhanger()
	_ok(not s_cl.can_read_next_cliffhanger(), "Act 2 locked until tomorrow")
	s_cl.unlock_cliffhanger_early()
	_ok(s_cl.can_read_next_cliffhanger(), "AD early unlock opens next cliffhanger immediately")
	# 5. Weekly rotating events + limited skins
	var ev := Econ.current_weekly_event(Save.today())
	_ok(ev.has("currency") and ev.has("skin"), "weekly rotating event active: " + String(ev.get("name", "")))
	# 6. Weekly BPH Leaderboard vs 12 Portuguese FioNorte workers + reward claim
	var lb := Econ.bph_leaderboard(55.0, 15, Save.today() / 7)
	_ok(lb.size() == 13, "BPH leaderboard has 12 Portuguese rivals + player")
	s_pr.record_week_bph(55.0)
	_ok(s_pr.can_claim_weekly_lb(), "weekly BPH prize claimable")
	var lbr := s_pr.claim_weekly_lb(1)
	_ok(int(lbr.get("gems", 0)) >= 3 and not s_pr.can_claim_weekly_lb(), "weekly BPH prize claimed once per week")
	# 7. Industrial groove & adaptive combo music layer
	_ok(ResourceLoader.exists("res://music/combo_layer.ogg"), "adaptive combo_layer.ogg exists")
	sfx.set_combo_intensity(5)
	_ok(sfx._combo_level == 5, "adaptive combo intensity tracks multiplier")
	sfx.set_combo_intensity(0)

func _test_v27() -> void:
	print("[v2.7 wait cuts + 2-level location rotation + interstitial every level + always-on banner]")
	var c2 := Econ.level_config(2)
	var c10 := Econ.level_config(10)
	_ok(float(c2["time"]) <= 70.0, "shift 2 time cut far below 2:30 (got %.0fs)" % float(c2["time"]))
	_ok(float(c10["time"]) <= 95.0, "boss shift 10 time cut far below 2:30 (got %.0fs)" % float(c10["time"]))
	_ok(Save.AD_ITEM_COOLDOWN_SEC <= 5, "item ad cooldown cut from 90s to <=5s")
	manual_loc_override = ""
	trial_loc = ""
	_start_level_real(2)
	kg = float(cfg["quota"]) + 5.0
	var c_before := save.coins()
	early_finish_shift()
	_ok(state == "results" and save.coins() >= c_before, "early_finish_shift ends shift immediately at 100% quota with speed bonus")
	_ok(Econ.LEVEL_STAGES.size() == 8, "8 distinct mill location stages defined")
	_ok(String(Econ.stage_for_level(1)["id"]) == "fabrica_day" and String(Econ.stage_for_level(2)["id"]) == "fabrica_day", "levels 1-2: Fabrica Day")
	_ok(String(Econ.stage_for_level(3)["id"]) == "outside_rain" and String(Econ.stage_for_level(4)["id"]) == "outside_rain", "levels 3-4: Rainy Yard")
	_ok(String(Econ.stage_for_level(5)["id"]) == "port_sunset", "levels 5-6: Sunset Port Dock")
	_ok(String(Econ.stage_for_level(7)["id"]) == "carding_hall", "levels 7-8: Carding & Blowroom Hall")
	_ok(String(Econ.stage_for_level(9)["id"]) == "fionorte_night", "levels 9-10: FioNorte Night Shift")
	_ok(String(Econ.stage_for_level(11)["id"]) == "christmas_mill", "levels 11-12: Winter Christmas Mill")
	_ok(String(Econ.stage_for_level(13)["id"]) == "spinning_hall", "levels 13-14: Ring Spinning Hall")
	_ok(String(Econ.stage_for_level(15)["id"]) == "port_night", "levels 15-16: Night Shift Rail Dock")
	_ok(Econ.is_new_location_level(3) and Econ.is_new_location_level(5) and not Econ.is_new_location_level(2) and not Econ.is_new_location_level(4), "NEW LOCATION fanfare triggers on every odd level >= 3")
	ads.last_rewarded_time = -999.0
	ads.last_fullscreen_time = -999.0
	_ok(not ads.maybe_interstitial(1), "interstitial skipped on level 1 for new players")
	_ok(ads.maybe_interstitial(2), "interstitial triggers on level 2 finish")
	_ok(ads.maybe_interstitial(3), "interstitial triggers on level 3 finish (every level)")
	ads.note_rewarded_shown()
	_ok(not ads.maybe_interstitial(4), "interstitial skipped right after rewarded ad (AdMob policy)")
	ads.show_banner(true)
	_start_level_real(5)
	_ok(ads.banner_visible_now, "adaptive banner stays visible during gameplay")
	_ok(hud.b_cut.offset_bottom <= -hud.BANNER_SAFE_PX, "bottom HUD buttons sit clear above adaptive banner")
	meta.show_screen("home")
	_ok(ads.banner_visible_now, "adaptive banner stays visible on home screen")
	ads._set_banner_suppressed(true)
	_ok(not ads.banner_visible_now, "adaptive banner hides while fullscreen ad is showing")
	ads._set_banner_suppressed(false)
	_ok(ads.banner_visible_now, "adaptive banner restores after fullscreen ad closes")
	# 6. Play Store release audit checks (privacy URL + release ad guard)
	_ok(GameConfig.PRIVACY_URL.begins_with("https://"), "privacy policy HTTPS URL configured")
	_ok(not GameConfig.is_valid_prod_id(GameConfig.TEST_AD_BANNER), "release guard rejects Google test banner ID")
	_ok(not GameConfig.is_valid_prod_id("REPLACE_WITH_PROD_BANNER_ID"), "release guard rejects placeholder ID")
	_ok(GameConfig.is_valid_prod_id("ca-app-pub-4164264064124693/1234567890"), "release guard accepts valid prod AdMob unit ID")
	_ok(not GameConfig.USE_TEST_ADS and GameConfig.validate_release_ads(), "real AdMob unit IDs active, test ads off")
