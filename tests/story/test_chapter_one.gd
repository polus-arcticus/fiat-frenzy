## Sim tests: chapter 1, Getting by (Scenario.chapter): the hero begins from nothing up Kaiserstraße, the town has its workers but no cart
## runner, every vendor mends their own stand, a fire stands every so often on the walk to the square, and the guide opens at its
## first step.
extends TestCase


func _chapter_one() -> Array:
	var sc := Fixtures.full_story()
	sc.chapter = StoryChapters.GETTING_BY
	var w := sc.build()
	w.add_player(sc.start, 0.0, ChapterGettingBy.KIT)
	w.quests.book.words.merge(ChapterGettingBy.words(w))
	w.quests.book.add(QuestBook.TUTORIAL, ChapterGettingBy.entry(func(role: String) -> Drone: return sc.cast.get(role)))
	return [sc, w]


func test_chapter_one_begins_from_nothing_with_no_runner() -> void:
	var pair := _chapter_one()
	var sc: Scenario = pair[0]
	var w: World = pair[1]
	check(w.ledger.player_cash == 0.0 and not w.gun_owned, "the hero has no money and no gun")
	check(w.player.carry.count("bread") == 1 and w.player.carry.count("bottled_water") == 1, "a heel of bread and a bottle of water")
	check(w.drones.filter(func(d): return d.runner != null).is_empty(), "no cart runner: the hero is the hauler")
	check(not w.lodging.housed(sc.market_city).is_empty(), "the tent city has its workers")
	check(sc.start.distance_to(sc.market_city.pos) > 150.0, "the hero wakes a good way up the road from the square")
	check(Fixtures.accounted(w), "the money is all accounted for")


func test_the_vendors_mend_their_own_stands_and_the_walk_is_warm() -> void:
	var pair := _chapter_one()
	var sc: Scenario = pair[0]
	var w: World = pair[1]
	for t in 1200:
		w.tick(0.1)
	for d in w.lodging.housed(sc.market_city):
		var m := w.machine_of(d)
		if m != null and m != sc.market_city:
			check(m.working, "the %s is mended" % m.kind)
	var worst := 0.0
	for p in sc.roads.route(sc.start, sc.market_city.pos):
		var near := 1e9
		for f in sc.route_fires:
			near = minf(near, f.pos.distance_to(p))
		worst = maxf(worst, near)
	check(worst < 80.0, "no point of the walk to the square is 80 m from a fire (%.0f)" % worst)
	check(w.quests.open(QuestBook.TUTORIAL).map(func(o): return o.key) == ["water"], "the guide opens at its first step only: water for the seller")


func test_a_new_story_world_begins_at_chapter_one_and_an_old_one_at_the_crash() -> void:
	var fresh := WorldStore.fresh("", true, [], "user://test_chapters")
	check(fresh.chapter == StoryChapters.FIRST and WorldStore.spec(fresh) == {"kind": "story", "chapter": 1}, "Begin story starts at chapter 1")
	var old := {"id": "x", "name": "Old", "story": true, "tiles": []}
	check(WorldStore.spec(old).chapter == StoryChapters.SETTLING, "a story world with no chapter recorded begins where it always did: at the crash")
	check(Scenario.new(Fixtures.story_tiles()).chapter == StoryChapters.SETTLING, "and a scenario made with no word of it is the crash's")
	check(not StoryChapters.from_nothing(StoryChapters.SETTLING) and StoryChapters.hero(StoryChapters.GETTING_BY).cash == 0.0, "only chapter 1 has the hero from nothing")


