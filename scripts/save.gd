class_name Save
extends RefCounted
## JSON save game. All persistent player progress lives in d.

const PATH := "user://yarntown_save.json"
var d: Dictionary = {}
var path := PATH

static func defaults() -> Dictionary:
	return {
		"ver": 2,
		"coins": GameConfig.START_COINS,
		"gems": GameConfig.START_GEMS,
		"stars": [],            # per level, index 0 = level 1
		"best": [],             # best kg per level
		"unlocked": 1,          # highest playable level
		"upgrades": {},
		"workers": {},
		"skins": {"fork": ["classic"], "outfit": ["orange"], "theme": ["sunny"], "horn": ["classic"]},
		"equip": {"fork": "classic", "outfit": "orange", "theme": "sunny", "horn": "classic"},
		"rush_boosts": 0,       # v2.2: start-a-shift-in-Mill-Rush boosts
		"rush_total": 0,
		"trophies": 0,          # v2.2: rival showdown wins
		"vip_done": 0,
		"fabrics_seen": 0,
		"daily_auto_day": 0,
		"wh_stock": {"cotton": 4, "polyester": 4, "viscose": 4, "recycled": 4, "lyocell": 4, "elastane": 4},
		"orders_done": 0,
		"camions_unloaded": 0,
		"perfect_mixes": 0,
		"wh_tut_done": false,
		"stockout_tut_done": false,
		"ad_progress": {},      # skin id -> ads watched
		"login_day": 0,         # how many calendar days claimed (0..7 cycle)
		"login_last": -1,       # day number last claimed
		"spin_free_day": -1,
		"spin_ads_day": -1,
		"spin_ads": 0,
		"boosts": 0,
		"missions_day": -1,
		"missions": [],
		"special_day": -1,
		"stats": {},
		"ach": {},              # id -> tiers claimed
		"pass_xp": 0,
		"pass_claimed": [],
		"pass_ad_claimed": [],
		"last_exit": 0,
		"launches": 0,
		"shifts_played": 0,
		"sound": true,
		"music": true,
		"haptics": true,
		"tutorial_done": false,
		"versus_wins": 0,
		"stations_seen": 0,
		"story_seen": {},
		"story_last": "",
		"story_on": true,
		"evidence": 0,
		"player_name": "",
		"name_set": false,
	}

func load_game(p := PATH) -> void:
	path = p
	d = defaults()
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f:
			var txt := f.get_as_text()
			var parsed: Variant = JSON.parse_string(txt)
			if parsed is Dictionary:
				var pd: Dictionary = parsed
				for k in pd.keys():
					d[k] = pd[k]
	# normalise types (v2.2: older saves lack the horn slot)
	var defs := defaults()
	if not (d["skins"] is Dictionary):
		d["skins"] = defs["skins"]
	if not (d["equip"] is Dictionary):
		d["equip"] = defs["equip"]
	for k in ["fork", "outfit", "theme", "horn"]:
		if not (d["skins"] as Dictionary).has(k):
			d["skins"][k] = defs["skins"][k]
		if not (d["equip"] as Dictionary).has(k):
			d["equip"][k] = defs["equip"][k]
	if not (d.get("wh_stock", null) is Dictionary):
		d["wh_stock"] = defs["wh_stock"]
	for m in Econ.MATERIALS:
		var mid := String(m["id"])
		if not (d["wh_stock"] as Dictionary).has(mid):
			d["wh_stock"][mid] = 4
	d["coins"] = int(d["coins"])
	d["gems"] = int(d["gems"])
	d["unlocked"] = int(d["unlocked"])

func save_game() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))

# ---------- helpers ----------
static func today() -> int:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0))
	return int(floor((Time.get_unix_time_from_system() + bias * 60.0) / 86400.0))

static func now() -> int:
	return int(Time.get_unix_time_from_system())

func coins() -> int:
	return int(d["coins"])

func gems() -> int:
	return int(d["gems"])

func add_coins(n: int) -> void:
	d["coins"] = maxi(0, int(d["coins"]) + n)

func add_gems(n: int) -> void:
	d["gems"] = maxi(0, int(d["gems"]) + n)

