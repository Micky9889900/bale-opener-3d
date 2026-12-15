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
	{"id": "carry2", "name": "Double Forks", "desc": "Carry a 2-bale stack at once", "base": 2500, "max": 1},
	{"id": "tower_speed", "name": "Tower Power", "desc": "+10% take-off speed", "base": 150, "max": 15},
	{"id": "slots", "name": "Extra Slot", "desc": "+1 bale slot on the line", "base": 900, "max": 2},
	{"id": "truck", "name": "Bigger Truck", "desc": "+2 bales per truck load", "base": 400, "max": 3},
	{"id": "quota_bonus", "name": "Quality Bonus", "desc": "+5% fibre counted", "base": 200, "max": 10},
	{"id": "coin_bonus", "name": "Better Prices", "desc": "+10% coins per kg", "base": 180, "max": 12},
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
	return {
		"level": L,
		"name": nm,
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
	{"label": "50", "coins": 50, "col": "4cd964"},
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
	{"coins": 200}, {"gems": 5}, {"coins": 500}, {"gems": 10}, {"coins": 1000}, {"gems": 20}, {"gems": 40, "skin": "gold"},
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
	{"id": "classic", "name": "Classic", "body": "f8b814", "accent": "2d3138", "cost": {}},
	{"id": "fire", "name": "Fire Red", "body": "e8392c", "accent": "2a2a2a", "cost": {"gems": 20}},
	{"id": "ocean", "name": "Ocean Blue", "body": "2f7be0", "accent": "f3f3f3", "cost": {"gems": 20}},
	{"id": "lime", "name": "Neon Lime", "body": "8de022", "accent": "1d1d1d", "cost": {"ads": 2}},
	{"id": "candy", "name": "Candy Pink", "body": "ff6fb5", "accent": "ffffff", "cost": {"level": 12}},
	{"id": "carbon", "name": "Carbon", "body": "33363d", "accent": "ff7a1a", "cost": {"ads": 3}},
	{"id": "mint", "name": "Mint", "body": "3fd6b0", "accent": "17463b", "cost": {"gems": 35}},
	{"id": "gold", "name": "Golden", "body": "ffcc33", "accent": "b07a10", "cost": {"gems": 80}, "metal": true},
]
const OUTFITS := [
	{"id": "orange", "name": "Safety Orange", "vest": "ff7a1a", "hat": "ffd21a", "cost": {}},
	{"id": "lime", "name": "Hi-Vis Lime", "vest": "b6f02a", "hat": "ffffff", "cost": {"gems": 10}},
	{"id": "blue", "name": "Mill Blue", "vest": "2f6fd6", "hat": "f6c21c", "cost": {"ads": 1}},
	{"id": "red", "name": "Supervisor", "vest": "d83a2e", "hat": "ffffff", "cost": {"level": 8}},
	{"id": "purple", "name": "Night Crew", "vest": "7d4cff", "hat": "2a2a2a", "cost": {"gems": 25}},
]
const THEMES := [
	{"id": "sunny", "name": "Sunny Day", "sky": 0, "cost": {}},
	{"id": "sunset", "name": "Golden Sunset", "sky": 1, "cost": {"level": 6}},
	{"id": "night", "name": "Night Shift", "sky": 2, "cost": {"gems": 30}},
	{"id": "winter", "name": "Winter Mill", "sky": 3, "cost": {"ads": 2}},
	{"id": "sakura", "name": "Sakura Spring", "sky": 4, "cost": {"gems": 45}},
]

static func find_item(list: Array, id: String) -> Dictionary:
	for it in list:
		if it["id"] == id:
			return it
	return list[0]