func test_the_first_block_has_a_water_stall_and_a_tap_and_hauling_to_it_pays() -> void:
	var pair := _chapter_one()
	var sc: Scenario = pair[0]
	var w: World = pair[1]
	var seller: Drone = sc.cast.get("lemonade")
	check(seller != null, "the water seller is the cast's lemonade")
	var stall := w.machine_of(seller)
	check(stall.kind == "water_stand" and stall.working and stall.pos.distance_to(sc.start) < 25.0, "their stall is working, within the first block of where the hero wakes")
	check(w.machines.filter(func(m): return m.kind == "water_stand").size() == 1, "and it is the only water stall: the ring has none")
	var tap: WasteBin = null
	for b in w.bins:
		if b.kind == "fountain" and (tap == null or b.pos.distance_to(stall.pos) < tap.pos.distance_to(stall.pos)):
			tap = b
	check(tap != null and tap.pos.distance_to(stall.pos) < 8.0, "a tap stands beside it")
	w.player.pos = tap.pos + Vector2(1.0, 0.0)
	var took: Dictionary = w.commerce.take_from(tap, "water")
	check(took.ok and w.player.carry.count("water") > 0, "the hero takes water from the tap into the bag")
	w.player.pos = stall.pos + stall.front * 1.5
	var cash := w.ledger.player_cash
	var gave: Dictionary = w.commerce.deliver(stall, "water")
	check(gave.ok and w.ledger.player_cash > cash, "and delivers it to the seller, who pays them the hauler's fee: %s" % gave.text)
	check(Fixtures.accounted(w), "the money is all accounted for")


func test_the_next_block_has_the_baker_and_the_pay_for_two_loads_buys_a_loaf() -> void:
	var pair := _chapter_one()
	var sc: Scenario = pair[0]
	var w: World = pair[1]
	var water := w.machine_of(sc.cast.get("lemonade"))
	var bakery := w.machine_of(sc.cast.get("bakery"))
	check(bakery != null and w.machines.filter(func(m): return m.kind == "bakery").size() == 1, "the one bakery is the baker's down the street: the ring has none")
	check(bakery.pos.distance_to(sc.start) > water.pos.distance_to(sc.start) + 30.0 and bakery.pos.distance_to(sc.start) < 70.0, "a street further down than the water (%.0f m)" % bakery.pos.distance_to(sc.start))
	check(not w.nav.blocked(bakery.zone, bakery.pos + bakery.front * 1.5), "and open ground in front of it")
	check(bakery.working and not bakery.making(), "the oven is cold")
	for t in 4500:  # (long enough that a thirsty one would be down)
		w.tick(0.1)
	check([water, bakery].all(func(m): return w.drone(m.owner).care == ""), "neither seller goes down, however long the hero takes")
	var bin: WasteBin = null
	for b in w.bins:
		if b.kind == "organics" and (bin == null or b.pos.distance_to(bakery.pos) < bin.pos.distance_to(bakery.pos)):
			bin = b
	check(bin != null and bin.pos.distance_to(bakery.pos) < 8.0, "an organics bin stands beside it")
	w.player.pos = water.pos + water.front * 1.5
	w.player.carry.add("water", 10)
	w.commerce.deliver(water, "water")
	w.player.pos = bin.pos + Vector2(1.0, 0.0)
	while w.player.carry.count("leftovers") < 10 and w.commerce.take_from(bin, "leftovers").ok:
		pass
	w.player.pos = bakery.pos + bakery.front * 1.5
	var gave: Dictionary = w.commerce.deliver(bakery, "leftovers")
	check(gave.ok and int(w.commerce.hauled.get("leftovers", 0)) >= 10, "the leftovers go in: %s" % gave.text)
	for t in 200:
		w.tick(0.1)
	check(bakery.stock() > 0, "and bread comes out")
	w.player.pos = bakery.pos + bakery.front * 1.5
	var got: Dictionary = w.commerce.buy(bakery, "bread")
	check(got.ok and ChapterGettingBy.words(w).bought.call("bread 1"), "the two loads' pay buys a loaf: %s" % got.text)
	check(Fixtures.accounted(w), "the money is all accounted for")