func spend(coins_n: int, gems_n := 0) -> bool:
	if coins() < coins_n or gems() < gems_n:
		return false
	add_coins(-coins_n)
	add_gems(-gems_n)
	return true

func upg(id: String) -> int:
	return int((d["upgrades"] as Dictionary).get(id, 0))

func set_upg(id: String, v: int) -> void:
	(d["upgrades"] as Dictionary)[id] = v

func worker(id: String) -> int:
	return int((d["workers"] as Dictionary).get(id, 0))

func set_worker(id: String, v: int) -> void:
	(d["workers"] as Dictionary)[id] = v

func stars_of(level: int) -> int:
	var a: Array = d["stars"]
	if level - 1 < a.size():
		return int(a[level - 1])
	return 0

func total_stars() -> int:
	var t := 0
	for s in d["stars"]:
		t += int(s)
	return t

func set_level_result(level: int, stars: int, kg: float) -> void:
	var a: Array = d["stars"]
	var b: Array = d["best"]
	while a.size() < level:
		a.append(0)
	while b.size() < level:
		b.append(0)
	a[level - 1] = maxi(int(a[level - 1]), stars)
	b[level - 1] = maxf(float(b[level - 1]), kg)
	if stars > 0:
		d["unlocked"] = maxi(int(d["unlocked"]), mini(level + 1, GameConfig.MAX_LEVEL))

func best_of(level: int) -> float:
	var b: Array = d["best"]
	if level - 1 < b.size():
		return float(b[level - 1])
	return 0.0

func total_score() -> int:
	var t := 0.0
	for x in d["best"]:
		t += float(x)
	return int(t)

func stations_built() -> int:
	return Econ.stations_for_level(int(d["unlocked"]))

func stat(id: String) -> float:
	return float((d["stats"] as Dictionary).get(id, 0))

func add_stat(id: String, v: float) -> void:
	var s: Dictionary = d["stats"]
	s[id] = float(s.get(id, 0)) + v

func max_stat(id: String, v: float) -> void:
	var s: Dictionary = d["stats"]
	s[id] = maxf(float(s.get(id, 0)), v)

func owns(kind: String, id: String) -> bool:
	return (d["skins"][kind] as Array).has(id)

func give_skin(kind: String, id: String) -> void:
	var a: Array = d["skins"][kind]
	if not a.has(id):
		a.append(id)

func idle_rate() -> float:
	return Econ.idle_rate_per_min(d["workers"], stations_built())

func pass_tier() -> int:
	var xp := int(d["pass_xp"])
	var t := 0
	while t < 40 and xp >= Econ.pass_xp_for_tier(t):
		xp -= Econ.pass_xp_for_tier(t)
		t += 1
	return t

func pass_progress() -> float:
	var xp := int(d["pass_xp"])
	var t := 0
	while t < 40 and xp >= Econ.pass_xp_for_tier(t):
		xp -= Econ.pass_xp_for_tier(t)
		t += 1
	return float(xp) / float(Econ.pass_xp_for_tier(t))

# ---------- daily systems ----------
func login_available() -> bool:
	return int(d["login_last"]) != today()

# v2.2: a missed calendar day resets the 7-day streak
func streak_broken() -> bool:
	var last := int(d["login_last"])
	return last > 0 and last < today() - 1

func streak_index() -> int:
	if login_available() and streak_broken():
		return 0
	return int(d["login_day"]) % 7

func claim_login() -> Dictionary:
	if not login_available():
		return {}
	if streak_broken():
		d["login_day"] = 0
	var idx := int(d["login_day"]) % 7
	var r: Dictionary = Econ.LOGIN[idx]
	grant(r)
	d["login_day"] = int(d["login_day"]) + 1
	d["login_last"] = today()
	return r

func grant(r: Dictionary) -> void:
	if r.has("coins"):
		add_coins(int(r["coins"]))
	if r.has("gems"):
		add_gems(int(r["gems"]))
	if r.has("boost"):
		d["boosts"] = int(d["boosts"]) + int(r["boost"])
	if r.has("skin"):
		give_skin("fork", String(r["skin"]))
	if r.has("rush"):
		d["rush_boosts"] = int(d["rush_boosts"]) + int(r["rush"])

