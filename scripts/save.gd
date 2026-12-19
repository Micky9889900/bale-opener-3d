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
		"location": "fabrica",
		"loc_unlocked": ["fabrica"],
		"loc_trial_day": {},
		"loc_badges": [],
		"loc_badges_claimed": [],
		"yarns_collected": [],
		"yarns_claimed": [],
		"ad_item_day": -1,
		"ad_item_counts": {},
		"ad_last_ts": 0,
		"weekly_id": -1,
		"weekly_goals": [],
		"fevers": 0,
		"emergencies": 0,
		"golden_bales": 0,
		"side_jobs": 0,
		"cafes_drunk": 0,
		"raise_pct": 0,
		"last_raise_shift": -99,
		"raise_goal_orders": 0,
		"promoted_rank": 0,
		"gossip_seen": [],
		"best_bph": 0.0,
		"grade_aplus": 0,
		"contaminants_cleaned": 0,
		"clean_drops": 0,
		"mill_chain": 0,
		"yarn_book": {},
		"yarn_sets_claimed": [],
		"yarn_pack_day": -1,
		"yarn_pack_ads": 0,
		"prestige_count": 0,
		"prestige_tokens": 0,
		"cliff_act": 0,
		"cliff_unlock_day": 0,
		"event_week": -1,
		"event_tokens": 0,
		"week_bph_id": -1,
		"week_bph": 0.0,
		"week_lb_claimed_id": -1,
		"v24_migrated": false,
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
	# v2.4 fair migration: keep all owned items/progress, unlock Outside Yard if >= lv3, cap absurd pre-v2.4 balances
	if not (d.get("loc_unlocked", null) is Array) or (d["loc_unlocked"] as Array).is_empty():
		d["loc_unlocked"] = ["fabrica"]
	if int(d["unlocked"]) >= 3 and not (d["loc_unlocked"] as Array).has("outside"):
		(d["loc_unlocked"] as Array).append("outside")
	if not bool(d.get("v24_migrated", false)):
		if int(d["coins"]) > 500000:
			var excess := int(d["coins"]) - 500000
			var bonus_g := mini(50, excess / 25000)
			d["coins"] = 500000
			d["gems"] = int(d["gems"]) + bonus_g
		if int(d["gems"]) > 1000:
			d["gems"] = 1000
		d["v24_migrated"] = true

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

const MAX_AD_SPINS := 2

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


# ---------- v2.4: locations, ad caps/cooldowns, career rank, weekly goals & collections ----------
const MAX_ADS_PER_ITEM_DAY := 2
const AD_ITEM_COOLDOWN_SEC := 90

func location() -> String:
	return String(d.get("location", "fabrica"))

func set_location(id: String) -> void:
	d["location"] = id

func has_location(id: String) -> bool:
	return (d.get("loc_unlocked", ["fabrica"]) as Array).has(id)

func unlock_location(id: String) -> void:
	var arr: Array = d.get("loc_unlocked", ["fabrica"])
	if not arr.has(id):
		arr.append(id)
	d["loc_unlocked"] = arr

func can_trial_location(id: String) -> bool:
	var td: Dictionary = d.get("loc_trial_day", {})
	return int(td.get(id, -1)) != today()

func use_location_trial(id: String) -> void:
	var td: Dictionary = d.get("loc_trial_day", {})
	td[id] = today()
	d["loc_trial_day"] = td

func item_ads_today(id: String) -> int:
	if int(d.get("ad_item_day", -1)) != today():
		return 0
	var c: Dictionary = d.get("ad_item_counts", {})
	return int(c.get(id, 0))

func item_ad_cooldown_left() -> int:
	var elapsed := now() - int(d.get("ad_last_ts", 0))
	return maxi(0, AD_ITEM_COOLDOWN_SEC - elapsed)

func can_watch_item_ad(id: String) -> bool:
	return item_ads_today(id) < MAX_ADS_PER_ITEM_DAY and item_ad_cooldown_left() <= 0

