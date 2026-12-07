## Sim tests: the quest system and the letter for the bank.
extends TestCase


## A town with the three stands (the bike shop too), and a banker. The stands start wrecked.
func _town() -> Array:
	var w := World.new()
	QuestBook.shelve(w)
	var stands: Array = []
	for kind in ["bakery", "water_stand", "tent"]:
		stands.append(w.add_vendor(kind, Vector2(stands.size() * 5, 0), 0.0, false, false))
	w.add_vendor("bike_shop", Vector2(40, 0), 0.0, true, true)
	var banker := w.add_person(Vector2(0, 10), 5.0)
	banker.look = "banker"
	banker.label = "Banker"
	w.add_player(Vector2(0, 20))
	return [w, stands, banker]


func test_the_letter_is_offered_once_the_stands_run_and_the_bankers_are_fed() -> void:
	var t := _town()
	var w: World = t[0]
	var banker: Drone = t[2]
	w.tick(1.0)
	check(not w.quests.state.has(QuestBook.LETTER) and w.quests.objective().is_empty(), "nothing at the start")
	for d in t[1]:
		w.machine_of(d).working = true
	banker.bars.hunger = 0.3
	w.tick(1.0)
	check(not w.quests.state.has(QuestBook.LETTER), "stands running but a hungry banker: not yet")
	banker.bars.hunger = 0.9
	w.tick(1.0)
	check(w.quests.fed_count() == 1, "a meal after being hungry counts him as fed")
	check(w.quests.state.get(QuestBook.LETTER, "") == "offered" and w.quests.giver == banker, "all running and a banker who has had a meal: he has a favour to ask")
	check(w.quests.objective().text.contains("click any of them") and w.quests.objective().at == banker.pos, "and the objective sends you to him")
	check(w.events.any(func(e): return e.contains("want a word")), "with a note in the feed")
	check(banker.profession == "Banker with a letter", "he is labelled")


func test_a_stand_still_wrecked_holds_the_letter_back() -> void:
	var t := _town()
	var w: World = t[0]
	for d in t[1]:
		w.machine_of(d).working = true
	w.machine_of(t[1][2]).working = false
	w.tick(1.0)
	check(not w.quests.state.has(QuestBook.LETTER), "one wrecked stand is enough to wait")
	var empty := World.new()
	QuestBook.shelve(empty)
	empty.add_vendor("bike_shop", Vector2.ZERO, 0.0, true, true)
	empty.add_player(Vector2.ZERO)
	empty.tick(1.0)
	check(not empty.quests.state.has(QuestBook.LETTER), "and with no bankers at all there is nobody to ask")


func test_accepting_gives_the_letter_and_the_objectives_go_in_order() -> void:
	var t := _town()
	var w: World = t[0]
	for d in t[1]:
		w.machine_of(d).working = true
	(t[2] as Drone).bars.hunger = 0.2
	w.tick(1.0)
	(t[2] as Drone).bars.hunger = 0.9
	w.tick(1.0)
	check(not w.quests.accept("nonsense") and w.quests.active() == "", "only a quest on offer can be accepted")
	check(w.quests.accept(QuestBook.LETTER) and w.quests.active() == QuestBook.LETTER, "accepting makes it the active one")
	check(w.player.carry.count("letter") == 1 and not Catalog.is_consumable("letter"), "you are handed the letter, and it is not something to eat")
	check(not w.quests.accept(QuestBook.LETTER), "and you can't accept it twice")
	var tram := w.transit.add(Scenario.TRAM_QUEST, "tram", Vector2(-16, 0), 0.0)
	check(w.quests.objective().text.contains("tram 11") and w.quests.objective().at == Vector2(-16, 0), "first, the tram: the beacon is at its stop")
	w.quests.set_flag("rode_tram")
	var sage := w.cast.add_sage(w,Vector2(500, 0))
	check(w.quests.objective().text.contains("broken down") and w.quests.objective().at == sage.pos, "then it breaks down, and someone is watching")
	w.sage.tell(Stories.FIRST)
	check(w.quests.objective().text.contains("farewell") and w.quests.objective().at == sage.pos, "once you have met him, he is the next stop: say farewell when you are ready")
	check(not w.quests.done("repaired"), "the tram is still broken")
	tram.pos = Vector2(300, 0)  # (it got this far)
	check(w.quests.happened("farewell sage") and w.quests.done("repaired") and not w.quests.happened("farewell sage"), "saying farewell mends it, once")
	check(w.quests.objective().text.contains("mended and waiting") and w.quests.objective().at == Vector2(300, 0), "and the tram, waiting where it stopped, is where to go")
	w.quests.set_flag("rode_on")
	check(w.quests.objective().text.contains("European Central Bank") and w.quests.objective().at == null, "then on to the bank (no doorman in this town to point at)")
	var door := w.cast.add_doorman(w,Vector2(2500, 0))
	check(w.quests.objective().text.contains("security gate") and w.quests.objective().at == door.pos, "the doorman at the gate is who to see first")
	check(w.quests.hear("doorman") and not w.quests.hear("doorman"), "he lets you through, once")
	var cart := w.transit.add("shuttle", "cart", Vector2(2510, 20), 0.0)
	check(w.quests.objective().text.contains("shuttle") and w.quests.objective().at == cart.pos, "then the shuttle inside the gate")
	w.quests.set_flag("rode_shuttle")
	var desk := w.cast.add_receptionist(w,Vector2(2600, 100))
	check(w.quests.objective().text.contains("receptionist") and w.quests.objective().at == desk.pos, "and the receptionist at the door")


