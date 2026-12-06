## Sim tests: the hero's phone (Phone: bought of an electronics bench, its charge, the outlets) and the pedal buggies it calls
## (Buggies: a courier's level 3, the fare, the range from home, the ride), and the map's sockets (StreetThings).
extends TestCase


# A hero with a phone, and a courier at level 3 who lives at the start of a straight street.
func _town() -> World:
	var w := World.new()
	w.roads = RoadGraph.new()
	w.roads.add_polyline(PackedVector2Array([Vector2(0, 0), Vector2(900, 0)]), 8.0)
	w.add_player(Vector2(100, 2), 20.0)
	w.loadout.receive(Phone.ITEM)
	var d := w.add_runner(Vector2(10, 2))
	d.runner.rank.level = Runner.CHOICE_AT
	d.runner.rank.ordered_to = Runner.CHOICE_AT
	return w


func _courier(w: World) -> Drone:
	return w.drones.filter(func(d): return d.runner != null)[0]


func _run(w: World, seconds: float, until := Callable()) -> void:
	for i in int(seconds * 10.0):
		w.tick(0.1)
		if until.is_valid() and until.call():
			return


func test_the_phone_is_gear_sold_by_a_level_4_bench() -> void:
	var item := Catalog.item(Phone.ITEM)
	check(item.gear and item.use() == "equip" and item.price > 0.0, "the phone is gear for the loadout, at $%.2f" % item.price)
	check(Catalog.machine("electronics_bench").ladder.opening(Phone.ITEM) == 4, "opened by the bench's level 4")
	var w := World.new()
	w.add_player(Vector2(0, 2), 100.0)
	var d := w.add_stall("electronics_bench", Vector2.ZERO, Vector2(0, 1))
	var bench := w.machine_of(d)
	bench.rank.level = 4
	check(w.levels.choose(bench, "faster", "battery") == "" and w.levels.choose(bench, "faster", "battery") == "" and w.levels.choose(bench, "open", Phone.ITEM) == "", "the player builds phones at level 4")
	bench.output.add(Phone.ITEM, 1)
	bench.refresh()
	check(w.commerce.buy(bench, Phone.ITEM).ok and w.phone.owned(), "bought, it is in the loadout")


func test_the_charge_runs_down_and_an_outlet_fills_it() -> void:
	var w := _town()
	w.player.make_needless()  # (the cold would have them down before a battery is full)
	var phone := w.phone
	check(phone.owned() and is_equal_approx(phone.charge, Phone.NEW_CHARGE), "bought partly charged")
	_run(w, 60.0)
	var pocket := Phone.NEW_CHARGE - phone.charge
	phone.screen_on = true
	var was := phone.charge
	_run(w, 60.0)
	check(pocket > 0.0 and was - phone.charge > pocket * 3.0, "it runs down in the pocket, and much faster looked at")
	phone.screen_on = false
	check(not phone.plug_in().ok, "nothing to plug into out here")
	phone.mains = func(_at): return [Vector2(101, 2)]
	check(phone.plug_in().ok and phone.plugged, "beside an outlet it plugs in")
	_run(w, Phone.CHARGE_SECONDS + 5.0)
	check(is_equal_approx(phone.charge, 1.0) and phone.plugged, "and fills in %d seconds of the world's time" % int(Phone.CHARGE_SECONDS))
	w.player.pos = Vector2(120, 2)
	_run(w, 1.0)
	check(not phone.plugged, "walking off pulls it out")


func test_an_electronics_bench_has_a_charging_post() -> void:
	var w := _town()
	var d := w.add_stall("electronics_bench", Vector2(300, 8), Vector2(0, -1))
	var bench := w.machine_of(d)
	check(w.phone.outlet_near(bench.port_pos()) == bench.port_pos(), "at its post")
	bench.working = false
	check(not w.phone.outlet_near(bench.port_pos()).is_finite(), "but not while it is wrecked")


func test_a_courier_at_level_3_takes_a_buggy_or_a_faster_trailer() -> void:
	var w := _town()
	var d := _courier(w)
	check(d.runner.choice_due() and w.levels.awaits_choice(d) and not d.runner.is_buggy(), "level 3 waits on the player")
	var trailer: float = d.runner.rig().speed
	var other := w.add_runner(Vector2(20, 2))
	other.runner.rank.level = Runner.CHOICE_AT
	check(w.levels.choose_rig(other, Runner.FASTER) == "" and other.speed > trailer and other.runner.rig().load == 40, "the faster trailer still hauls")
	check("haul" in w.needs.demands(other), "and runs the town's loads")
	check(w.levels.choose_rig(d, Runner.BUGGY) == "" and d.runner.is_buggy(), "the buggy")
	check(not "haul" in w.needs.demands(d) and d.runner.rig().shelf == 0.0, "hauls no more and supplies nobody")
	check(w.levels.choose_rig(d, Runner.FASTER) != "", "one choice")
	_run(w, 1.0)
	check(w.buggies.cab(d) != null, "and there is their buggy")