func test_the_block_after_has_a_bottle_depot_that_pays() -> void:
	var pair := _chapter_one()
	var sc: Scenario = pair[0]
	var w: World = pair[1]
	var attendant: Drone = sc.cast.get("street_depot")
	var depot: BottleDepot = w.bottle_depots.filter(func(d): return d.owner == attendant.uid)[0]
	var bakery := w.machine_of(sc.cast.get("bakery"))
	check(depot.pos.distance_to(sc.start) > bakery.pos.distance_to(sc.start) + 80.0 and depot.pos.distance_to(sc.start) < 180.0, "a block past the baker (%.0f m)" % depot.pos.distance_to(sc.start))
	check(not w.nav.blocked(depot.zone, depot.pos + (sc.bike_shop.out as Vector2) * 2.0), "open ground in front of it")
	check(w.bottle_depots.size() == 2 and w.deposit.depot_in(sc.market_city.zone).pos.distance_to(sc.market_city.pos) < 60.0, "the tent city keeps its own depot")
	var bin: WasteBin = null
	for b in w.bins:
		if b.kind == "recycling" and (bin == null or b.pos.distance_to(depot.pos) < bin.pos.distance_to(depot.pos)):
			bin = b
	check(bin != null and bin.pos.distance_to(depot.pos) < 8.0, "a recycling bin stands beside it")
	w.player.pos = bin.pos + Vector2(1.0, 0.0)
	check(w.commerce.take_from(bin, Foraging.BOTTLE).ok and w.player.carry.count(Foraging.BOTTLE) == 10, "one click takes ten bottles")
	w.player.pos = depot.pos + (sc.bike_shop.out as Vector2) * 2.0
	w.foraging.look = -(sc.bike_shop.out as Vector2)
	check(w.foraging.depot_near() == depot, "this depot takes them")
	var cash := w.ledger.player_cash
	check(w.foraging.hand_in(depot).ok and is_equal_approx(w.ledger.player_cash, cash + 10.0), "ten dollars for ten")
	check(ChapterGettingBy.words(w).banked.call("10") and Fixtures.accounted(w), "the lesson counts them, and the money is accounted for")


func test_the_block_after_that_has_the_tailor_and_a_coat_to_wear() -> void:
	var pair := _chapter_one()
	var sc: Scenario = pair[0]
	var w: World = pair[1]
	var stall := w.machine_of(sc.cast.get("thrift"))
	check(w.machines.filter(func(m): return m.kind == "thrift_stall").size() == 1 and stall.pos.distance_to(sc.start) > 250.0 and stall.pos.distance_to(sc.start) < 290.0,
		"the one thrift stall is a block past the depot (%.0f m)" % stall.pos.distance_to(sc.start))
	check(not w.nav.blocked(stall.zone, stall.pos + stall.front * 1.5) and stall.stock() == 1 and not stall.making(), "open ground, one coat on the shelf, the needle still")
	var bin: WasteBin = null
	for b in w.bins:
		if b.kind == "garbage" and (bin == null or b.pos.distance_to(stall.pos) < bin.pos.distance_to(stall.pos)):
			bin = b
	check(bin != null and bin.pos.distance_to(stall.pos) < 8.0, "a bin of scrap stands beside it")
	w.player.pos = bin.pos + Vector2(1.0, 0.0)
	w.commerce.take_from(bin, "scrap")
	w.player.pos = stall.pos + stall.front * 1.5
	check(w.commerce.deliver(stall, "scrap").ok and int(w.commerce.hauled.get("scrap", 0)) >= 10 and stall.making(), "ten of scrap set the needle going")
	w.ledger.player_cash += 10.0  # (the bottle lesson's)
	w.ledger.printed += 10.0
	var got: Dictionary = w.commerce.buy(stall, "old_coat")
	check(got.ok and w.player.insulation() > 0.0 and ChapterGettingBy.words(w).bought.call("old_coat 1"), "the bottle money buys a coat, and it is on: %s" % got.text)


