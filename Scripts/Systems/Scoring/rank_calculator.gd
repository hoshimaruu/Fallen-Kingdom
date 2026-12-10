extends RefCounted

static func grade(score: int) -> Dictionary:
	if score >= 9500:
		return {"rank": "S", "title": "Legends of the Kingdom"}
	if score >= 8500:
		return {"rank": "A", "title": "Guardians of the Realm"}
	if score >= 7000:
		return {"rank": "B", "title": "Valiant Heroes"}
	if score >= 5500:
		return {"rank": "C", "title": "Kingdom Survivors"}
	return {"rank": "D", "title": "Wandering Souls"}

static func titles(players: Dictionary) -> Dictionary:
	var result: Dictionary = {1: [], 2: []}
	var categories: Dictionary = {
		"damage_blocked": "The Unbreakable",
		"enemies_eliminated": "The Executioner",
		"effective_healing": "The Lifekeeper",
		"damage_dealt": "The Destroyer",
		"successful_hits": "The Relentless"
	}
	for key in categories:
		var high: int = maxi(int(players[1][key]), int(players[2][key]))
		if high <= 0:
			continue
		for id in [1, 2]:
			if int(players[id][key]) == high:
				result[id].append(categories[key])
	for id in [1, 2]:
		if int(players[id]["deaths"]) == 0 and int(players[id]["skills_used"]) > 0:
			result[id].append("The Untouched")
	return result