func test_the_buggy_takes_the_hero_for_a_fare() -> void:
	var w := _town()
	var d := _courier(w)
	var b := w.buggies
	check(b.quote(w.player.pos, Vector2(300, 0)).has("why"), "no taxi before anyone has a buggy")
	w.levels.choose_rig(d, Runner.BUGGY)
	_run(w, 1.0)
	check(b.quote(w.player.pos, Vector2(700, 0)).why == "That's too far from the driver's home.", "a drop-off beyond their range is refused")
	check(b.quote(Vector2(800, 0), Vector2(300, 0)).why == "You're out of every driver's range.", "so is a pickup")
	var q := b.quote(w.player.pos, Vector2(300, 0))
	check(q.get("driver") == d and is_equal_approx(q.fare, Buggies.fare(w.player.pos, Vector2(300, 0))), "within it, a fare of $%.2f" % q.get("fare", 0.0))
	var cash := w.ledger.player_cash
	var wallet := d.wallet
	var money := w.total_money()
	check(b.book(w.player.pos, Vector2(300, 0)) == "" and d.aloof, "booked, the driver is off the town's errands")
	check(b.book(w.player.pos, Vector2(300, 0)) != "", "one booking at a time")
	_run(w, 90.0, b.waiting)
	check(b.waiting() and b.cab(d).pos.distance_to(b.pickup) < Buggies.AT and is_equal_approx(w.ledger.player_cash, cash), "it comes to the pickup, nothing paid yet")
	check(b.ride() and is_equal_approx(w.ledger.player_cash, cash - q.fare) and is_equal_approx(d.wallet, wallet + q.fare), "getting in pays the driver")
	_run(w, 120.0, func(): return b.phase == "alighting")
	check(w.player.pos.distance_to(b.dest) < Buggies.AT and d.pos.distance_to(b.dest) < Buggies.AT, "they are both there")
	w.transit.disembark(b.cab(d))
	_run(w, 0.2)
	check(b.driver == "" and not d.aloof, "off, and the driver is their own again")
	check(is_equal_approx(w.total_money(), money), "no money made or lost")


func test_a_hungry_driver_takes_no_fare_and_a_booking_lapses() -> void:
	var w := _town()
	var d := _courier(w)
	w.levels.choose_rig(d, Runner.BUGGY)
	_run(w, 1.0)
	d.bars.thirst = 0.1
	check(w.buggies.quote(w.player.pos, Vector2(300, 0)).why == "The driver needs to eat and rest first.", "too thirsty to set out")
	d.bars.thirst = 1.0
	check(w.buggies.book(w.player.pos, Vector2(300, 0)) == "", "fed, they come")
	_run(w, 90.0 + Buggies.WAIT)
	check(w.buggies.driver == "" and not d.aloof, "left waiting, they give up")


func test_a_booking_and_the_charge_are_saved() -> void:
	var w := _town()
	w.levels.choose_rig(_courier(w), Runner.BUGGY)
	_run(w, 1.0)
	w.buggies.book(w.player.pos, Vector2(300, 0))
	w.phone.charge = 0.37
	var data: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var again := _town()
	Snapshot.new(again).apply(data)
	var d := _courier(again)
	check(is_equal_approx(again.phone.charge, 0.37) and d.runner.is_buggy() and again.buggies.driver == d.uid, "the charge, the buggy and the call come back")
	check(again.buggies.cab(d) != null and again.buggies.cab(d).kind == "buggy", "with its vehicle")


func test_sockets_stand_on_some_lamps_and_a_gas_station() -> void:
	var lamps := 0
	var sockets := 0
	for i in 300:
		lamps += 1
		sockets += 1 if StreetThings.has_outlet(Vector2(i * 31.0, i % 7)) else 0
	check(sockets > lamps / 6 and sockets < lamps / 2, "about one lamp in three has one (%d of %d)" % [sockets, lamps])
	var station := {"buildings": [{"id": 1, "fuel": true, "poly": [0, 0, 12, 0, 12, 8, 0, 8]}]}
	var things: Array = StreetThings.of(station, null).things
	check(things.size() == StreetThings.FUEL_OUTLETS and things.all(func(t): return t.kind == "outlet"), "a gas station's longest walls have them")
	check(things.all(func(t): return not Rect2(0.1, 0.1, 11.8, 7.8).has_point(t.at)), "on the walls, not inside")
	var shop := OsmImport.civic({"building": "yes", "amenity": "fuel"})
	check(shop == "", "and it is not a civic building")