func test_passing_out_anywhere_the_hero_comes_round_by_the_water() -> void:
	var pair := _chapter_one()
	var sc: Scenario = pair[0]
	var w: World = pair[1]
	var water := w.machine_of(sc.cast.get("lemonade"))
	var beds := w.hospitals.filter(func(h): return h.for_hero)
	check(beds.size() == 1 and beds[0].pos.distance_to(water.pos) < 14.0 and beds[0].pos.y < water.pos.y, "a bed kept for the hero, just north of the water")
	check(not w.nav.blocked(beds[0].zone, beds[0].exit_pos(0)), "with open ground to get up onto")
	var depot: BottleDepot = w.bottle_depots.filter(func(d): return d.owner == sc.cast.get("street_depot").uid)[0]
	for far in [depot.pos + Vector2(0, 2), sc.market_city.pos]:
		w.player.pos = far
		w.player.zone = sc.zone_at(far)
		w.ledger.player_cash += 5.0
		w.ledger.printed += 5.0
		var cash := w.ledger.player_cash
		w.player.bars.thirst = 0.0
		for t in 60:
			w.tick(0.1)
		check(w.player.care == "patient" and w.player.pos.distance_to(beds[0].pos) < 3.0, "down %.0f m off, they are in that bed" % far.distance_to(water.pos))
		for t in 900:
			w.tick(0.1)
		check(w.player.care == "" and w.player.pos.distance_to(water.pos) < 16.0 and w.ledger.player_cash == cash, "and get up there, their money still on them")
	check(Fixtures.accounted(w), "the money is all accounted for")


# Fills the bag from the bin of `kind` beside `m` until it holds `n`, and delivers them.
func _haul(w: World, m: Machine, kind: String, n: int) -> bool:
	var bin: WasteBin = null
	for b in w.bins:
		if b.kind == kind and (bin == null or b.pos.distance_to(m.pos) < bin.pos.distance_to(m.pos)):
			bin = b
	if bin.pos.distance_to(m.pos) > 8.0:
		return false
	w.player.pos = bin.pos + Vector2(1.0, 0.0)
	while w.player.carry.count(bin.item) < n and w.commerce.take_from(bin, bin.item).ok:
		pass
	w.player.pos = m.pos + m.front * 1.5
	return w.commerce.deliver(m, bin.item).ok