const MAX_AD_SPINS := 3

func free_spin_available() -> bool:
	return int(d["spin_free_day"]) != today()

func ad_spins_left() -> int:
	if int(d["spin_ads_day"]) != today():
		return MAX_AD_SPINS
	return maxi(0, MAX_AD_SPINS - int(d["spin_ads"]))

func use_spin(free: bool) -> void:
	if free:
		d["spin_free_day"] = today()
	else:
		if int(d["spin_ads_day"]) != today():
			d["spin_ads_day"] = today()
			d["spin_ads"] = 0
		d["spin_ads"] = int(d["spin_ads"]) + 1

func ensure_missions() -> void:
	if int(d["missions_day"]) == today() and (d["missions"] as Array).size() == 3:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = today() * 7919 + 13
	var pool: Array = Econ.MISSION_POOL.duplicate()
	var out: Array = []
	var tier := clampi(int(d["unlocked"]) / 15, 0, 2)
	for i in 3:
		var k := rng.randi_range(0, pool.size() - 1)
		var m: Dictionary = pool[k]
		pool.remove_at(k)
		var n: int = int(m["n"][tier])
		out.append({"id": m["id"], "text": String(m["text"]) % n, "n": n, "p": 0, "done": false, "claimed": false, "reward": m["reward"]})
	d["missions"] = out
	d["missions_day"] = today()

func mission_event(id: String, amount: float, is_max := false) -> void:
	ensure_missions()
	for m in d["missions"]:
		if m["id"] == id and not m["claimed"]:
			if is_max:
				m["p"] = maxf(float(m["p"]), amount)
			else:
				m["p"] = float(m["p"]) + amount
			if float(m["p"]) >= float(m["n"]):
				m["p"] = m["n"]
				m["done"] = true

func missions_ready() -> int:
	ensure_missions()
	var c := 0
	for m in d["missions"]:
		if m["done"] and not m["claimed"]:
			c += 1
	return c

func ach_value(id: String) -> float:
	match id:
		"stars": return float(total_stars())
		"stations": return float(stations_built())
		"workers":
			var t := 0
			for k in (d["workers"] as Dictionary).keys():
				t += int(d["workers"][k])
			return float(t)
		"combo": return stat("combo_max")
		"versus": return float(d["versus_wins"])
	return stat(id)

func ach_ready() -> int:
	var c := 0
	for a in Econ.ACHIEVEMENTS:
		var claimed := int((d["ach"] as Dictionary).get(a["id"], 0))
		if claimed < 3 and ach_value(a["id"]) >= float(a["steps"][claimed]):
			c += 1
	return c

func claim_ach(id: String) -> int:
	for a in Econ.ACHIEVEMENTS:
		if a["id"] == id:
			var claimed := int((d["ach"] as Dictionary).get(id, 0))
			if claimed < 3 and ach_value(id) >= float(a["steps"][claimed]):
				var g := int(a["gems"][claimed])
				add_gems(g)
				d["ach"][id] = claimed + 1
				return g
	return 0

func pass_ready() -> int:
	var c := 0
	var t := pass_tier()
	for i in t:
		if not (d["pass_claimed"] as Array).has(i):
			c += 1
	return c

func special_available() -> bool:
	return int(d["special_day"]) != today() and int(d["unlocked"]) >= 3

const DEFAULT_NAME := "Rookie"
static var current_name := "Rookie"
const NAME_MAX := 12

static func clean_name(raw: String) -> String:
	var out := ""
	for ch in raw.strip_edges():
		var c := ch.unicode_at(0)
		if c < 32 or c == 127 or ch in ["{", "}", "<", ">", "[", "]", "\\"]:
			continue
		out += ch
	out = out.strip_edges()
	if out.length() > NAME_MAX:
		out = out.substr(0, NAME_MAX).strip_edges()
	return out

func player_name() -> String:
	var n := clean_name(String(d.get("player_name", "")))
	return n if n != "" else DEFAULT_NAME

func sync_name() -> void:
	current_name = player_name()

func set_player_name(raw: String) -> void:
	var n := clean_name(raw)
	d["player_name"] = n if n != "" else DEFAULT_NAME
	d["name_set"] = true
	save_game()
