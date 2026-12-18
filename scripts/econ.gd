class_name Econ
extends RefCounted
## Pure economy / progression formulas (unit tested headless).

const STATIONS := [
	{"id": "cleaning", "name": "Opening & Cleaning", "unlock": 4, "job": "tap", "jobname": "Waste chamber full!", "icon": "broom", "value": 6},
	{"id": "mixing", "name": "Mixing & Blending", "unlock": 7, "job": "timing", "jobname": "Blend off balance!", "icon": "mix", "value": 9},
	{"id": "carding", "name": "Carding", "unlock": 10, "job": "hold", "jobname": "Sliver can full!", "icon": "card", "value": 13},
	{"id": "drawframe", "name": "Draw Frame", "unlock": 13, "job": "timing", "jobname": "Sliver break!", "icon": "draw", "value": 17},
	{"id": "ring", "name": "Ring Spinning", "unlock": 16, "job": "tap", "jobname": "Bobbins full - DOFF!", "icon": "ring", "value": 24},
	{"id": "rotor", "name": "Rotor Spinning", "unlock": 22, "job": "hold", "jobname": "Rotor needs cleaning!", "icon": "rotor", "value": 30},
	{"id": "airjet", "name": "Air-Jet Spinning", "unlock": 28, "job": "timing", "jobname": "Air pressure low!", "icon": "air", "value": 38},
]

const UPGRADES := [
	{"id": "fork_speed", "name": "Forklift Speed", "desc": "+8% drive speed", "base": 120, "max": 15},
	{"id": "lift_speed", "name": "Lift Speed", "desc": "+12% fork speed & +0.1 m height", "base": 100, "max": 10},
	{"id": "carry2", "name": "Heavy Forks", "desc": "Carry 2 bales (Lv 2: 3 bales)", "base": 2500, "max": 2},
	{"id": "tower_speed", "name": "Tower Power", "desc": "+10% take-off speed", "base": 150, "max": 15},
	{"id": "slots", "name": "Extra Slot", "desc": "+1 bale slot on the line", "base": 900, "max": 2},
	{"id": "truck", "name": "Bigger Truck", "desc": "+2 bales per truck load", "base": 400, "max": 3},
	{"id": "quota_bonus", "name": "Quality Bonus", "desc": "+5% fibre counted", "base": 200, "max": 10},
	{"id": "coin_bonus", "name": "Better Prices", "desc": "+10% coins per kg", "base": 180, "max": 12},
	{"id": "scissors", "name": "Heavy Tesoura", "desc": "Sharper bale scissors (Lv 3: cuts 2 steel bands per swipe!)", "base": 350, "max": 3},
]

const WORKERS := [
	{"id": "driver", "name": "Forklift Driver", "desc": "Auto-delivers bales & earns offline", "base": 600, "value": 8},
	{"id": "cleaning", "name": "Cleaning Operator", "desc": "Auto-fixes the cleaning line", "base": 500, "value": 6},
	{"id": "mixing", "name": "Blending Operator", "desc": "Auto-fixes mixing", "base": 800, "value": 9},
	{"id": "carding", "name": "Carding Operator", "desc": "Auto-fixes carding", "base": 1200, "value": 13},
	{"id": "drawframe", "name": "Draw Frame Operator", "desc": "Auto-fixes the draw frame", "base": 1700, "value": 17},
	{"id": "ring", "name": "Ring Doffer", "desc": "Auto-doffs ring bobbins", "base": 2400, "value": 24},
	{"id": "rotor", "name": "Rotor Technician", "desc": "Auto-cleans rotors", "base": 3200, "value": 30},
	{"id": "airjet", "name": "Air-Jet Technician", "desc": "Keeps air pressure up", "base": 4200, "value": 38},
]

static func upgrade_def(id: String) -> Dictionary:
	for u in UPGRADES:
		if u["id"] == id:
			return u
	return {}

static func worker_def(id: String) -> Dictionary:
	for w in WORKERS:
		if w["id"] == id:
			return w
	return {}

static func upgrade_cost(id: String, lvl: int) -> int:
	var d := upgrade_def(id)
	if d.is_empty():
		return 0
	return int(round(float(d["base"]) * pow(1.55, lvl)))

static func worker_cost(id: String, lvl: int) -> int:
	var d := worker_def(id)
	if d.is_empty():
		return 0
	return int(round(float(d["base"]) * pow(1.7, lvl)))

