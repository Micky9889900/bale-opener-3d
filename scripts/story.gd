class_name Story
extends RefCounted
# Story flow helpers: which scene plays before / after a shift, and where Rui sabotages.

static func scene_id(kind: String, lv: int) -> String:
	var k := "%s_%d" % [kind, lv]
	return k if StoryData.SCENES.has(k) else ""

static func act_of(lv: int) -> int:
	if lv <= 10:
		return 1
	if lv <= 25:
		return 2
	if lv <= 40:
		return 3
	return 4

static func rui_active(lv: int) -> bool:
	return lv >= 11 and not (lv >= 41 and lv <= 44)

static func sabotage_count(lv: int, boss: bool) -> int:
	if not rui_active(lv):
		return 0
	var n := 1 + (lv - 11) / 10 if lv <= 40 else 2
	if boss:
		n += 1
	return mini(n, 4)

static func sabotage_pool(lv: int) -> Array:
	var p: Array = ["pallet"]
	if lv >= 13:
		p.append("jam")
	if lv >= 15:
		p.append("wrong")
	if lv >= 18:
		p.append("steal")
	return p

static func plan(lv: int, boss: bool, shift_time: float) -> Array:
	# returns [{t, type}] sorted by time
	var n := sabotage_count(lv, boss)
	var out: Array = []
	if n <= 0:
		return out
	var pool := sabotage_pool(lv)
	var span := maxf(40.0, shift_time - 50.0)
	for i in n:
		var t := 18.0 + span * (float(i) + randf_range(0.15, 0.85)) / float(n)
		var ty: String = pool[(i + randi() % pool.size()) % pool.size()]
		if i == 0 and lv <= 12:
			ty = "pallet"
		out.append({"t": t, "type": ty})
	return out

static func trick_name(ty: String) -> String:
	match ty:
		"pallet":
			return "block your lane with a pallet"
		"jam":
			return "jam the bale opener"
		"wrong":
			return "swap in a bale of bad cotton"
		"steal":
			return "steal bales from your stock"
	return "cause trouble"