func record_item_ad(id: String) -> int:
	if int(d.get("ad_item_day", -1)) != today():
		d["ad_item_day"] = today()
		d["ad_item_counts"] = {}
	var c: Dictionary = d["ad_item_counts"]
	c[id] = int(c.get(id, 0)) + 1
	d["ad_last_ts"] = now()
	var ap: Dictionary = d.get("ad_progress", {})
	ap[id] = int(ap.get(id, 0)) + 1
	d["ad_progress"] = ap
	return int(ap[id])

func career_rank_index() -> int:
	return Econ.career_rank_index(int(d.get("shifts_played", 0)), stat("kg"), int(d.get("orders_done", 0)))

func record_yarn(id: String) -> bool:
	var arr: Array = d.get("yarns_collected", [])
	if not arr.has(id):
		arr.append(id)
		d["yarns_collected"] = arr
		return true
	return false

func record_location_badge(loc_id: String) -> bool:
	var arr: Array = d.get("loc_badges", [])
	if not arr.has(loc_id):
		arr.append(loc_id)
		d["loc_badges"] = arr
		return true
	return false

func ensure_weekly_goals() -> void:
	var wid := today() / 7
	if int(d.get("weekly_id", -1)) == wid and (d.get("weekly_goals", []) as Array).size() == Econ.WEEKLY_GOALS.size():
		return
	d["weekly_id"] = wid
	var arr := []
	for g in Econ.WEEKLY_GOALS:
		arr.append({"id": g["id"], "text": String(g["text"]) % int(g["n"]), "need": int(g["n"]), "got": 0, "done": false, "reward": g["reward"]})
	d["weekly_goals"] = arr

func weekly_event(id: String, amt: float) -> void:
	ensure_weekly_goals()
	for g in (d["weekly_goals"] as Array):
		if String(g["id"]) == id and not bool(g["done"]):
			g["got"] = mini(int(g["need"]), int(g["got"]) + int(amt))

func claim_weekly(idx: int) -> Dictionary:
	ensure_weekly_goals()
	var arr: Array = d["weekly_goals"]
	if idx < 0 or idx >= arr.size():
		return {}
	var g: Dictionary = arr[idx]
	if bool(g["done"]) or int(g["got"]) < int(g["need"]):
		return {}
	g["done"] = true
	grant(g["reward"])
	return g["reward"]

func next_gossip() -> Dictionary:
	var seen: Array = d.get("gossip_seen", [])
	var pool: Array[int] = []
	for i in Econ.COFFEE_GOSSIP.size():
		if not seen.has(i):
			pool.append(i)
	if pool.is_empty():
		seen.clear()
		for i in Econ.COFFEE_GOSSIP.size():
			pool.append(i)
	var pick := pool[randi() % pool.size()]
	seen.append(pick)
	d["gossip_seen"] = seen
	return Econ.COFFEE_GOSSIP[pick]


# ---------- v2.6: Mill Chain, 42-Yarn Book, Prestige, Cliffhangers, Events & Weekly BPH ----------
func mill_chain_level() -> int:
	return clampi(int(d.get("mill_chain", 0)), 0, Econ.MILL_CHAIN.size() - 1)

func buy_next_mill_chain() -> bool:
	var nxt := mill_chain_level() + 1
	if nxt >= Econ.MILL_CHAIN.size():
		return false
	var def: Dictionary = Econ.MILL_CHAIN[nxt]
	if int(d["unlocked"]) < int(def["unlock_lvl"]) or coins() < int(def["cost"]):
		return false
	add_coins(-int(def["cost"]))
	d["mill_chain"] = nxt
	return true

func discover_yarn(yid: String) -> bool:
	var bk: Dictionary = d.get("yarn_book", {})
	var is_new := not bk.has(yid)
	bk[yid] = int(bk.get(yid, 0)) + 1
	d["yarn_book"] = bk
	return is_new

func yarn_book_count() -> int:
	return (d.get("yarn_book", {}) as Dictionary).size()