static func stations_for_level(level: int) -> int:
	# level is 1-based
	var c := 0
	for s in STATIONS:
		if level >= int(s["unlock"]):
			c += 1
	return c

static func station_unlocked_at(level: int) -> int:
	# returns station index that unlocks exactly at this level, else -1
	for i in STATIONS.size():
		if int(STATIONS[i]["unlock"]) == level:
			return i
	return -1

static func is_boss(level: int) -> bool:
	return level % 10 == 0

static func level_config(level: int) -> Dictionary:
	var L := clampi(level, 1, 999)
	var boss := is_boss(L)
	var slots := mini(4 + L / 9, 7)
	var t := 150.0 + minf(L, 35) * 3.0
	var quota := 260.0 + 48.0 * (L - 1) + 9.0 * pow(maxf(L - 20, 0), 1.25)
	if L == 1:
		quota = 150.0
		t = 600.0
	if boss:
		quota *= 1.3
		t += 30.0
	var b0 := 400.0 + minf(L, 40) * 4.0
	var b1 := 1000.0 + minf(L, 40) * 2.0
	var names := ["Training", "Morning", "Day", "Rush", "Late", "Night", "Double", "Overtime", "Express", "Holiday"]
	var nm: String = names[(L - 1) % names.size()] + " Shift"
	if boss:
		nm = ["VIP Order", "Export Rush", "Fashion Week", "Mega Order", "Factory Audit", "World Expo"][(L / 10 - 1) % 6]
	if L == 1:
		nm = "First Day!"
	if is_showdown(L) and not boss:
		nm = "Showdown vs " + showdown_rival(L)
	return {
		"level": L,
		"name": nm,
		"showdown": is_showdown(L) and not boss,
		"fabric": fabric_index(L),
		"boss": boss,
		"slots": slots,
		"quota": round(quota / 10.0) * 10.0,
		"time": t,
		"band": [b0, b1],
		"pre": 2 if L <= 3 else 1,
		"metal": 0.0 if L < 3 else minf(0.008 + L * 0.0006, 0.04) * (1.6 if boss else 1.0),
		"jam": 0.0 if L < 5 else minf(0.003 + L * 0.0003, 0.02) * (1.5 if boss else 1.0),
		"chaos": 0.0 if L < 6 else minf(0.012 + L * 0.0005, 0.04) * (2.0 if boss else 1.0),
		"jobs": 0.0 if L < 4 else minf(0.03 + L * 0.0006, 0.07),
		"stations": stations_for_level(L),
		"stock": 1 if L < 8 else 2,
		"tutorial": L == 1,
	}

static func coins_for_kg(kg: float, level: int, coin_lvl: int) -> int:
	return int(kg * (0.45 + level * 0.025) * (1.0 + coin_lvl * 0.1))

static func stars_for(kg: float, quota: float, safety: int) -> int:
	var f := kg / maxf(quota, 1.0)
	var s := 0
	if f >= 1.0:
		s = 1
	if f >= 1.2:
		s = 2
	if f >= 1.4:
		s = 3
	if safety >= 3 and s > 1:
		s -= 1
	return s

static func idle_rate_per_min(workers: Dictionary, stations_built: int) -> float:
	var r := 0.0
	for w in WORKERS:
		var id: String = w["id"]
		var lvl := int(workers.get(id, 0))
		if lvl <= 0:
			continue
		if id != "driver":
			var si := station_index(id)
			if si >= stations_built:
				continue
		r += float(w["value"]) * lvl * (1.0 + 0.15 * (lvl - 1))
	return r

static func station_index(id: String) -> int:
	for i in STATIONS.size():
		if STATIONS[i]["id"] == id:
			return i
	return -1

static func offline_earnings(elapsed_sec: float, rate_per_min: float, cap_hours := GameConfig.OFFLINE_CAP_HOURS) -> int:
	if elapsed_sec < 60.0 or rate_per_min <= 0.0:
		return 0
	var sec := minf(elapsed_sec, cap_hours * 3600.0)
	return int(sec / 60.0 * rate_per_min)

static func pass_xp_for_tier(tier: int) -> int:
	return 100 + tier * 20

static func pass_reward(tier: int) -> Dictionary:
	# tier 0-based
	if tier % 5 == 4:
		return {"gems": 10 + tier}
	if tier % 3 == 2:
		return {"coins": 400 + tier * 120, "ad_bonus": {"gems": 8}}
	return {"coins": 150 + tier * 80}

