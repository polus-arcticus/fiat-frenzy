## The whole story so far, cut straight through: each step's condition is set by hand (nobody walks, hauls or waits) and the
## guide must move on, one step after another, from waking in chapter 1, through the crash with all the hero had, chapter 2,
## and the banker's letter. What each rule does on its own is the other tests'; this is that the steps join up.
extends TestCase

const T := QuestBook.TUTORIAL


# The story's town at `chapter`, with the hero and the chapter's guide, as StoryBoot sets them up.
func _story(chapter: int, packed := {}) -> Array:
	var sc := Fixtures.scenario()
	sc.chapter = chapter
	var w := sc.build()
	var hero := StoryChapters.hero(chapter) if packed.is_empty() else {"cash": packed.cash, "kit": packed.bag}
	w.add_player(sc.start, hero.cash, hero.kit)
	var who := func(role: String) -> Drone: return sc.cast.get(role)
	if sc.from_nothing():
		w.quests.book.words.merge(ChapterGettingBy.words(w))
		w.quests.book.add(T, ChapterGettingBy.entry(who))
	else:
		StoryChapters.unpack(w, packed)
		w.quests.book.add(T, QuestBook.tutorial(who, true))
	w.begin_play()
	return [sc, w]


# Step `key` was open, its condition is now so (`cut`), and it ticks.
func _step(w: World, key: String, cut: Callable) -> void:
	var was: Array = w.quests.open(T).map(func(o): return o.key)
	cut.call()
	w.quests.watch(w.player.pos)
	check(key in was and w.quests.done(T + "/" + key), "'%s' opens in its turn and ticks (open before: %s)" % [key, was])


func test_the_story_from_waking_to_the_letter_delivered() -> void:
	var one := _story(StoryChapters.GETTING_BY)
	var sc: Scenario = one[0]
	var w: World = one[1]
	var p := w.player
	var supply := func(kind: String): w.commerce.supplied[kind] = 10
	var buy := func(item: String):
		w.commerce.bought[item] = 1
		w.loadout.receive(item)
	_step(w, "water", supply.bind("water_stand"))
	_step(w, "tap", func(): w.foraging.drinks = 1)
	_step(w, "bread", supply.bind("bakery"))
	_step(w, "loaf", buy.bind("bread"))
	_step(w, "bottles", func(): w.foraging.banked = 25)
	_step(w, "scrap", supply.bind("thrift_stall"))
	_step(w, "coat", buy.bind("old_coat"))
	_step(w, "camp", supply.bind("scrap_camp"))
	_step(w, "board", buy.bind("old_skateboard"))
	_step(w, "bench", supply.bind("electronics_bench"))
	_step(w, "battery", buy.bind("battery"))
	_step(w, "compost", supply.bind("compost_toilet"))
	_step(w, ChapterHandoff.LAST, func(): p.pos = sc.cast.tent.pos)

	var two := _story(StoryChapters.SETTLING, StoryChapters.pack(w))
	sc = two[0]
	w = two[1]
	check(w.player.gear.count("old_coat") == 1 and w.player.gear.count("old_skateboard") == 1, "into chapter 2 in the same coat, on the same board")
	Crash.happen(w, sc)
	var stand := func(role: String) -> Machine: return w.machine_of(sc.cast.get(role))
	_step(w, "gun", func(): w.gun_owned = true)
	_step(w, "walk", func(): w.player.pos = sc.cast.tent.pos)
	_step(w, "tent", func(): Atom.grow(w, sc.market_city))
	_step(w, "lemonade", func(): stand.call("lemonade").working = true)
	_step(w, "bakery", func(): stand.call("bakery").working = true)
	_step(w, "eat", func(): stand.call("bakery").sold_total = 3)
	_step(w, "invest", func(): stand.call("bakery").equity.buy(20.0, 1, w.ledger.local))
	_step(w, "income", func(): w.ledger.stake_income = 2.0)

	var bankers := w.quests.guests()
	_step(w, "bankers", func():
		for m in w.zones.machines_in(bankers[0].zone):
			m.working = true
		for b in bankers:
			b.bars.hunger = 0.2
		w.tick(0.1)
		for b in bankers:
			b.bars.hunger = 0.9
		w.tick(0.1))
	var q := w.quests
	check(q.state.get(QuestBook.LETTER, "") == "offered" and q.accept(QuestBook.LETTER), "the bankers have a letter, and it is taken")
	q.set_flag("rode_tram")
	w.sage.tell(Stories.FIRST)
	check(q.happened("farewell sage"), "the tram breaks down, and a farewell mends it")
	q.set_flag("rode_on")
	check(q.hear("doorman"), "the gate lets the hero through")
	q.set_flag("rode_shuttle")
	check(q.hear("receptionist") and q.state[QuestBook.LETTER] == "done", "the letter is delivered")