func yarn_set_progress(set_id: String) -> int:
	var bk: Dictionary = d.get("yarn_book", {})
	var c := 0
	for y in Econ.YARN_BOOK:
		if String(y["set"]) == set_id and bk.has(String(y["id"])):
			c += 1
	return c

func claim_yarn_set(set_id: String) -> Dictionary:
	var claimed: Array = d.get("yarn_sets_claimed", [])
	if claimed.has(set_id) or yarn_set_progress(set_id) < 7:
		return {}
	for st in Econ.YARN_SETS:
		if String(st["id"]) == set_id:
			claimed.append(set_id)
			d["yarn_sets_claimed"] = claimed
			add_gems(int(st["gems"]))
			add_coins(int(st["coins"]))
			return st
	return {}

func do_prestige(bonus_token := 0) -> Dictionary:
	var ulv := int(d["unlocked"])
	var clv := mill_chain_level()
	if not Econ.can_prestige(ulv, clv):
		return {}
	var tok := Econ.prestige_tokens_for(ulv, clv) + bonus_token
	d["prestige_count"] = int(d.get("prestige_count", 0)) + 1
	d["prestige_tokens"] = int(d.get("prestige_tokens", 0)) + tok
	# Reset run progress while KEEPING skins, horns, outfits, themes, badges, yarn book, gems & achievements!
	d["coins"] = GameConfig.START_COINS
	d["unlocked"] = 1
	d["upgrades"] = {}
	d["workers"] = {}
	d["mill_chain"] = 0
	return {"count": int(d["prestige_count"]), "tokens": tok, "mult": Econ.prestige_mult(int(d["prestige_count"]))}

func can_read_next_cliffhanger() -> bool:
	var act := int(d.get("cliff_act", 0))
	if act >= Econ.CLIFFHANGERS.size():
		return false
	return today() >= int(d.get("cliff_unlock_day", 0))

func complete_cliffhanger() -> Dictionary:
	var act := int(d.get("cliff_act", 0))
	if act >= Econ.CLIFFHANGERS.size():
		return {}
	var ch: Dictionary = Econ.CLIFFHANGERS[act]
	d["cliff_act"] = act + 1
	d["cliff_unlock_day"] = today() + 1
	add_gems(3)
	return ch

func unlock_cliffhanger_early() -> void:
	d["cliff_unlock_day"] = today()

func ensure_event_week() -> Dictionary:
	var wid := today() / 7
	if int(d.get("event_week", -1)) != wid:
		d["event_week"] = wid
		d["event_tokens"] = 0
	return Econ.current_weekly_event(today())

func add_event_tokens(n: int) -> void:
	ensure_event_week()
	d["event_tokens"] = maxi(0, int(d.get("event_tokens", 0)) + n)

func record_week_bph(bph: float) -> void:
	var wid := today() / 7
	if int(d.get("week_bph_id", -1)) != wid:
		d["week_bph_id"] = wid
		d["week_bph"] = 0.0
	if bph > float(d.get("week_bph", 0.0)):
		d["week_bph"] = snappedf(bph, 0.1)

func can_claim_weekly_lb() -> bool:
	var wid := today() / 7
	return int(d.get("week_lb_claimed_id", -1)) != wid and float(d.get("week_bph", 0.0)) > 0.0

func claim_weekly_lb(mult := 1) -> Dictionary:
	var wid := today() / 7
	var rows := Econ.bph_leaderboard(float(d.get("week_bph", 0.0)), int(d["unlocked"]), wid)
	var rk := rows.size()
	for i in rows.size():
		if bool(rows[i]["you"]):
			rk = i + 1
			break
	var rw := Econ.weekly_lb_reward(rk)
	d["week_lb_claimed_id"] = wid
	add_gems(int(rw["gems"]) * mult)
	add_coins(int(rw["coins"]) * mult)
	return {"rank": rk, "gems": int(rw["gems"]) * mult, "coins": int(rw["coins"]) * mult}
