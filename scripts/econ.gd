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
	{"id": "fork_speed", "name": "Forklift Speed", "desc": "+8% drive speed", "base": 450, "max": 20},
	{"id": "lift_speed", "name": "Lift Speed", "desc": "+12% fork speed & +0.1 m height", "base": 400, "max": 15},
	{"id": "carry2", "name": "Heavy Forks", "desc": "Carry 2 bales (Lv 2: 3 bales, Lv 3: +20% lift)", "base": 12000, "max": 3},
	{"id": "tower_speed", "name": "Tower Power", "desc": "+10% take-off speed", "base": 550, "max": 20},
	{"id": "slots", "name": "Extra Slot", "desc": "+1 bale slot on the line", "base": 4500, "max": 3},
	{"id": "truck", "name": "Bigger Truck", "desc": "+2 bales per truck load", "base": 2200, "max": 5},
	{"id": "quota_bonus", "name": "Quality Bonus", "desc": "+5% fibre counted", "base": 800, "max": 15},
	{"id": "coin_bonus", "name": "Better Margins", "desc": "+8% coins per kg", "base": 900, "max": 15},
	{"id": "scissors", "name": "Heavy Tesoura", "desc": "Sharper steel cutters (Lv 3: 2 bands, Lv 5: 3 bands)", "base": 2500, "max": 5},
	{"id": "loc_fabrica_upg", "name": "Fabrica Carding Line", "desc": "+12% payout inside the Fabrica", "base": 3500, "max": 5, "loc": "fabrica"},
	{"id": "loc_outside_upg", "name": "Yard Logistics Bay", "desc": "+10% payout & +1 truck bale in Outside Yard", "base": 5000, "max": 5, "loc": "outside"},
	{"id": "loc_port_upg", "name": "Port Gantry Crane", "desc": "+15% container order payout at Port Dock", "base": 7500, "max": 5, "loc": "port"},
	{"id": "loc_fionorte_upg", "name": "Showdown Turbo Line", "desc": "+15% FioNorte payout & faster Fever", "base": 9500, "max": 5, "loc": "fionorte"},
	{"id": "coffee_tier", "name": "Coffee Quality", "desc": "Bica -> Galao -> Double Espresso (stronger buff)", "base": 2800, "max": 2},
	{"id": "coffee_machine", "name": "Espresso Machine", "desc": "Slower fatigue drain & longer caffeine boost", "base": 3200, "max": 5},
]

const WORKERS := [
	{"id": "driver", "name": "Forklift Driver", "desc": "Auto-delivers bales & earns offline", "base": 2200, "value": 6},
	{"id": "wh_clerk", "name": "Warehouse Clerk", "desc": "Auto-sorts camion bales onto racks", "base": 3800, "value": 10},
	{"id": "maintenance", "name": "Mill Mechanic", "desc": "-10% maintenance cost & helps fix jams", "base": 5200, "value": 14},
	{"id": "cleaning", "name": "Cleaning Operator", "desc": "Auto-fixes the cleaning line", "base": 1800, "value": 5},
	{"id": "mixing", "name": "Blending Operator", "desc": "Auto-fixes mixing", "base": 2800, "value": 7},
	{"id": "carding", "name": "Carding Operator", "desc": "Auto-fixes carding", "base": 4400, "value": 10},
	{"id": "drawframe", "name": "Draw Frame Operator", "desc": "Auto-fixes the draw frame", "base": 6500, "value": 13},
	{"id": "ring", "name": "Ring Doffer", "desc": "Auto-doffs ring bobbins", "base": 9200, "value": 18},
	{"id": "rotor", "name": "Rotor Technician", "desc": "Auto-cleans rotors", "base": 12500, "value": 24},
	{"id": "airjet", "name": "Air-Jet Technician", "desc": "Keeps air pressure up", "base": 16500, "value": 30},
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
	return int(round(float(d["base"]) * pow(1.72, lvl)))

static func worker_cost(id: String, lvl: int) -> int:
	var d := worker_def(id)
	if d.is_empty():
		return 0
	return int(round(float(d["base"]) * pow(1.75, lvl)))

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
	var t := 65.0 + minf(L, 30) * 1.0
	var quota := 210.0 + 42.0 * (L - 1) + 8.0 * pow(maxf(L - 20, 0), 1.25)
	if L == 1:
		quota = 140.0
		t = 120.0
	if boss:
		quota *= 1.25
		t += 15.0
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
	{"label": "50", "coins": 50, "col": "f6c21c"},
	{"label": "2 GEMS", "gems": 2, "col": "3fb8ff"},
	{"label": "120", "coins": 120, "col": "ff7a3d"},
	{"label": "BOOST", "boost": 1, "col": "8a5cff"},
	{"label": "RUSH", "rush": 1, "col": "4cd964"},
	{"label": "5 GEMS", "gems": 5, "col": "2f6fd6"},
	{"label": "350", "coins": 350, "col": "ff4d6d"},
	{"label": "JACKPOT", "gems": 15, "col": "ffd21a"},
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
	{"coins": 80}, {"gems": 2}, {"coins": 180, "rush": 1}, {"gems": 4}, {"coins": 350, "rush": 1}, {"gems": 8}, {"gems": 15, "coins": 900},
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
	{"id": "bales", "name": "Bale Mover", "steps": [25, 250, 2000, 10000], "gems": [3, 8, 20, 45]},
	{"id": "kg", "name": "Fibre Factory", "steps": [2500, 35000, 250000, 1000000], "gems": [3, 10, 25, 55]},
	{"id": "shifts", "name": "Career Grinder", "steps": [5, 25, 75, 180], "gems": [3, 8, 20, 45]},
	{"id": "stars", "name": "Star Employee", "steps": [10, 60, 150], "gems": [3, 10, 25]},
	{"id": "stations", "name": "Mill Builder", "steps": [1, 4, 7], "gems": [3, 8, 20]},
	{"id": "workers", "name": "Plant Manager", "steps": [1, 6, 20], "gems": [3, 10, 25]},
	{"id": "combo", "name": "Combo King", "steps": [3, 5, 8], "gems": [2, 6, 15]},
	{"id": "metal", "name": "Metal Detector", "steps": [5, 30, 120], "gems": [3, 8, 20]},
	{"id": "bobbins", "name": "Yarn Shipper", "steps": [25, 250, 2500], "gems": [3, 10, 30]},
	{"id": "versus", "name": "Showdown Champ", "steps": [1, 10, 50], "gems": [3, 8, 25]},
	{"id": "fevers", "name": "Fever Master", "steps": [3, 15, 60], "gems": [3, 10, 25]},
	{"id": "emergencies", "name": "Emergency Hero", "steps": [3, 20, 80], "gems": [3, 10, 25]},
	{"id": "golden", "name": "Golden Cutter", "steps": [2, 12, 50], "gems": [4, 12, 30]},
	{"id": "side_jobs", "name": "Zero Idle Pro", "steps": [5, 30, 120], "gems": [3, 10, 25]},
	{"id": "cafes", "name": "Caffeine Veteran", "steps": [10, 50, 100, 300], "gems": [3, 10, 25, 50]},
]