const SPIN := [
	{"label": "100", "coins": 100, "col": "f6c21c"},
	{"label": "5 GEMS", "gems": 5, "col": "3fb8ff"},
	{"label": "300", "coins": 300, "col": "ff7a3d"},
	{"label": "BOOST", "boost": 1, "col": "8a5cff"},
	{"label": "RUSH", "rush": 1, "col": "4cd964"},
	{"label": "15 GEMS", "gems": 15, "col": "2f6fd6"},
	{"label": "1000", "coins": 1000, "col": "ff4d6d"},
	{"label": "JACKPOT", "gems": 50, "col": "ffd21a"},
]
const SPIN_WEIGHTS := [22, 14, 16, 10, 22, 7, 7, 2]

static func spin_pick(r: float) -> int:
	var tot := 0
	for w in SPIN_WEIGHTS:
		tot += int(w)
	var x := r * tot
	var acc := 0.0
	for i in SPIN_WEIGHTS.size():
		acc += float(SPIN_WEIGHTS[i])
		if x < acc:
			return i
	return 0

const LOGIN := [
	{"coins": 200}, {"gems": 5}, {"coins": 500, "rush": 1}, {"gems": 10}, {"coins": 1000, "rush": 2}, {"gems": 20}, {"gems": 40, "coins": 2500, "skin": "gold"},
]

const MISSION_POOL := [
	{"id": "bales", "text": "Place %d bales on the line", "n": [8, 15, 25], "reward": {"coins": 300}},
	{"id": "kg", "text": "Produce %d kg of fibre", "n": [800, 1500, 3000], "reward": {"coins": 400}},
	{"id": "straps", "text": "Cut %d bale straps", "n": [9, 18, 30], "reward": {"gems": 5}},
	{"id": "shifts", "text": "Finish %d shifts", "n": [2, 3, 5], "reward": {"gems": 8}},
	{"id": "combo", "text": "Reach a x%d combo", "n": [3, 4, 5], "reward": {"coins": 500}},
	{"id": "metal", "text": "Remove metal %d times", "n": [1, 2, 3], "reward": {"gems": 5}},
	{"id": "jobs", "text": "Fix %d station problems", "n": [3, 6, 10], "reward": {"coins": 450}},
	{"id": "spin", "text": "Spin the lucky wheel %d time", "n": [1, 1, 2], "reward": {"coins": 200}},
]

const ACHIEVEMENTS := [
	{"id": "bales", "name": "Bale Mover", "steps": [10, 100, 1000], "gems": [5, 15, 50]},
	{"id": "kg", "name": "Fibre Factory", "steps": [1000, 20000, 200000], "gems": [5, 20, 60]},
	{"id": "shifts", "name": "Hard Worker", "steps": [5, 25, 60], "gems": [5, 15, 40]},
	{"id": "stars", "name": "Star Employee", "steps": [10, 60, 150], "gems": [5, 20, 50]},
	{"id": "stations", "name": "Mill Builder", "steps": [1, 4, 7], "gems": [5, 15, 40]},
	{"id": "workers", "name": "Manager", "steps": [1, 5, 15], "gems": [5, 15, 40]},
	{"id": "combo", "name": "Combo King", "steps": [3, 5, 8], "gems": [5, 10, 25]},
	{"id": "metal", "name": "Metal Detector", "steps": [5, 25, 100], "gems": [5, 15, 40]},
	{"id": "bobbins", "name": "Yarn Shipper", "steps": [20, 200, 2000], "gems": [5, 20, 60]},
	{"id": "versus", "name": "Champion", "steps": [1, 10, 50], "gems": [5, 15, 40]},
]