func test_the_whole_street_in_order_pays_its_own_way() -> void:
	var pair := _chapter_one()
	var sc: Scenario = pair[0]
	var w: World = pair[1]
	var stall := func(role: String) -> Machine: return w.machine_of(sc.cast.get(role))
	for role in ["camp", "electronics", "wasteman"]:
		var m: Machine = stall.call(role)
		check(m != null and not w.nav.blocked(m.zone, m.pos + m.front * 1.5) and w.machines.filter(func(o): return o.kind == m.kind).size() == 1,
			"the %s stands on open ground, the only one (%.0f m down)" % [m.kind, m.pos.distance_to(sc.start)])
		check(w.fires.any(func(f): return f.pos.distance_to(m.pos) < 10.0), "with a fire by it")
		var track := 1e9
		for r in sc.district.get("routes", []):
			var pts := MapSites.pts(r.pts)
			for k in pts.size() - 1:
				track = minf(track, Geometry2D.get_closest_point_to_segment(m.pos, pts[k], pts[k + 1]).distance_to(m.pos))
		check(track > 10.0, "clear of the tram (%.0f m)" % track)
	var words := ChapterGettingBy.words(w)
	check(_haul(w, stall.call("lemonade"), "fountain", 10), "water")
	check(_haul(w, stall.call("bakery"), "organics", 10), "leftovers")
	for t in 200:
		w.tick(0.1)
	w.player.pos = stall.call("bakery").pos + stall.call("bakery").front * 1.5
	check(w.commerce.buy(stall.call("bakery"), "bread").ok, "a loaf")
	var depot: BottleDepot = w.bottle_depots.filter(func(d): return d.owner == sc.cast.get("street_depot").uid)[0]
	var by_depot := w.bins.filter(func(b): return b.kind == "recycling" and b.pos.distance_to(depot.pos) < 8.0)  # (the street litters one of its own near)
	by_depot.sort_custom(func(a, b): return a.output.count(Foraging.BOTTLE) > b.output.count(Foraging.BOTTLE))
	var empties: WasteBin = by_depot[0]
	w.player.pos = empties.pos + Vector2(1.0, 0.0)
	while w.player.carry.count(Foraging.BOTTLE) < 25 and w.commerce.take_from(empties, Foraging.BOTTLE).ok:
		pass
	w.player.pos = depot.pos + depot.front * 2.0
	check(w.foraging.hand_in(depot).ok and words.banked.call("25"), "the bottles")
	check(_haul(w, stall.call("thrift"), "garbage", 10) and words.supplied.call("thrift_stall 10"), "scrap to the tailor")
	check(not words.supplied.call("scrap_camp 10"), "which does not count for the mechanic")
	check(w.commerce.buy(stall.call("thrift"), "old_coat").ok, "the coat")
	check(_haul(w, stall.call("camp"), "garbage", 10) and words.supplied.call("scrap_camp 10"), "scrap to the mechanic")
	var board: Dictionary = w.commerce.buy(stall.call("camp"), "old_skateboard")
	check(board.ok and w.loadout.ride("board") == "old_skateboard", "the pay so far buys the board, ready to ride: %s" % board.text)
	check(_haul(w, stall.call("electronics"), "garbage", 10) and words.supplied.call("electronics_bench 10"), "scrap to the repairer")
	check(w.commerce.buy(stall.call("electronics"), "battery").ok, "and there is still the price of a battery")
	check(_haul(w, stall.call("wasteman"), "organics", 9) and words.supplied.call("compost_toilet 9"), "leftovers to the wasteman")
	check(Fixtures.accounted(w), "the money is all accounted for")


func test_the_crash_follows_the_chapter_and_its_old_saves_stay_in_it() -> void:
	check(StoryChapters.of({"chapter": 1}, {}) == StoryChapters.GETTING_BY, "a new story is built at its record's chapter")
	check(StoryChapters.of({"chapter": 2}, {"kind": "story", "chapter": 1}) == StoryChapters.GETTING_BY, "a chapter 1 save loads as chapter 1 after the world has moved on")
	check(StoryChapters.of({"chapter": 2}, {"kind": "story"}) == StoryChapters.SETTLING, "a save that says none, by the record")
	check(StoryChapters.of({}, {}) == StoryChapters.SETTLING, "and with nothing to go by, the crash")
	var lessons: Array = ChapterGettingBy.entry(func(_r): return null).objectives.map(func(o): return o.key)
	check(lessons[lessons.size() - 2] == ChapterHandoff.LAST, "the lesson that turns it is the last before the closing note")


func test_the_hero_goes_into_the_next_chapter_with_all_they_had() -> void:
	var before := World.new()
	before.add_player(Vector2.ZERO, 7.5, {"battery": 1, "bread": 3})
	before.player.gear.add("old_coat", 1)
	before.player.gear.add("old_skateboard", 1)
	before.player.bars.thirst = 0.6
	before.player.bars.warmth = 0.02
	before.commerce.bought["old_coat"] = 1
	var packed := StoryChapters.pack(before)
	var after := World.new()
	after.add_player(Vector2.ZERO, packed.cash, packed.bag)
	StoryChapters.unpack(after, packed)
	check(after.ledger.player_cash == 7.5 and Fixtures.accounted(after), "the money, and accounted for")
	check(after.player.carry.counts == before.player.carry.counts, "the bag: no more, no less")
	check(after.player.gear.counts == before.player.gear.counts, "the coat and the board")
	check(after.player.bars.thirst == 0.6 and after.player.bars.warmth == StoryChapters.LEAST_LEFT, "as they were, but nobody about to drop")
	check(after.commerce.bought == before.commerce.bought, "and what they have done")
