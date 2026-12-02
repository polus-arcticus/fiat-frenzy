## Sim tests: the tutorial follows the town as it grows (a tent at a time, whoever the hero chooses: Workers), its objectives
## open together where nothing is in the way, people who need help glow, and any banker gives the letter.
extends TestCase

const T := QuestBook.TUTORIAL


## An atom as found (its tent city and keeper), three bankers, and the player, with the story's quests. Returns [world, cast
## (a Callable: who is who now, as Scenario.cast is), bankers, tent city].
func _town() -> Array:
	var w := World.new()
	QuestBook.shelve(w)
	var city := Atom.seed(w, Zones.HOME, Vector2.ZERO)
	var bankers: Array[Drone] = []
	for i in 3:
		var b := w.add_person(Vector2(40 + i * 3, 0), 5.0)
		b.look = "banker"
		b.label = "Banker"
		bankers.append(b)
	w.add_player(Vector2(0, 20))
	return [w, func() -> Dictionary: return _roles(w, city), bankers, city]


## Who is who in `city`, by the story's names for them (Scenario.WORKER_CAST).
static func _roles(w: World, city: Machine) -> Dictionary:
	var out := {"tent": w.drone(city.owner)}
	for d in w.lodging.housed(city):
		var role := w.lodging.role_of(d)
		if Scenario.WORKER_CAST.has(role) and role != "runner":
			out[Scenario.WORKER_CAST[role]] = d
	return out


# Adds the tutorial to `w`, its roles read off `cast`, with no gun to pick up.
func _teach(w: World, cast: Callable) -> void:
	w.quests.book.add(T, QuestBook.tutorial(func(role: String) -> Drone: return cast.call().get(role), false))


func _open(w: World) -> Array:
	return w.quests.open(T).map(func(o): return o.key)


func test_the_goals_follow_the_town_as_it_grows() -> void:
	var t := _town()
	var w: World = t[0]
	var cast: Callable = t[1]
	var city: Machine = t[3]
	_teach(w, cast)
	check(_open(w) == ["walk"], "at first there is one objective: meet the tent keeper")
	w.quests.watch(w.player.pos)
	check(w.quests.finished(T) == 0, "and nothing is done yet")
	w.player.pos = city.pos + Vector2(2, 2)
	w.quests.watch(w.player.pos)
	var ids := _open(w)
	check(ids.has("tent") and ids.has("bankers") and not ids.has("lemonade") and not ids.has("bakery"), "walking up opens putting up tents and the bankers; no stand to fund yet: %s" % str(ids))
	var text: String = w.quests.objective().text
	check(text.contains("choosing who comes") and text.contains("recycling attendant"), "and the tent objective says the hero chooses, and suggests one: %s" % text)
	Atom.grow(w, city, 4)  # (the depot, the medic, a runner, the lemonade seller)
	w.quests.watch(w.player.pos)
	ids = _open(w)
	check(ids.has("lemonade") and not ids.has("bakery") and ids.has("tent"), "the lemonade seller has come: funding them opens, and the tents go on (%s)" % str(ids))
	text = w.quests.objective().text
	check(text.contains("without food") and text.contains("baker"), "the town still can't do without food: the baker is suggested")
	Atom.grow(w, city, 1)
	w.quests.watch(w.player.pos)
	ids = _open(w)
	check(not ids.has("tent") and ids.has("bakery") and ids.has("lemonade"), "with a runner, drink and food, the tents are done, and the stands can be funded in any order (%s)" % str(ids))
	var news := w.quests.take_news()
	check(news.size() == 1 and news[0].contains("can't do without") and w.quests.take_news().is_empty(), "what the player did is put in words once: %s" % str(news))
	check(not ids.has("eat") and not ids.has("income"), "what depends on the stands waits")
	w.machine_of(cast.call().bakery).working = true
	w.machine_of(cast.call().lemonade).working = true
	w.quests.watch(w.player.pos)
	ids = _open(w)
	check(ids.has("eat") and ids.has("invest"), "with the bakery and the lemonade stand open, feeding people and investing open up")
	check(not ids.has("loop"), "the last objective waits for all the rest")
	var log: Dictionary = w.quests.journal().back()
	check(log.guide and log.status == "active" and log.steps.filter(func(s): return s.done).size() == w.quests.finished(T) and log.steps.filter(func(s): return not s.done).size() == ids.size(), "the quest log has the objectives done and those open (%d steps)" % log.steps.size())