const FORK_SKINS := [
	{"id": "classic", "name": "Classic Yellow", "body": "f8b814", "accent": "2d3138", "cost": {}},
	{"id": "gold", "name": "Golden Tycoon", "body": "ffcc33", "accent": "b07a10", "cost": {"coins": 25000, "ads": 4}, "metal": true, "finish": "gold"},
	{"id": "neon", "name": "Neon Turbo", "body": "1b1f33", "accent": "00e5ff", "cost": {"coins": 12000, "ads": 3}, "glow": "00f0ff", "finish": "neon"},
	{"id": "rust", "name": "Rusted Vintage", "body": "a4582c", "accent": "4a3a2c", "cost": {"coins": 6000, "ads": 2}, "finish": "rust"},
	{"id": "boss", "name": "Boss Luxury", "body": "17181e", "accent": "e8b923", "cost": {"coins": 40000, "ads": 5}, "metal": true, "finish": "chrome"},
	{"id": "fire", "name": "Crimson Racer", "body": "d0141e", "accent": "1c1c1c", "cost": {"coins": 8000, "ads": 2}, "finish": "race"},
	{"id": "ocean", "name": "Ocean Blue", "body": "2f7be0", "accent": "f3f3f3", "cost": {"gems": 20}},
	{"id": "lime", "name": "Neon Lime", "body": "8de022", "accent": "1d1d1d", "cost": {"ads": 2}},
	{"id": "candy", "name": "Candy Pink", "body": "ff6fb5", "accent": "ffffff", "cost": {"level": 12}},
	{"id": "carbon", "name": "Carbon", "body": "33363d", "accent": "ff7a1a", "cost": {"ads": 3}},
	{"id": "mint", "name": "Mint", "body": "3fd6b0", "accent": "17463b", "cost": {"gems": 35}},
]
const HORNS := [
	{"id": "classic", "name": "Classic Beep", "sound": "horn_classic", "col": "f8b814", "cost": {}},
	{"id": "truck", "name": "Truck Airhorn", "sound": "horn_truck", "col": "ff7a3d", "cost": {"coins": 3000, "ads": 1}},
	{"id": "whistle", "name": "Mill Whistle", "sound": "horn_whistle", "col": "8dd8ff", "cost": {"coins": 5000, "ads": 2}},
	{"id": "boss", "name": "Boss Blast", "sound": "horn_boss", "col": "e8b923", "cost": {"coins": 15000, "ads": 3}},
]
const OUTFITS := [
	{"id": "orange", "name": "Safety Orange", "vest": "ff7a1a", "hat": "ffd21a", "cost": {}},
	{"id": "lime", "name": "Hi-Vis Lime", "vest": "b6f02a", "hat": "ffffff", "cost": {"gems": 10}},
	{"id": "blue", "name": "Mill Blue", "vest": "2f6fd6", "hat": "f6c21c", "cost": {"ads": 1}},
	{"id": "red", "name": "Supervisor", "vest": "d83a2e", "hat": "ffffff", "cost": {"level": 8}},
	{"id": "purple", "name": "Night Crew", "vest": "7d4cff", "hat": "2a2a2a", "cost": {"gems": 25}},
]
const THEMES := [
	{"id": "sunny", "name": "Classic Teixeira", "sky": 0, "cost": {}},
	{"id": "night", "name": "Night Shift Neon", "sky": 2, "cost": {"coins": 10000, "ads": 2}},
	{"id": "sunset", "name": "Sunset Gold", "sky": 1, "cost": {"coins": 6000, "ads": 1}},
	{"id": "modern", "name": "Clean Modern", "sky": 5, "cost": {"coins": 8000, "ads": 2}},
	{"id": "winter", "name": "Winter Mill", "sky": 3, "cost": {"ads": 2}},
	{"id": "sakura", "name": "Sakura Spring", "sky": 4, "cost": {"gems": 45}},
]
const THEME_COLS := [Color("6fb8ff"), Color("ffb347"), Color("1a1f4a"), Color("e8f4ff"), Color("ffb3d1"), Color("f2f5f8")]

# ---------------------------------------------------------------- v2.2: Mill Rush
const RUSH_DUR := 13.0
const RUSH_GAIN := {"bale": 0.09, "combo": 0.025, "fast": 0.05, "bust": 0.3, "fix": 0.06, "vip": 0.25, "ship": 0.04}

# ---------------------------------------------------------------- v2.2: VIP rush orders
const VIP_ORDERS := [
	{"id": "paris", "name": "Paris Viscose Jersey", "flag": "FR", "col": "f0b429", "share": 0.16, "t": 32.0, "cash": 1.0},
	{"id": "milan", "name": "Milan Denim Rotor", "flag": "IT", "col": "3f6fd8", "share": 0.18, "t": 34.0, "cash": 1.15},
	{"id": "tokyo", "name": "Tokyo Recycled Air-jet", "flag": "JP", "col": "38a169", "share": 0.2, "t": 36.0, "cash": 1.35},
]