const FORK_SKINS := [
	{"id": "classic", "name": "Classic Yellow", "body": "f8b814", "accent": "2d3138", "cost": {}},
	{"id": "rust", "name": "Rusted Vintage", "body": "a4582c", "accent": "4a3a2c", "cost": {"coins": 24000, "ads": 6}, "finish": "rust"},
	{"id": "fire", "name": "Crimson Racer", "body": "d0141e", "accent": "1c1c1c", "cost": {"coins": 38000, "ads": 8}, "finish": "race"},
	{"id": "neon", "name": "Neon Turbo", "body": "1b1f33", "accent": "00e5ff", "cost": {"coins": 65000, "ads": 10}, "glow": "00f0ff", "finish": "neon"},
	{"id": "gold", "name": "Golden Tycoon", "body": "ffcc33", "accent": "b07a10", "cost": {"coins": 140000, "ads": 14}, "metal": true, "finish": "gold"},
	{"id": "boss", "name": "Boss Luxury", "body": "17181e", "accent": "e8b923", "cost": {"coins": 240000, "ads": 18}, "metal": true, "finish": "chrome"},
	{"id": "titanium", "name": "Titanium Pro", "body": "9aa8b8", "accent": "1f2937", "cost": {"coins": 350000, "ads": 20}, "metal": true, "finish": "chrome"},
	{"id": "onyx", "name": "Owner's Onyx", "body": "111318", "accent": "ffd21a", "cost": {"coins": 500000, "ads": 24}, "metal": true, "finish": "gold"},
	{"id": "ocean", "name": "Ocean Blue", "body": "2f7be0", "accent": "f3f3f3", "cost": {"gems": 85}},
	{"id": "lime", "name": "Neon Lime", "body": "8de022", "accent": "1d1d1d", "cost": {"ads": 6}},
	{"id": "candy", "name": "Candy Pink", "body": "ff6fb5", "accent": "ffffff", "cost": {"level": 18}},
	{"id": "carbon", "name": "Carbon", "body": "33363d", "accent": "ff7a1a", "cost": {"ads": 10}},
	{"id": "mint", "name": "Mint", "body": "3fd6b0", "accent": "17463b", "cost": {"gems": 140}},
	{"id": "emerald", "name": "Emerald Export", "body": "10b981", "accent": "f6c21c", "cost": {"gems": 220}, "metal": true, "finish": "chrome"},
	{"id": "brand_gold", "name": "Couture Gold (Event)", "body": "eab308", "accent": "111827", "cost": {"event": 120}, "metal": true, "finish": "gold"},
	{"id": "solar_orange", "name": "Heatwave Chrome (Event)", "body": "f97316", "accent": "fef08a", "cost": {"event": 120}, "metal": true, "finish": "chrome"},
	{"id": "xmas_red", "name": "Festive Mill (Event)", "body": "dc2626", "accent": "16a34a", "cost": {"event": 120}, "metal": true, "finish": "race"},
]
const HORNS := [
	{"id": "classic", "name": "Classic Beep", "sound": "horn_classic", "col": "f8b814", "cost": {}},
	{"id": "truck", "name": "Truck Airhorn", "sound": "horn_truck", "col": "ff7a3d", "cost": {"coins": 14000, "ads": 4}},
	{"id": "whistle", "name": "Mill Whistle", "sound": "horn_whistle", "col": "8dd8ff", "cost": {"coins": 28000, "ads": 6}},
	{"id": "port_fog", "name": "Port Foghorn", "sound": "horn_port_fog", "col": "3b82f6", "cost": {"coins": 55000, "ads": 8}},
	{"id": "boss", "name": "Boss Blast", "sound": "horn_boss", "col": "e8b923", "cost": {"coins": 85000, "ads": 10}},
	{"id": "mill_siren", "name": "Shift Siren", "sound": "horn_mill_siren", "col": "ef4444", "cost": {"coins": 110000, "ads": 12}},
]
const OUTFITS := [
	{"id": "orange", "name": "Safety Orange", "vest": "ff7a1a", "hat": "ffd21a", "cost": {}},
	{"id": "lime", "name": "Hi-Vis Lime", "vest": "b6f02a", "hat": "ffffff", "cost": {"gems": 35}},
	{"id": "blue", "name": "Mill Blue", "vest": "2f6fd6", "hat": "f6c21c", "cost": {"ads": 4}},
	{"id": "red", "name": "Supervisor", "vest": "d83a2e", "hat": "ffffff", "cost": {"level": 14}},
	{"id": "port_navy", "name": "Dock Master", "vest": "1d4ed8", "hat": "ffffff", "cost": {"gems": 75}},
	{"id": "purple", "name": "Night Crew", "vest": "7d4cff", "hat": "2a2a2a", "cost": {"gems": 95}},
	{"id": "chief_white", "name": "Plant Director", "vest": "f1f5f9", "hat": "e8b923", "cost": {"gems": 150}},
]
const THEMES := [
	{"id": "sunny", "name": "Classic Teixeira", "sky": 0, "cost": {}},
	{"id": "sunset", "name": "Sunset Gold", "sky": 1, "cost": {"coins": 25000, "ads": 4}},
	{"id": "modern", "name": "Clean Modern", "sky": 5, "cost": {"coins": 42000, "ads": 6}},
	{"id": "night", "name": "Night Shift Neon", "sky": 2, "cost": {"coins": 60000, "ads": 8}},
	{"id": "rainy_port", "name": "Atlantic Rain", "sky": 3, "cost": {"coins": 75000, "ads": 8}},
	{"id": "winter", "name": "Winter Mill", "sky": 3, "cost": {"ads": 8}},
	{"id": "foundry", "name": "Steel & Ember", "sky": 1, "cost": {"coins": 130000, "ads": 12}},
	{"id": "sakura", "name": "Sakura Spring", "sky": 4, "cost": {"gems": 160}},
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
	return int((95.0 + level * 11.0) * float(order.get("cash", 1.0)))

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
		o["payout"] = int(round((float(o["base"]) * 0.52 + L * 6.0) * m_avg))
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


# ---------------------------------------------------------------- v2.4: 4 Work Locations, Career Ranks, Expenses & Weekly Goals
const LOCATIONS := [
	{
		"id": "fabrica",
		"name": "Inside the Fabrica",
		"short": "FABRICA",
		"desc": "Warehouse hall attached to the spinning floor. Short drives & fast combos.",
		"bonus": "+15% Payout · +25% Combo",
		"unlock_lvl": 1,
		"cost": 0,
		"col": "2f80ed",
		"payout_mult": 1.15,
		"combo_mult": 1.25,
		"camion_bales": 6,
		"fever_mult": 1.0,
		"sky": 0,
		"upg": "loc_fabrica_upg",
	},
	{
		"id": "outside",
		"name": "Outside Yard",
		"short": "YARD",
		"desc": "Separate warehouse building, rain & night shifts, bigger supplier trucks.",
		"bonus": "8-Bale Trucks · Weather Bonus",
		"unlock_lvl": 3,
		"cost": 0,
		"col": "38a169",
		"payout_mult": 1.25,
		"combo_mult": 1.0,
		"camion_bales": 8,
		"fever_mult": 1.1,
		"sky": 2,
		"upg": "loc_outside_upg",
	},
	{
		"id": "port",
		"name": "Port / Rail Dock",
		"short": "PORT DOCK",
		"desc": "Cotton containers from Brazil & USA unloaded by rail & gantry crane.",
		"bonus": "+45% Huge Container Orders",
		"unlock_lvl": 5,
		"cost": 0,
		"col": "0099b8",
		"payout_mult": 1.45,
		"combo_mult": 1.1,
		"camion_bales": 8,
		"fever_mult": 1.15,
		"sky": 0,
		"upg": "loc_port_upg",
	},
	{
		"id": "fionorte",
		"name": "FioNorte Rival Mill",
		"short": "FIONORTE",
		"desc": "High-stakes showdown mill. Beat Rui and win rival yarn contracts back!",
		"bonus": "+60% Showdown · 1.35x Fever",
		"unlock_lvl": 9,
		"cost": 0,
		"col": "d83a2e",
		"payout_mult": 1.60,
		"combo_mult": 1.2,
		"camion_bales": 7,
		"fever_mult": 1.35,
		"sky": 1,
		"upg": "loc_fionorte_upg",
	},
]

const CAREER_RANKS := [
	{"id": "rookie", "name": "Rookie", "shifts": 0, "kg": 0, "orders": 0, "wage_bonus": 0.00, "col": "94a3b8"},
	{"id": "operator", "name": "Operator", "shifts": 5, "kg": 2500, "orders": 5, "wage_bonus": 0.05, "col": "4cd964"},
	{"id": "senior", "name": "Senior Operator", "shifts": 15, "kg": 12000, "orders": 20, "wage_bonus": 0.10, "col": "38bdf8"},
	{"id": "leader", "name": "Shift Leader", "shifts": 30, "kg": 40000, "orders": 55, "wage_bonus": 0.16, "col": "f59e0b"},
	{"id": "supervisor", "name": "Supervisor", "shifts": 55, "kg": 110000, "orders": 120, "wage_bonus": 0.22, "col": "f97316"},
	{"id": "manager", "name": "Mill Manager", "shifts": 90, "kg": 280000, "orders": 250, "wage_bonus": 0.30, "col": "a855f7"},
	{"id": "owner", "name": "Mill Owner", "shifts": 150, "kg": 650000, "orders": 500, "wage_bonus": 0.40, "col": "ffd21a"},
]

const WEEKLY_GOALS := [
	{"id": "bales", "text": "Move %d bales this week", "n": 80, "reward": {"coins": 900, "gems": 4}},
	{"id": "kg", "text": "Produce %d kg this week", "n": 15000, "reward": {"coins": 1200, "gems": 5}},
	{"id": "orders", "text": "Complete %d yarn orders", "n": 18, "reward": {"coins": 1400, "gems": 6}},
	{"id": "fevers", "text": "Trigger Fever Mode %d times", "n": 6, "reward": {"coins": 1000, "gems": 5}},
]

const YARN_COLLECTION := [
	{"id": "cot_ring", "name": "Cotton Ne 24 Ring", "eur_kg": 2.15, "gems": 3},
	{"id": "poly_ring", "name": "Polyester Ne 30 Ring", "eur_kg": 1.85, "gems": 3},
	{"id": "pc_6535", "name": "PC 65/35 Air-Jet", "eur_kg": 2.35, "gems": 4},
	{"id": "cot_denim", "name": "Cotton Ne 20 Denim", "eur_kg": 2.45, "gems": 4},
	{"id": "vis_jers", "name": "Viscose Ne 30 Jersey", "eur_kg": 2.80, "gems": 5},
	{"id": "pv_5050", "name": "PV 50/50 Blend", "eur_kg": 2.65, "gems": 5},
	{"id": "rec_air", "name": "Recycled 50/50 Air-Jet", "eur_kg": 2.55, "gems": 6},
	{"id": "lyo_cmp", "name": "Lyocell Ne 40 Compact", "eur_kg": 3.65, "gems": 7},
	{"id": "ela_core", "name": "Core-Spun Elastane", "eur_kg": 5.40, "gems": 8},
]

static func location_def(id: String) -> Dictionary:
	for l in LOCATIONS:
		if String(l["id"]) == id:
			return l
	return LOCATIONS[0]

static func career_rank_index(shifts: int, total_kg: float, orders: int) -> int:
	var idx := 0
	for i in CAREER_RANKS.size():
		var r: Dictionary = CAREER_RANKS[i]
		if shifts >= int(r["shifts"]) and total_kg >= float(r["kg"]) and orders >= int(r["orders"]):
			idx = i
	return idx

static func truck_fee(level: int, auto_order: bool) -> int:
	var raw := 35 + level * 3
	return int(raw * 0.5) if auto_order else raw

static func maintenance_fee(level: int, stations: int, mech_lvl: int, gross_coins: int) -> int:
	var base := float(20 + level * 4 + stations * 12)
	var pct := float(gross_coins) * 0.08
	var discount := maxf(0.35, 1.0 - mech_lvl * 0.10)
	return mini(int(gross_coins * 0.25), int(round(maxf(base, pct) * discount)))

static func total_max_economy_cost() -> int:
	var tot := 0
	for u in UPGRADES:
		var mx := int(u["max"])
		for lv in mx:
			tot += upgrade_cost(String(u["id"]), lv)
	for w in WORKERS:
		for lv in 5:
			tot += worker_cost(String(w["id"]), lv)
	for l in LOCATIONS:
		tot += int(l["cost"])
	for list in [FORK_SKINS, HORNS, THEMES]:
		for it in list:
			var c: Dictionary = it["cost"]
			if c.has("coins"):
				tot += int(c["coins"])
	return tot


# ---------------------------------------------------------------- v2.4: Coffee Machine, Gossip (32 lines) & Raise/Promotion
const COFFEE_TIERS := [
	{"id": "bica", "name": "Bica", "cost": 25, "energy": 48.0, "speed": 1.15, "dur": 18.0},
	{"id": "galao", "name": "Galao", "cost": 40, "energy": 72.0, "speed": 1.22, "dur": 22.0},
	{"id": "double", "name": "Double Espresso", "cost": 65, "energy": 100.0, "speed": 1.30, "dur": 28.0},
]

const COFFEE_GOSSIP := [
	{"who": "Bia", "text": "Canteen is serving bacalhau com natas today — grab a plate before the night shift!", "hint": ""},
	{"who": "Bia", "text": "Heard we're getting a shiny new Rieter carding line next quarter if quotas hold!", "hint": ""},
	{"who": "Chief Fernanda", "text": "Rui told Sr. Armando his forklift had a flat tyre... on solid rubber wheels.", "hint": ""},
	{"who": "Bia", "text": "Psst — FioNorte is trying to poach our ring-frame operators with free parking.", "hint": ""},
	{"who": "Chief Fernanda", "text": "Sr. Armando had two bicas before 7 AM. Mood forecast: strict but fair today.", "hint": ""},
	{"who": "Bia", "text": "Somebody put sugar in the coffee bean hopper again. Definitely not looking at Rui.", "hint": ""},
	{"who": "Chief Fernanda", "text": "Keep an eye on the racks, kid — Rui's been hanging around the label printer.", "hint": "sabotage"},
	{"who": "Bia", "text": "Word from export sales: Paris buyers are hungry for Viscose Jersey this week!", "hint": "vip"},
	{"who": "Chief Fernanda", "text": "Cotton Ne 24 Ring orders are paying steady — clean cuts keep the boss smiling.", "hint": "demand"},
	{"who": "Bia", "text": "You didn't hear it from me, rookie, but Fernanda thinks you're due for a raise.", "hint": "raise"},
	{"who": "Sr. Armando", "text": "In 1988 we unloaded twenty bales before breakfast with one bica and no complaints!", "hint": ""},
	{"who": "Bia", "text": "The Santos container from Brazil smelled like roasted coffee beans this morning.", "hint": ""},
	{"who": "Chief Fernanda", "text": "Don't let the carding cans overflow — the new mechanic charges double on Fridays.", "hint": ""},
	{"who": "Rui", "text": "Enjoy your little espresso, rookie. FioNorte's paying double for fast drivers.", "hint": ""},
	{"who": "Bia", "text": "Milan denim buyers called twice already — expect a Rotor Denim rush soon!", "hint": "vip"},
	{"who": "Chief Fernanda", "text": "Who left the warehouse roller door half-open during the rain? My clipboard is soaked!", "hint": ""},
	{"who": "Bia", "text": "Little tip: alternate Polyester and Cotton on the opener slots for that +50% Perfect Mix!", "hint": ""},
	{"who": "Sr. Armando", "text": "A clean blowroom makes clean yarn. Sweep those fibre piles, kid!", "hint": ""},
	{"who": "Bia", "text": "Tokyo's recycled Air-Jet contract is huge — keep Rack D stocked!", "hint": "demand"},
	{"who": "Chief Fernanda", "text": "Rui claims he 'accidentally' swapped two rack tags. Nobody buys that story.", "hint": "sabotage"},
	{"who": "Bia", "text": "The espresso machine makes a funny rattle before it jams — give it a quick tap if it does.", "hint": ""},
	{"who": "Chief Fernanda", "text": "Good shift so far, operator. Keep those steel bands snapping cleanly!", "hint": ""},
	{"who": "Bia", "text": "Rumour says a golden cotton bale slipped into the Santos shipment. Cut it for gems!", "hint": ""},
	{"who": "Sr. Armando", "text": "Electricity bills are crazy this month — if a blackout hits, flip the breaker fast!", "hint": ""},
	{"who": "Bia", "text": "Half the spinning floor runs on bicas and pastel de nata before 9 AM.", "hint": ""},
	{"who": "Chief Fernanda", "text": "Memphis cotton arrived crisp and dry — best staple length we've seen all year.", "hint": ""},
	{"who": "Bia", "text": "Did you see Rui's rival forklift? Painted red just to look faster than ours.", "hint": ""},
	{"who": "Chief Fernanda", "text": "Chain clean cuts and fast deliveries — Fever Mode triples the shift payout!", "hint": ""},
	{"who": "Bia", "text": "Sr. Armando secretly loves when someone hits 3 stars on a Boss Shift.", "hint": ""},
	{"who": "Sr. Armando", "text": "Hard work earns promotions here, kid — not smooth talk by the coffee machine!", "hint": "raise"},
	{"who": "Bia", "text": "Someone left a cone of Lyocell in the break room. Silkiest coaster I've ever seen.", "hint": ""},
	{"who": "Chief Fernanda", "text": "Short break, strong bica, back on the forks — that's the Yarntown rhythm!", "hint": ""},
]

const RAISE_COOLDOWN_SHIFTS := 2
const MAX_RAISE_PCT := 50

static func coffee_def(tier: int) -> Dictionary:
	return COFFEE_TIERS[clampi(tier, 0, COFFEE_TIERS.size() - 1)]

static func evaluate_raise(save_d: Dictionary, shift_safety: int) -> Dictionary:
	var cur_pct := int(save_d.get("raise_pct", 0))
	if cur_pct >= MAX_RAISE_PCT:
		return {"ok": false, "reason": "max", "who": "Sr. Armando", "line": "You're already at top pay (+%d%%), kid! Own the mill next!" % cur_pct}
	var shifts := int(save_d.get("shifts_played", 0))
	var last_s := int(save_d.get("last_raise_shift", -99))
	if shifts - last_s < RAISE_COOLDOWN_SHIFTS:
		var wait_s := RAISE_COOLDOWN_SHIFTS - (shifts - last_s)
		return {"ok": false, "reason": "cooldown", "who": "Chief Fernanda", "line": "Easy, rookie — you just asked! Work %d more shift(s) first." % wait_s}
	var orders := int(save_d.get("orders_done", 0))
	var req_orders := (cur_pct / 5 + 1) * 4
	if shift_safety >= 2:
		return {"ok": false, "reason": "safety", "who": "Sr. Armando", "line": "A raise? The line tripped %d times this shift! Keep it clean first." % shift_safety, "goal_orders": req_orders}
	if orders < req_orders:
		var need := req_orders - orders
		return {"ok": false, "reason": "orders", "who": "Sr. Armando", "line": "Not yet, kid — complete %d more yarn orders (%d/%d) and ask again." % [need, orders, req_orders], "goal_orders": req_orders}
	return {"ok": true, "add_pct": 5, "new_pct": cur_pct + 5, "who": "Chief Fernanda", "line": "You've earned it! Permanent +5%% shift pay approved (now +%d%%)!" % (cur_pct + 5)}


# ---------------------------------------------------------------- v2.6: Full Mill Chain, 42-Yarn Book, Prestige, Cliffhangers, Events & BPH Leaderboard
const MILL_CHAIN := [
	{"id": "opener", "name": "Bale Opener", "desc": "Plucks raw cotton & synthetic bales into tufts.", "unlock_lvl": 1, "cost": 0, "bonus": "Base Line"},
	{"id": "carding", "name": "Carding Line", "desc": "Aligns fibres into clean sliver cans.", "unlock_lvl": 3, "cost": 6500, "bonus": "+15% Mill Payout"},
	{"id": "drawing", "name": "Draw Frame", "desc": "Blends & doubles slivers for even yarn count.", "unlock_lvl": 7, "cost": 18000, "bonus": "+30% Mill Payout"},
	{"id": "roving", "name": "Roving / Simplex", "desc": "Drafts sliver onto bobbins ready for spinning.", "unlock_lvl": 12, "cost": 45000, "bonus": "+45% Mill Payout"},
	{"id": "ring", "name": "Ring Spinning Frame", "desc": "Twists high-strength Ne 20–60 ring yarn.", "unlock_lvl": 18, "cost": 110000, "bonus": "+65% Mill Payout"},
	{"id": "cone_ship", "name": "Yarn Cone Shipping", "desc": "Auto-winds & exports finished yarn cones!", "unlock_lvl": 25, "cost": 260000, "bonus": "+90% Mill Payout"},
]

const YARN_SETS := [
	{"id": "ring", "name": "Ring Cotton Classics", "gems": 25, "coins": 5000},
	{"id": "compact", "name": "Compact & Combed", "gems": 30, "coins": 7500},
	{"id": "denim", "name": "Rotor & Denim", "gems": 25, "coins": 6000},
	{"id": "melange", "name": "Blends & Melange", "gems": 30, "coins": 7000},
	{"id": "fancy", "name": "Specialty & Core-Spun", "gems": 35, "coins": 9000},
	{"id": "eco", "name": "Eco & Technical", "gems": 40, "coins": 12000},
]

# 42 authentic real-world spinning-mill yarn types (6 sets x 7 yarns)
const YARN_BOOK := [
	# Set 1: Ring Cotton
	{"id": "y_ne16", "set": "ring", "name": "Carded Ne 16", "rarity": "common", "min_chain": 0},
	{"id": "y_ne20", "set": "ring", "name": "Ring Cotton Ne 20", "rarity": "common", "min_chain": 0},
	{"id": "y_ne24", "set": "ring", "name": "Ring Cotton Ne 24", "rarity": "common", "min_chain": 0},
	{"id": "y_ne30", "set": "ring", "name": "Ring Cotton Ne 30", "rarity": "common", "min_chain": 1},
	{"id": "y_ne36", "set": "ring", "name": "Combed Ne 36", "rarity": "rare", "min_chain": 1},
	{"id": "y_ne40", "set": "ring", "name": "Combed Ne 40", "rarity": "epic", "min_chain": 2},
	{"id": "y_ne50", "set": "ring", "name": "Super-Combed Ne 50", "rarity": "legendary", "min_chain": 3},
	# Set 2: Compact & Combed
	{"id": "y_c30", "set": "compact", "name": "Compact Ne 30", "rarity": "common", "min_chain": 1},
	{"id": "y_c40", "set": "compact", "name": "Compact Ne 40", "rarity": "rare", "min_chain": 1},
	{"id": "y_c50", "set": "compact", "name": "Compact Ne 50", "rarity": "rare", "min_chain": 2},
	{"id": "y_c60", "set": "compact", "name": "Compact Ne 60", "rarity": "epic", "min_chain": 3},
	{"id": "y_c80", "set": "compact", "name": "ELS Compact Ne 80", "rarity": "legendary", "min_chain": 4},
	{"id": "y_gassed", "set": "compact", "name": "Gassed Mercerized", "rarity": "epic", "min_chain": 3},
	{"id": "y_siro", "set": "compact", "name": "Siro-Spun Ne 40/2", "rarity": "rare", "min_chain": 2},
	# Set 3: Rotor & Denim
	{"id": "y_oe6", "set": "denim", "name": "Open-End Ne 6", "rarity": "common", "min_chain": 0},
	{"id": "y_oe7", "set": "denim", "name": "Denim Warp Ne 7", "rarity": "common", "min_chain": 0},
	{"id": "y_oe10", "set": "denim", "name": "Rotor Ne 10", "rarity": "common", "min_chain": 1},
	{"id": "y_d12", "set": "denim", "name": "Ring Denim Ne 12", "rarity": "rare", "min_chain": 1},
	{"id": "y_ind16", "set": "denim", "name": "Indigo Rope Ne 16", "rarity": "rare", "min_chain": 2},
	{"id": "y_oe20", "set": "denim", "name": "Rotor Ne 20", "rarity": "epic", "min_chain": 2},
	{"id": "y_dcd", "set": "denim", "name": "Dual-Core Stretch Denim", "rarity": "legendary", "min_chain": 4},
	# Set 4: Blends & Melange
	{"id": "y_pc65", "set": "melange", "name": "PC 65/35 Ne 30", "rarity": "common", "min_chain": 0},
	{"id": "y_pc50", "set": "melange", "name": "PC 50/50 Ne 24", "rarity": "common", "min_chain": 0},
	{"id": "y_cvc", "set": "melange", "name": "CVC 60/40 Ne 30", "rarity": "rare", "min_chain": 1},
	{"id": "y_heather", "set": "melange", "name": "Heather Grey Melange", "rarity": "rare", "min_chain": 1},
	{"id": "y_oat", "set": "melange", "name": "Oatmeal Melange Ne 24", "rarity": "rare", "min_chain": 2},
	{"id": "y_charc", "set": "melange", "name": "Charcoal Melange Ne 30", "rarity": "epic", "min_chain": 3},
	{"id": "y_tri", "set": "melange", "name": "Tri-Blend 50/25/25", "rarity": "legendary", "min_chain": 4},
	# Set 5: Specialty & Core-Spun
	{"id": "y_slub", "set": "fancy", "name": "Cotton Slub Ne 20", "rarity": "common", "min_chain": 1},
	{"id": "y_nep", "set": "fancy", "name": "Donegal Nep Yarn", "rarity": "rare", "min_chain": 1},
	{"id": "y_flame", "set": "fancy", "name": "Inject Flame Slub", "rarity": "rare", "min_chain": 2},
	{"id": "y_cs40", "set": "fancy", "name": "Core-Spun Ne 30+40D", "rarity": "epic", "min_chain": 2},
	{"id": "y_cs70", "set": "fancy", "name": "Core-Spun Ne 16+70D", "rarity": "epic", "min_chain": 3},
	{"id": "y_t400", "set": "fancy", "name": "Lycra T400 Elastomult", "rarity": "legendary", "min_chain": 4},
	{"id": "y_space", "set": "fancy", "name": "Space-Dyed Jersey", "rarity": "epic", "min_chain": 3},
	# Set 6: Eco & Technical
	{"id": "y_rec50", "set": "eco", "name": "Recycled Air-Jet 50/50", "rarity": "common", "min_chain": 1},
	{"id": "y_grs", "set": "eco", "name": "GRS 100% Recycled", "rarity": "rare", "min_chain": 2},
	{"id": "y_lyo30", "set": "eco", "name": "Lyocell Tencel Ne 30", "rarity": "rare", "min_chain": 2},
	{"id": "y_lyo40", "set": "eco", "name": "Lyocell Tencel Ne 40", "rarity": "epic", "min_chain": 3},
	{"id": "y_modal", "set": "eco", "name": "Micro-Modal Ne 50", "rarity": "epic", "min_chain": 3},
	{"id": "y_mvs", "set": "eco", "name": "Viscose Vortex MVS", "rarity": "rare", "min_chain": 2},
	{"id": "y_gots", "set": "eco", "name": "Organic GOTS Ne 30", "rarity": "legendary", "min_chain": 4},
]

const CLIFFHANGERS := [
	{"act": 1, "title": "Act 1: Rui's Sabotage Trap", "who": "Chief Fernanda", "text": "Rui tampered with the blowroom metal detector right before the export audit! Tomorrow we check the security tape..."},
	{"act": 2, "title": "Act 2: FioNorte Poaches Bia", "who": "Bia", "text": "FioNorte just offered me double salary to jump ship, rookie! Come back tomorrow — I have to tell Sr. Armando my decision."},
	{"act": 3, "title": "Act 3: The Missing Santos Container", "who": "Chief Fernanda", "text": "Container #409 from Brazil vanished off the port manifest — and Rui's cousin drives the flatbed! Investigation continues tomorrow."},
	{"act": 4, "title": "Act 4: Sr. Armando's Secret Debt", "who": "Sr. Armando", "text": "If we miss this Paris Viscose contract, the bank forecloses on Fiacao Teixeira! Tomorrow's shift decides the mill's fate, kid."},
	{"act": 5, "title": "Act 5: Blackout During VIP Audit", "who": "Bia", "text": "Someone cut the main transformer right as the Milan buyers walked in! Tomorrow we catch the mastermind red-handed!"},
	{"act": 6, "title": "Act 6: The Teixeira Showdown", "who": "Chief Fernanda", "text": "FioNorte challenged us to a head-to-head spinning showdown — winner takes the European luxury contract!"},
]

const WEEKLY_EVENTS := [
	{"id": "brand_rush", "name": "Big-Brand Rush Order", "currency": "Export Seals", "skin": "brand_gold", "skin_name": "Couture Gold", "col": "d97706", "desc": "Luxury fashion buyers want record output! Earn Export Seals on every shift & order."},
	{"id": "heatwave", "name": "Summer Mill Heatwave", "currency": "Ice Tokens", "skin": "solar_orange", "skin_name": "Heatwave Chrome", "col": "ea580c", "desc": "Blowroom temps are soaring! Keep energy up with iced bicas and earn Ice Tokens."},
	{"id": "xmas_mill", "name": "Christmas Mill Rush", "currency": "Snowflakes", "skin": "xmas_red", "skin_name": "Festive Mill", "col": "dc2626", "desc": "Holiday knitwear rush! Collect Snowflakes to unlock the limited Festive Mill forklift."},
]

const RIVAL_BPH_NAMES := [
	"Tiago Mendes", "Ines Carvalho", "Diogo Ferreira", "Mariana Costa",
	"Rui Pinto", "Joao Nogueira", "Beatriz Silva", "Pedro Almeida",
	"Sofia Rocha", "Miguel Tavares", "Catarina Lopes", "Andre Ribeiro",
]

static func mill_chain_mult(chain_lvl: int) -> float:
	var m := [1.0, 1.15, 1.30, 1.45, 1.65, 1.90]
	return m[clampi(chain_lvl, 0, m.size() - 1)]

static func pick_yarn_discovery(grade: String, chain_lvl: int) -> Dictionary:
	var cand: Array[Dictionary] = []
	for y in YARN_BOOK:
		if int(y["min_chain"]) <= chain_lvl:
			cand.append(y)
	if cand.is_empty():
		return YARN_BOOK[0]
	# Weight by rarity + bale grade boost
	var roll := randf()
	var want := "common"
	if grade == "A+":
		want = "legendary" if roll < 0.16 else ("epic" if roll < 0.42 else ("rare" if roll < 0.78 else "common"))
	elif grade == "A":
		want = "legendary" if roll < 0.06 else ("epic" if roll < 0.22 else ("rare" if roll < 0.58 else "common"))
	else:
		want = "rare" if roll < 0.22 else "common"
	var filt: Array[Dictionary] = []
	for y in cand:
		if String(y["rarity"]) == want:
			filt.append(y)
	var pool := filt if not filt.is_empty() else cand
	return pool[randi() % pool.size()]

static func can_prestige(unlocked_lv: int, chain_lvl: int) -> bool:
	return unlocked_lv >= 20 or chain_lvl >= 4

static func prestige_tokens_for(unlocked_lv: int, chain_lvl: int) -> int:
	return maxi(1, (unlocked_lv / 10) + (chain_lvl / 2))

static func prestige_mult(count: int) -> float:
	return 1.0 + 0.25 * float(maxi(0, count))

static func current_weekly_event(day_num: int) -> Dictionary:
	var dt := Time.get_date_dict_from_unix_time(day_num * 86400)
	if int(dt.get("month", 1)) == 12:
		return WEEKLY_EVENTS[2] # Christmas Mill in December!
	return WEEKLY_EVENTS[(day_num / 7) % WEEKLY_EVENTS.size()]

static func bph_leaderboard(player_bph: float, player_lvl: int, week_id: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = week_id * 997 + 13
	var base_bph := 30.0 + float(mini(player_lvl, 50)) * 1.1
	var rows: Array[Dictionary] = []
	for i in RIVAL_BPH_NAMES.size():
		var sc := snappedf(base_bph * (0.65 + float(i) * 0.075) + rng.randf_range(-3.0, 5.0), 0.1)
		rows.append({"name": RIVAL_BPH_NAMES[i], "bph": maxf(12.0, sc), "you": false})
	rows.append({"name": "YOU (Fiacao Teixeira)", "bph": snappedf(player_bph, 0.1), "you": true})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["bph"]) > float(b["bph"]))
	return rows