func test_the_beacon_points_at_the_nearest_open_goal() -> void:
	var t := _town()
	var w: World = t[0]
	Atom.grow(w, t[3])
	var cast: Dictionary = t[1].call()
	_teach(w, func() -> Dictionary: return cast)
	w.player.pos = (cast.tent as Drone).pos
	w.quests.watch(w.player.pos)
	w.player.pos = (w.machine_of(cast.lemonade) as Machine).pos + Vector2(1, 1)
	w.quests.watch(w.player.pos)
	check(w.quests.objective().at != null, "there is a beacon")
	var m: Vector2 = w.quests.objective().at
	for id in ["bakery", "lemonade"]:
		var d: Drone = cast[id]
		check(m.distance_to(w.player.pos) <= d.pos.distance_to(w.player.pos) + 0.01, "it points at something at least as near as the %s" % id)


func test_people_who_need_help_glow_until_they_have_it() -> void:
	var t := _town()
	var w: World = t[0]
	Atom.grow(w, t[3])
	var cast: Dictionary = t[1].call()
	var bankers: Array = t[2]
	var owner := w.add_vendor("bike_shop", Vector2(60, 0), 0.0, true, true)
	w.attention.step()
	check((cast.bakery as Drone).aura and (cast.lemonade as Drone).aura, "vendors with wrecked stands glow")
	check(not owner.aura, "the rich bike shop owner does not")
	check(bankers.all(func(b): return b.aura), "and the bankers who have not yet had a meal")
	w.machine_of(cast.bakery).working = true
	(bankers[0] as Drone).bars.hunger = 0.2
	w.tick(1.0)
	(bankers[0] as Drone).bars.hunger = 0.9
	w.tick(1.0)
	check(not (cast.bakery as Drone).aura, "once the stand runs, the glow goes out")
	check(not (bankers[0] as Drone).aura and (bankers[1] as Drone).aura, "and a banker who has eaten stops glowing, the others do not")
	check(w.events.any(func(e): return e.contains("proper meal (1 of 3 bankers")), "with a line in the feed saying so")


func test_any_banker_can_give_the_letter() -> void:
	var t := _town()
	var w: World = t[0]
	Atom.grow(w, t[3])
	var cast: Dictionary = t[1].call()
	var bankers: Array = t[2]
	for m in w.zones.machines_in(Zones.HOME):  # (every stand running)
		m.working = true
	for b in bankers:
		(b as Drone).bars.hunger = 0.2
	w.tick(1.0)
	for b in bankers:
		(b as Drone).bars.hunger = 0.9
	w.tick(1.0)
	check(w.quests.state.get(QuestBook.LETTER, "") == "offered", "all the bankers are fed: the letter is on offer")
	check(bankers.all(func(b): return w.quests.is_guest(b) and (b as Drone).profession == "Banker with a letter"), "and all of them say so, not just one")
	w.player.pos = (bankers[2] as Drone).pos + Vector2(0, 2)
	check(w.quests.objective().at == (bankers[2] as Drone).pos, "the beacon points at the nearest one, wherever you are")
	check(not w.quests.is_guest(cast.bakery) and not w.quests.is_guest(null), "a vendor is not a banker")


func test_the_tutorial_does_not_send_you_for_the_bike() -> void:
	var town := _town()
	var w: World = town[0]
	Atom.grow(w, town[3])
	var cast: Dictionary = town[1].call()
	cast["bike_shop"] = w.add_vendor("bike_shop", Vector2(-20, 0), 500.0, true, true)
	_teach(w, func() -> Dictionary: return cast)
	var mentions := 0
	for o in w.quests.book.quest(T).objectives:
		var lines: Array = o.text.map(func(t): return t.text) if o.text is Array else [o.text]
		for line in lines:
			var said: String = w.quests.fill(T, line).to_lower()
			if said.contains("bicycle") or said.contains("bike"):
				mentions += 1
	check(mentions == 0, "no tutorial step mentions the bicycle: it is too dear to be a goal yet")


func test_what_is_done_stays_done_in_a_save() -> void:
	var t := _town()
	var w: World = t[0]
	var city: Machine = t[3]
	_teach(w, t[1])
	w.player.pos = city.pos + Vector2(2, 2)
	w.quests.watch(w.player.pos)
	var data: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var again := _town()
	var w2: World = again[0]
	_teach(w2, again[1])
	Snapshot.new(w2).apply(data)
	w2.quests.watch(city.pos + Vector2(500, 0))
	check(w2.quests.finished(T) == 1 and not _open(w2).has("walk"), "the keeper met once is met, wherever the save is loaded from")