static func vip_reward(level: int, order: Dictionary) -> int:
	return int((180.0 + level * 22.0) * float(order.get("cash", 1.0)))

# ---------------------------------------------------------------- v2.3: real spinning-mill materials & yarn lines
const MATERIALS := [
	{"id": "cotton", "rack": "A", "name": "Cotton", "code": "C", "lot": "A-101", "from": 1, "bale": "f4f1ea", "strap": "2a62d6", "col": "4cd964", "base_price": 100, "gloss": 0.85},
	{"id": "polyester", "rack": "B", "name": "Polyester", "code": "P", "lot": "B-204", "from": 6, "bale": "eef6ff", "strap": "1570ef", "col": "2f80ed", "base_price": 115, "gloss": 0.55},
	{"id": "viscose", "rack": "C", "name": "Viscose", "code": "V", "lot": "C-309", "from": 16, "bale": "f7ebd0", "strap": "d49a2a", "col": "f0b429", "base_price": 135, "gloss": 0.32},
	{"id": "recycled", "rack": "D", "name": "Recycled", "code": "R", "lot": "D-412", "from": 28, "bale": "a6b7a8", "strap": "2f7a57", "col": "38a169", "base_price": 125, "gloss": 0.9},
	{"id": "lyocell", "rack": "E", "name": "Lyocell", "code": "L", "lot": "E-518", "from": 36, "bale": "d4eef4", "strap": "0099b8", "col": "00b5d8", "base_price": 160, "gloss": 0.38},
	{"id": "elastane", "rack": "F", "name": "Elastane", "code": "E", "lot": "F-625", "from": 45, "bale": "efe0f8", "strap": "9333ea", "col": "9f7aea", "base_price": 195, "gloss": 0.45},
]

# Realistic unlock progression replacing Silk/Cashmere:
# Cotton (Ring) -> Polyester & PC Blends -> Rotor Denim -> Viscose -> Compact -> Air-Jet Recycled -> Lyocell -> Core-Spun Elastane
const FABRICS := [
	{"id": "cotton", "name": "Cotton Ring", "system": "Ring", "from": 1, "bale": "f4f1ea", "spool": "ffffff", "value": 1.0},
	{"id": "pc_blend", "name": "Poly/Cotton PC", "system": "Ring/Blend", "from": 6, "bale": "eef6ff", "spool": "2f80ed", "value": 1.15},
	{"id": "rotor_denim", "name": "Rotor Denim", "system": "Rotor", "from": 12, "bale": "5f86c8", "spool": "2f56a8", "value": 1.25},
	{"id": "viscose", "name": "Viscose Jersey", "system": "Ring", "from": 16, "bale": "f7ebd0", "spool": "f0b429", "value": 1.35},
	{"id": "compact", "name": "Compact Combed", "system": "Compact", "from": 22, "bale": "f5f2e8", "spool": "56ccf2", "value": 1.45},
	{"id": "recycled", "name": "Recycled Air-Jet", "system": "Air-Jet", "from": 28, "bale": "a6b7a8", "spool": "38a169", "value": 1.55},
	{"id": "lyocell", "name": "Lyocell Tencel", "system": "Air-Jet", "from": 36, "bale": "d4eef4", "spool": "00b5d8", "value": 1.65},
	{"id": "elastane", "name": "Core-Spun Elastane", "system": "Core-Spun", "from": 45, "bale": "efe0f8", "spool": "9f7aea", "value": 1.85},
]

static func material_def(id: String) -> Dictionary:
	for m in MATERIALS:
		if String(m["id"]) == id:
			return m
	return MATERIALS[0]

static func material_index(id: String) -> int:
	for i in MATERIALS.size():
		if String(MATERIALS[i]["id"]) == id:
			return i
	return 0

static func unlocked_materials(level: int) -> Array[String]:
	var out: Array[String] = []
	for m in MATERIALS:
		if level >= int(m["from"]):
			out.append(String(m["id"]))
	return out

static func market_prices(day: int) -> Dictionary:
	var out := {}
	for i in MATERIALS.size():
		var m: Dictionary = MATERIALS[i]
		var seed_v := sin(float(day * 17 + i * 31) * 0.73)
		var mult := snappedf(1.0 + seed_v * 0.2, 0.01)
		out[String(m["id"])] = {
			"mult": mult,
			"price": int(round(float(m["base_price"]) * mult)),
			"trend": 1 if seed_v > 0.04 else (-1 if seed_v < -0.04 else 0),
		}
	return out

