## Sim tests: a town the hero has left goes on earning for them (TileSummary, Passersby.step_summary): its shops, its people and
## the crowd that crosses it run virtually, by the same rules, so the hero's stakes keep paying wherever they are.
extends TestCase


func _town(away: bool) -> Array:
	var sc := Fixtures.scenario()
	var w := sc.build()
	w.add_player(sc.start, 25.0)
	Atom.grow(w, sc.market_city)
	w.begin_play()
	Fixtures.fund(w, w.zones.home_town)
	for d in [w.lodging.resident(sc.market_city, "bakery"), w.lodging.resident(sc.market_city, "water_stand")]:
		w.machine_of(d).working = true
		w.levels.give(d, 30.0)
		w.gun.invest(d)
	w.player.make_needless()
	if away:
		w.player.pos = sc.ecb_market.pos + sc.ecb_market.front * 3.0
		w.tick(1.0)
	return [sc, w]


func test_the_hero_keeps_earning_from_a_town_they_have_left() -> void:
	var here := _town(false)
	var gone := _town(true)
	var home: String = (here[0] as Scenario).market_city.zone
	var w: World = gone[1]
	check(not w.zones.is_active(home) and w.player.zone != home, "the hero is at the bank, and the station's tile is not running in full")
	var days := 8
	var made_here := (here[1] as World).ledger.stake_income
	var made_gone := w.ledger.stake_income
	for s in days * int(Clock.DAY_SECONDS):
		(here[1] as World).tick(1.0)
		w.tick(1.0)
	made_here = (here[1] as World).ledger.stake_income - made_here
	made_gone = w.ledger.stake_income - made_gone
	check(made_gone > 0.0 and made_gone > made_here * 0.5 and made_gone < made_here * 1.5, "their stakes there go on paying: $%.2f a day away, against $%.2f a day beside them" % [made_gone / days, made_here / days])
	check(int(w.passersby.sales) > 0 and Fixtures.accounted(w), "the crowd that crosses it still buys, and every dollar is accounted for (%d sales)" % int(w.passersby.sales))


func test_the_crowd_in_summary_comes_and_goes_with_its_money() -> void:
	var t := _town(true)
	var w: World = t[1]
	var home: String = (t[0] as Scenario).market_city.zone
	var brought := w.ledger.brought
	var taken := w.ledger.taken
	w.passersby.step_summary(home, 600.0)
	check(w.ledger.brought > brought and w.ledger.taken > taken, "each arrives with cash and leaves with what is left")
	check(w.visitors.is_empty() and Fixtures.accounted(w), "nobody is drawn or kept, and the books balance")
	var quiet := World.new()
	quiet.passersby.step_summary("nowhere", 600.0)
	check(is_equal_approx(quiet.ledger.brought, 0.0), "a zone with no gates has no crowd")
