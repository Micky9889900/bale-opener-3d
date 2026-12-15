class_name PlayGames
extends RefCounted
## Clean hook for Google Play Games Services leaderboards.
## No Play Games plugin is bundled yet, so available() is false and the game shows
## its local leaderboard. To enable: add the "Godot Play Game Services" Android plugin,
## create the leaderboard in Play Console and paste its ID below.

const LEADERBOARD_TOTAL := ""   # e.g. "CgkI...EAIQAQ" from Play Console
const SINGLETON := "GodotPlayGameServices"

static func available() -> bool:
	return LEADERBOARD_TOTAL != "" and Engine.has_singleton(SINGLETON)

static func submit_score(score: int) -> void:
	if not available():
		return
	var s := Engine.get_singleton(SINGLETON)
	if s and s.has_method("submitScore"):
		s.call("submitScore", LEADERBOARD_TOTAL, score)

static func show_leaderboard() -> void:
	if not available():
		return
	var s := Engine.get_singleton(SINGLETON)
	if s and s.has_method("showLeaderboard"):
		s.call("showLeaderboard", LEADERBOARD_TOTAL)