static func generate_orders(level: int, day: int) -> Array[Dictionary]:
	var L := clampi(level, 1, 999)
	var mkt := market_prices(day)
	var pool: Array[Dictionary] = [
		{"id": "cot_ring", "title": "Cotton · Ne 24 · Ring", "system": "Ring", "ne": "Ne 24", "recipe": ["cotton", "cotton", "cotton"], "blend": false, "base": 220, "time": 90.0},
	]
	if L >= 6:
		pool.append({"id": "poly_ring", "title": "Polyester · Ne 30 · Ring", "system": "Ring", "ne": "Ne 30", "recipe": ["polyester", "polyester", "polyester"], "blend": false, "base": 280, "time": 85.0})
		pool.append({"id": "pc_6535", "title": "PC 65/35 · Ne 30 · Air-Jet", "system": "Air-Jet", "ne": "Ne 30", "recipe": ["polyester", "cotton", "polyester", "cotton"], "blend": true, "base": 360, "time": 95.0})
	if L >= 12:
		pool.append({"id": "cot_denim", "title": "Cotton · Ne 20 · Rotor · Denim", "system": "Rotor", "ne": "Ne 20", "recipe": ["cotton", "cotton", "cotton", "cotton"], "blend": false, "base": 340, "time": 95.0})
	if L >= 16:
		pool.append({"id": "vis_jers", "title": "Viscose · Ne 30 · Jersey", "system": "Ring", "ne": "Ne 30", "recipe": ["viscose", "viscose", "viscose"], "blend": false, "base": 400, "time": 90.0})
		pool.append({"id": "pv_5050", "title": "PV 50/50 · Ne 30 · Blend", "system": "Air-Jet", "ne": "Ne 30", "recipe": ["polyester", "viscose", "polyester", "viscose"], "blend": true, "base": 460, "time": 100.0})
	if L >= 28:
		pool.append({"id": "rec_air", "title": "Recycled 50/50 · Ne 24 · Air-Jet", "system": "Air-Jet", "ne": "Ne 24", "recipe": ["recycled", "cotton", "recycled", "cotton"], "blend": true, "base": 520, "time": 100.0})
	if L >= 36:
		pool.append({"id": "lyo_cmp", "title": "Lyocell · Ne 40 · Compact", "system": "Compact", "ne": "Ne 40", "recipe": ["lyocell", "lyocell", "lyocell", "lyocell"], "blend": false, "base": 620, "time": 105.0})
	if L >= 45:
		pool.append({"id": "ela_core", "title": "Core-Spun · Ne 30+40D · Elastane", "system": "Core-Spun", "ne": "Ne 30+40D", "recipe": ["cotton", "elastane", "cotton", "elastane"], "blend": true, "base": 760, "time": 110.0})
	# Put the newest unlocked order first so progression feels immediate
	pool.reverse()
	var out: Array[Dictionary] = []
	for i in mini(pool.size(), 4):
		var o: Dictionary = pool[i].duplicate(true)
		var rec: Array = o["recipe"]
		var m_sum := 0.0
		for mat_id in rec:
			m_sum += float(mkt[String(mat_id)]["mult"])
		var m_avg := m_sum / maxf(1.0, float(rec.size()))
		o["payout"] = int(round((float(o["base"]) + L * 14.0) * m_avg))
		o["market_mult"] = snappedf(m_avg, 0.01)
		o["picked"] = 0
		o["delivered"] = 0
		o["slots_mats"] = []
		o["x2"] = false
		out.append(o)
	return out

static func fabric_index(level: int) -> int:
	var idx := 0
	for i in FABRICS.size():
		if level >= int(FABRICS[i]["from"]):
			idx = i
	return idx

static func fabric_for(level: int) -> Dictionary:
	return FABRICS[fabric_index(level)]

# ---------------------------------------------------------------- v2.2: rival showdowns
static func is_showdown(level: int) -> bool:
	return level >= 5 and level % 10 == 5

static func showdown_rival(level: int) -> String:
	return "Rui" if level < 30 else "FioNorte"

static func showdown_prize(level: int) -> Dictionary:
	return {"coins": 600 + level * 40, "gems": 8 + level / 10 * 2}

static func find_item(list: Array, id: String) -> Dictionary:
	for it in list:
		if it["id"] == id:
			return it
	return list[0]
