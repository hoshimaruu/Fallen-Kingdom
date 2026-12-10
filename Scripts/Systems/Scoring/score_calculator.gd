extends RefCounted
## Provisional balance constants. All categories are capped; clear points are unique.
const MAX_SCORE: int = 10000
const TARGET_SUPPORT_HP: float = 450.0
const FULL_TIME_SECONDS: float = 1800.0
const ZERO_TIME_SECONDS: float = 5400.0

static func calculate(stats: Dictionary) -> Dictionary:
	var stages: int = mini(9, int(stats["stages"]))
	var bosses: int = mini(4, int(stats["bosses"]))
	var progress: float = float(stages) / 9.0
	var p: Dictionary = stats["team"]
	var dealt: float = float(p["damage_dealt"])
	var received: float = float(p["damage_received"])
	var blocked: float = float(p["damage_blocked"])
	var healing: float = float(p["effective_healing"])
	var deaths: int = int(p["deaths"])
	var wipes: int = int(stats["team_wipes"])
	var survival: float = clampf(1.0 - 0.035 * deaths - 0.12 * wipes, 0.0, 1.0)
	var efficiency: float = clampf(1.0 - received / maxf(dealt, 1.0), 0.0, 1.0) if dealt > 0.0 else 0.0
	# Safe play is also useful teamwork: no need to take damage just to heal it.
	var support: float = clampf((healing + blocked) / TARGET_SUPPORT_HP, 0.0, 1.0)
	var teamwork: float = 0.5 * survival + 0.5 * maxf(support, efficiency)
	# During a run this is a provisional estimate, not a final grade.
	var seconds: float = float(stats["active_seconds"])
	var time_factor: float = clampf((ZERO_TIME_SECONDS - seconds) / (ZERO_TIME_SECONDS - FULL_TIME_SECONDS), 0.0, 1.0)
	var breakdown: Dictionary = {
		"stage_completion": roundi(2500.0 * progress),
		"bosses_defeated": 500 * bosses,
		"team_survival": roundi(2000.0 * progress * survival),
		"combat_efficiency": roundi(1500.0 * progress * efficiency),
		"teamwork_support": roundi(1000.0 * progress * teamwork),
		"completion_time": roundi(1000.0 * progress * time_factor)
	}
	var total: int = 0
	for points in breakdown.values():
		total += int(points)
	return {"total": clampi(total, 0, MAX_SCORE), "max_score": MAX_SCORE, "breakdown": breakdown}