func test_the_letter_is_handed_to_the_receptionist_after_the_gate_and_the_quest_is_done() -> void:
	var t := _town()
	var w: World = t[0]
	for d in t[1]:
		w.machine_of(d).working = true
	(t[2] as Drone).bars.hunger = 0.2
	w.tick(1.0)
	(t[2] as Drone).bars.hunger = 0.9
	w.tick(1.0)
	var door := w.cast.add_doorman(w,Vector2(2500, 0))
	var desk := w.cast.add_receptionist(w,Vector2(2600, 100))
	check(w.quests.talk_rule("receptionist").is_empty() and not w.quests.hear("receptionist"), "with no letter there is nothing to hand over")
	w.quests.accept(QuestBook.LETTER)
	w.quests.set_flag("rode_tram")
	w.sage.tell(Stories.FIRST)
	w.quests.set_flag("repaired")
	w.quests.set_flag("rode_on")
	check(w.quests.objective().at == door.pos and _takes(w, "doorman") and not _takes(w, "receptionist"), "the last leg starts at the gate: the doorman first, not the desk")
	check(not w.quests.hear("receptionist"), "the letter cannot be handed over before the gate")
	check(w.quests.hear("doorman") and _takes(w, "receptionist") and w.quests.objective().text.contains("shuttle"), "through the gate, the way on is the shuttle (and the desk will take the letter, shuttle or not)")
	check(w.quests.hear("receptionist"), "handing it over works")
	check(w.player.carry.count("letter") == 0 and w.quests.state[QuestBook.LETTER] == "done" and w.quests.active() == "", "the letter leaves the bag and the quest is done")
	check(w.quests.objective().is_empty() and not w.quests.hear("receptionist"), "nothing more to do, and it can't be done twice")
	check(door.needless and door.aloof and door.kind == "clerk" and desk.needless and desk.aloof, "the doorman and the receptionist stay at their posts")


## The log shows what is done and the step in hand, never what comes after.
func test_the_journal_shows_how_far_a_quest_has_got() -> void:
	var t := _town()
	var w: World = t[0]
	check(w.quests.journal().is_empty(), "empty before there is anything to know")
	for d in t[1]:
		w.machine_of(d).working = true
	(t[2] as Drone).bars.hunger = 0.2
	w.tick(1.0)
	(t[2] as Drone).bars.hunger = 0.9
	w.tick(1.0)
	var offered: Dictionary = w.quests.journal()[0]
	check(offered.status == "offered" and offered.steps.size() == 1 and not offered.steps[0].done, "an offer is listed, with where to go")
	w.quests.accept(QuestBook.LETTER)
	w.quests.set_flag("rode_tram")
	var going: Dictionary = w.quests.journal()[0]
	check(going.status == "active" and going.steps.map(func(s): return s.done) == [true, false], "taken on, it shows the step done and the next one, no further")
	w.quests.finish(QuestBook.LETTER)
	var over: Dictionary = w.quests.journal()[0]
	check(over.status == "done" and over.steps.size() == QuestBook.BOOK[QuestBook.LETTER].objectives.size() and over.steps.all(func(s): return s.done), "finished, every step is ticked")


## Would hearing `who` out do something now?
func _takes(w: World, who: String) -> bool:
	return w.quests.talk_rule(who).has("do")


