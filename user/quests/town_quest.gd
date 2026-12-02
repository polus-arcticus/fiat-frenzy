## The guide of a tile with no story, for the town of the tile last landed on: meet its keeper, put up tents for the six it
## can't do without, mend the three stands that feed it and make what its levels ask for (the electronics bench's batteries),
## see people fed, then the way to grow rich: invest in a stand, give it
## what it takes to reach its next level, and invest again (Equity). One at a time, a short line each. What is done is read
## off the world and kept, a town at a time.
class_name TownQuest
extends RefCounted

const NEAR := 4.0   # metres from the keeper that count as having met them
const FED := 3      # sales to the town's own people that count as someone fed
## Who the town can't do without, in the order the guide brings them: the order a town grows in by itself (Workers).
const TENTS := ["bottle_depot", "first_aid", "runner", "water_stand", "bakery", "electronics_bench"]


## The id of the guide for the town of the tile `zone`.
static func id(zone: String) -> String:
	return "town:%s" % zone


## The quest (QuestShelf) for the town of the tile `zone` of `w`.
static func entry(w: World, zone: String) -> Dictionary:
	var objectives: Array = [{"key": "meet", "title": "Meet the keeper", "text": "This town is a tent city and its keeper. Walk over to them.",
		"at": "role tent", "done": ["grown | near tent %f" % NEAR], "note": "Press E at the tent city to see it."}]
	for role in TENTS:
		var row := Workers.row(role)
		objectives.append({"key": "tent_" + role, "title": "A tent for the %s" % str(row.title).to_lower(),
			"text": "E at the tent city: put up a tent (${price}) for a %s (%s).{short}" % [str(row.title).to_lower(), row.brings],
			"at": "role tent", "done": ["covered %s" % row.covers if row.get("covers", "") != "" else "who %s" % role], "note": "They are on their way to their tent."})
		if role == "water_stand":
			objectives.append(_mend(role, "water stand"))
		elif role == "bakery":
			objectives.append(_mend(role, "bakery"))
		elif role == "electronics_bench":
			objectives.append(_mend(role, "electronics bench"))
	objectives.append_array([
		{"key": "fed", "title": "Get someone fed", "text": "Wait for the town to buy %d times ({sold %d} so far). Anyone short of money can be sprayed some." % [FED, FED],
			"done": ["sold %d" % FED], "note": "Your money is going round the town."},
		{"key": "invest", "title": "Invest in the bakery", "text": "Scroll to INVEST, aim at the baker and click: $%d buys %d%% of every sale." % [Equity.most(1), Equity.percent(Equity.most_share(1))],
			"at": "role bakery", "done": ["stake bakery 0"], "note": "Part of every sale there is yours now."},
		{"key": "level", "title": "Grow the bakery", "text": "Spray the baker until the bakery grows.\n{step bakery}",
			"at": "role bakery", "done": ["level bakery 2"], "note": "It is worth ten times as much, so your share is a tenth of what it was."},
		{"key": "again", "title": "Invest again", "text": "Click INVEST on the baker again: ${room bakery} buys your share back up.",
			"at": "role bakery", "done": ["level bakery 2", "full bakery", "stake bakery 0"], "note": "Invest, spray, grow, invest again: that is the way up."},
		{"key": "loop", "title": "Grow the town", "text": "Upgrade the other stands and buy into them. The bins in every block are there to grow into.",
			"closing": true},
	])
	return {"title": "Getting a town going", "guide": true, "town": func(role: String) -> Drone: return _who(w, zone, role), "objectives": objectives}


# Mending `role`'s stand.
static func _mend(role: String, stand: String) -> Dictionary:
	return {"key": "fund_" + role, "title": "Mend the %s" % stand,
		"text": "GIFT mode: hold left click on the %s until the stand is mended." % str(Workers.row(role).title).to_lower(),
		"at": "role " + role, "done": ["working " + role], "note": "The %s is open." % stand}


# Who in the tile's town follows `role`: "tent" its tent city's keeper.
static func _who(w: World, zone: String, role: String) -> Drone:
	for m in w.zones.machines_in(zone):
		if m.residence != null:
			return w.drone(m.owner) if role == "tent" else w.lodging.resident(m, role)
	return null