static func weekly_lb_reward(rank_1based: int) -> Dictionary:
	if rank_1based == 1:
		return {"gems": 30, "coins": 5000}
	if rank_1based <= 3:
		return {"gems": 15, "coins": 2500}
	if rank_1based <= 6:
		return {"gems": 8, "coins": 1000}
	return {"gems": 3, "coins": 400}

# ---------- v2.7: Automatic Location Rotation every 2 levels (8 distinct mill stages) ----------
const LEVEL_STAGES := [
	{"id": "fabrica_day", "base": "fabrica", "variant": "day", "sky": 0, "name": "Inside the Fabrica", "sub": "Morning Shift · Bale Opening Hall", "music": "loc_fabrica", "col": "2f80ed"},
	{"id": "outside_rain", "base": "outside", "variant": "rain", "sky": 2, "name": "Rainy Outside Yard", "sub": "Stormy Loading Bay · 8-Bale Trucks", "music": "loc_outside", "col": "38a169"},
	{"id": "port_sunset", "base": "port", "variant": "sunset", "sky": 1, "name": "Sunset Port Dock", "sub": "Golden Hour Container Terminal", "music": "loc_port", "col": "f97316"},
	{"id": "carding_hall", "base": "fabrica", "variant": "carding", "sky": 0, "name": "Carding & Blowroom Hall", "sub": "High-Speed Steel Carding Rollers", "music": "loc_fabrica_hi", "col": "0ea5e9"},
	{"id": "fionorte_night", "base": "fionorte", "variant": "night", "sky": 2, "name": "FioNorte Night Shift", "sub": "Floodlit Rival Mill Showdown", "music": "loc_fionorte", "col": "d83a2e"},
	{"id": "christmas_mill", "base": "outside", "variant": "christmas", "sky": 3, "name": "Winter Christmas Mill", "sub": "Snowy Yard · Holiday Yarn Rush", "music": "loc_outside", "col": "22c55e"},
	{"id": "spinning_hall", "base": "fabrica", "variant": "spinning", "sky": 1, "name": "Ring Spinning Hall", "sub": "Sunset Looms & Cone Shipping Line", "music": "loc_fabrica_hi", "col": "a855f7"},
	{"id": "port_night", "base": "port", "variant": "night", "sky": 2, "name": "Night Shift Rail Dock", "sub": "Midnight Export Cranes & Containers", "music": "loc_port", "col": "0099b8"},
]

static func stage_index_for_level(level: int) -> int:
	return ((maxi(1, level) - 1) / 2) % LEVEL_STAGES.size()

static func stage_for_level(level: int) -> Dictionary:
	return LEVEL_STAGES[stage_index_for_level(level)]

static func is_new_location_level(level: int) -> bool:
	return level > 1 and (level - 1) % 2 == 0