## Every condition, effect and key the quests name is one the rules know: a typing mistake in a quest fails here, not in play.
## (The story's book, its tutorial and a tile town's guide.)
func test_the_book_is_sound() -> void:
	var w := World.new()
	QuestBook.shelve(w)
	var shelf := w.quests.book
	shelf.add(QuestBook.TUTORIAL, QuestBook.tutorial(func(_role): return null, true))
	shelf.add(TownQuest.id("here"), TownQuest.entry(w, "here"))
	var conditions := ["offered", "active", "finished", "known", "done", "has", "zone", "running", "fed", "gun", "income", "who", "near", "grown",
		"covered", "arrived", "working", "stake", "level", "full", "sold"] + shelf.words.keys()
	var effects := ["accept", "finish", "set", "take", "give", "news", "open"]
	var asked: Array = []
	var done: Array = []
	var flags: Array = QuestBook.DERIVED.keys()
	var missing: Array = []
	for id in shelf.ids():
		var q := shelf.quest(id)
		asked.append_array(q.get("offer", {}).get("when", []))
		asked.append_array(q.get("next", {}).get("when", []))
		asked.append_array(q.get("smoke", {}).get("when", []))
		for when in q.get("chapters", {}).values():
			asked.append_array(when)
		done.append_array(q.get("on_accept", []))
		for part in ["talks", "rides", "watch", "on"]:
			for row in q.get(part, []):
				asked.append_array(row.get("when", []))
				done.append_array(row.get("do", []))
				if row.has("flag"):
					flags.append(row.flag)
		for row in q.get("talks", []):
			if not shelf.speakers.has(row.who) or not q.has(row.get("read", row.get("say", ""))):
				missing.append("%s: %s" % [id, row])
	for effect in done:
		if effect.begins_with("set "):
			flags.append(effect.trim_prefix("set "))
	var places := ["cast", "home", "vehicle", "role", "player", "needy", "unfed", ""]
	for id in shelf.ids():
		var keys: Array = shelf.quest(id).objectives.map(func(o): return o.key)
		for o in shelf.quest(id).objectives:
			if not o.has("done") and not o.get("closing", false) and not o.key in flags:
				missing.append("%s: nothing sets %s" % [id, o.key])
			if not o.get("after", []).all(func(k): return k in keys):
				missing.append("%s: %s waits for what isn't there" % [id, o.key])
			if not str(o.get("at", "")).get_slice(" ", 0) in places:
				missing.append("%s: %s points nowhere known" % [id, o.key])
			if shelf.quest(id).get("guide", false) and not o.has("title"):
				missing.append("%s: %s has no title" % [id, o.key])
			asked.append_array(o.get("ready", []))
			asked.append_array(o.get("done", []))
			if o.text is Array:
				for t in o.text:
					asked.append_array(t.get("when", []))
	var words: Array = []
	for c in asked:
		words.append_array(Array(c.split(" | ")))
	var odd := words.filter(func(c): return not c.trim_prefix("!").get_slice(" ", 0) in conditions)
	odd.append_array(done.filter(func(e): return not e.get_slice(" ", 0) in effects))
	check(odd.is_empty(), "every condition and effect is a known one %s" % str(odd))
	check(missing.is_empty(), "every talk has a speaker and its lines, and every objective something that meets it %s" % str(missing))


## A quest is its entry in the book and nothing else: one made up here is offered, talked through and finished.
func test_a_new_quest_is_only_data() -> void:
	var w := World.new()
	QuestBook.shelve(w)
	w.quests.book.add("errand", {"title": "An errand",
		"offer": {"when": ["running banker"], "giver": "banker", "titled": "Banker with an errand", "news": "An errand.", "objective": "See a banker."},
		"on_accept": ["give grain"],
		"objectives": [{"key": "fetched", "text": "Take the grain to the desk.", "at": "cast receptionist"}],
		"talks": [
			{"who": "banker", "when": ["offered errand"], "read": "ask", "do": ["accept errand"]},
			{"who": "receptionist", "when": ["active errand", "has grain"], "read": "thanks", "do": ["take grain", "set fetched", "finish errand"]},
		],
		"ask": ["Grain, please."], "thanks": ["Thank you."]})
	var banker := w.add_person(Vector2(0, 10), 5.0)
	banker.look = "banker"
	w.add_player(Vector2.ZERO)
	var desk := w.cast.add_receptionist(w, Vector2(50, 0))
	w.tick(1.0)
	check(w.quests.state.get("errand", "") == "offered" and w.quests.objective().text == "See a banker.", "offered when its conditions hold")
	check(w.quests.speaker_of(banker) == "banker" and w.quests.hear("banker") and w.player.carry.count("grain") == 1, "heard out, it is accepted and its goods handed over")
	check(w.quests.objective().at == desk.pos and w.quests.speaker_of(desk) == "receptionist", "its objective points where it says")
	check(w.quests.hear("receptionist") and w.quests.state.errand == "done" and w.player.carry.count("grain") == 0, "and it is finished, with no rule written for it")
