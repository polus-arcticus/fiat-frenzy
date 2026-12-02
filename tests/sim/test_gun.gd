## Sim tests: gun. Each test_* method is run by tests/run.gd, which reseeds the RNG before it.
extends TestCase


func test_bills_fly_land_and_get_picked_up() -> void:
	note("bills: printed money is an object, in flight and then lying in the street")
	var w := World.new()
	var p := w.add_player(Vector2.ZERO, 0.0)
	var b := w.gun.fire(2.0, "gift")
	check(w.ledger.printed == 2.0 and w.bills.size() == 1 and not b.loose and is_equal_approx(w.total_money(), w.ledger.printed), "firing prints it into the world: in flight, and accounted for")
	check(w.commerce.pick_up_cash() == 0.0, "a bill in the air can't be picked up")
	var landed := w.gun.land(b, Vector2(6, 0))
	check(b.loose and landed == b and b.mode == "cash", "landing makes it loose cash")
	check(w.commerce.pick_up_cash() == 0.0, "out of reach: nothing")
	p.pos = Vector2(5.0, 0)
	var got := w.commerce.pick_up_cash()
	check(is_equal_approx(got, 2.0) and is_equal_approx(w.ledger.player_cash, 2.0) and w.bills.is_empty(), "walking over it picks it up: $%.0f" % got)
	check(is_equal_approx(w.total_money(), w.ledger.printed), "and it is all accounted for")
	var a1 := w.gun.fire(2.0, "gift")
	var a2 := w.gun.fire(2.0, "gift")
	w.gun.land(a1, Vector2(20, 20))
	var pile := w.gun.land(a2, Vector2(20.5, 20))
	check(pile == a1 and is_equal_approx(a1.value, 4.0) and w.bills.size() == 1, "bills landing together make one pile worth $4")
	w.gun.land(w.gun.fire(2.0, "gift"), Vector2(40, 40))
	check(w.bills.size() == 2, "and ones that land apart stay apart")


func test_bills_hit_people() -> void:
	note("bills: a gift bill that hits is a gift; any other falls as cash")
	var w := World.new()
	var vendor := w.add_vendor("bakery", Vector2(0, 0), 0.0, false, false)
	var drifter := w.add_person(Vector2(5, 0))
	var g := w.gun.fire(2.0, "gift")
	var r := w.gun.hit(g, drifter)
	check(r.result == "gift" and drifter.wallet == 2.0 and drifter.rep > 0.0 and w.bills.is_empty(), "a gift bill that hits someone is theirs, and earns rep")
	var stray := w.gun.fire(2.0, "cash")
	r = w.gun.hit(stray, drifter)
	check(r.result == "dropped" and stray.loose and stray.mode == "cash" and stray.pos == drifter.pos and drifter.wallet == 2.0, "a bill that is not a gift drops at their feet as cash")
	check(is_equal_approx(w.total_money(), w.ledger.printed), "no money lost on the way")


func test_npcs_pick_up_loose_cash() -> void:
	note("cash: idle NPCs notice loose money nearby and fetch it")
	var w := World.new()
	var d := w.add_person(Vector2(0, 0), 0.0)
	d.bars = Fixtures.bars(1.0, 1.0, 1.0)
	check(w.needs.demands(d).is_empty(), "a drifter with nothing to want wants nothing")
	var far := w.gun.fire(2.0, "gift")
	w.gun.land(far, Vector2(40, 0))
	check(w.needs.demands(d).is_empty(), "money 40 m away is beyond their notice")
	w.bills.erase(far)
	w.ledger.printed -= 2.0
	var b := w.gun.fire(4.0, "gift")
	w.gun.land(b, Vector2(9, 0))
	check(w.needs.demands(d) == ["cash"], "money 9 m away is a demand: cash")
	var t := Fixtures.until(w, func(): return d.wallet > 0.0, 60)
	note("    picked it up after %d s, wallet $%.2f, rep %.3f" % [t, d.wallet, d.rep])
	check(t >= 4 and t <= 8 and is_equal_approx(d.wallet, 4.0) and w.bills.is_empty(), "they walked over and picked it up")
	check(d.rep > 0.0, "and thought a little better of the player for it")
	check(is_equal_approx(w.total_money(), w.ledger.printed), "conserved")
	var w2 := World.new()
	var x := w2.add_person(Vector2(0, 0))
	var y := w2.add_person(Vector2(0, 2))
	x.bars = Fixtures.bars(1.0, 1.0, 1.0)
	y.bars = Fixtures.bars(1.0, 1.0, 1.0)
	w2.gun.land(w2.gun.fire(2.0, "gift"), Vector2(0, 8))
	Fixtures.run(w2, 30)
	check(is_equal_approx(x.wallet + y.wallet, 2.0) and w2.bills.is_empty(), "two drifters, one bill: it is taken once")
	var w3 := World.new()
	var baker := w3.add_vendor("bakery", Vector2(20, 0))
	var hungry := w3.add_person(Vector2(0, 0), 0.5)
	hungry.bars = Fixtures.bars(0.2, 1.0, 1.0)
	w3.gun.land(w3.gun.fire(4.0, "gift"), Vector2(4, 0))
	check(w3.needs.demands(hungry) == ["food", "cash"], "hungry and broke beside some cash: food, then cash")
	check(w3.logistics.plan(hungry)["for"] == "cash", "bread is out of reach for 50c, so they go for the cash")
	Fixtures.run(w3, 80)
	check(w3.machine_of(baker).sold_total > 0 and hungry.bars.hunger > 0.3, "and with it they go and buy the bread")


func test_gift_earns_rep() -> void:
	note("gun, gift mode: money for nothing, and rep, stochastically")
	var w := World.new()
	var big := w.add_person(Vector2.ZERO)
	var small := w.add_person(Vector2.ZERO)
	for i in 10:
		w.gun.gift(big, 50.0)
		w.gun.gift(small, 1.0)
	note("    rep after ten gifts: $50 each %.3f, $1 each %.3f" % [big.rep, small.rep])
	check(big.rep > small.rep * 5.0 and big.rep <= 1.0, "bigger gifts earn far more rep")
	var a := w.add_person(Vector2.ZERO)
	var b := w.add_person(Vector2.ZERO)
	w.gun.gift(a, 50.0)
	w.gun.gift(b, 50.0)
	check(not is_equal_approx(a.rep, b.rep), "and the same gift doesn't always earn the same")
	check(is_equal_approx(w.ledger.printed, 10 * 51.0 + 100.0) and is_equal_approx(w.total_money(), w.ledger.printed), "the money was printed, and it is all accounted for")


func test_invest_buys_a_stake() -> void:
	note("gun, invest mode: buy a share of a vendor's business, priced off the experience it has had")
	var w := World.new()
	var v := w.add_vendor("bakery", Vector2(0, 0))
	var stand := w.machine_of(v)
	check(stand.value() == 50.0 and stand.investable() == 24.0, "a new stand is worth $50, with $24 of it to be had")
	var stake := w.gun.invest(v)
	check(is_equal_approx(stake, 0.48) and is_equal_approx(stand.equity.stake, 0.48), "one contract buys it: 48%")
	check(is_equal_approx(v.wallet, 24.0) and is_equal_approx(w.ledger.printed, 24.0) and w.ledger.player_cash == 0.0, "the money went to the vendor, printed for nothing")
	check(stand.value() == 50.0 and is_equal_approx(v.growth.xp, 24.0), "it counts as experience for them, and the business is worth what it was")
	var drifter := w.add_person(Vector2.ZERO)
	check(w.gun.invest(drifter) == -1.0 and drifter.wallet == 0.0 and is_equal_approx(w.ledger.printed, 24.0), "there is nothing to buy into on a drifter, and nothing is printed")


func test_investment_is_capped_just_under_half() -> void:
	note("invest: never half of a business: the last whole dollar under it, by its level")
	var w := World.new()
	var v := w.add_vendor("bakery", Vector2(0, 0))
	var stand := w.machine_of(v)
	w.gun.invest(v, 10.0)
	check(stand.investable() == 14.0 and is_equal_approx(stand.equity.stake, 0.2), "with $10 in, $14 more can be")
	var r := w.gun.invest_ex(v, 100.0)
	check(r.accepted == 14.0 and is_equal_approx(r.stake, 0.48) and is_equal_approx(w.ledger.printed, 24.0), "a $100 offer only buys what fits, and only that is printed")
	r = w.gun.invest_ex(v)
	check(r.accepted == 0.0 and is_equal_approx(r.stake, 0.48) and is_equal_approx(w.ledger.printed, 24.0) and stand.investable() == 0.0, "at the most, further offers are refused and nothing is printed")
	check(w.gun.invest(v) == stand.equity.stake, "(invest still reports the stake, so it isn't mistaken for 'no business')")
	w.gun.gift(v, 100.0)
	check(stand.investable() == 0.0 and is_equal_approx(stand.equity.stake, 0.48), "gifts leave the worth and the stake as they were")
	var again := w.gun.hit_contract(w.gun.fire_contract(), v)
	check(again.result == "void" and again.amount == 0.0 and w.bills.is_empty(), "and another contract is simply void")
	check(is_equal_approx(w.total_money(), w.ledger.printed), "no money lost")


func test_a_level_dilutes_the_stake_and_it_is_bought_back_up() -> void:
	note("invest, gift until it grows, invest again")
	var w := World.new()
	var v := w.add_vendor("bakery", Vector2(0, 0))
	var stand := w.machine_of(v)
	w.add_vendor("electronics_bench", Vector2(60, 0), 20.0)  # (every level 2 asks for a battery: someone near makes them)
	w.gun.hit_contract(w.gun.fire_contract(), v)
	w.gun.gift(v, w.levels.savings_needed(v))
	stand.input.add("scrap", 40)
	stand.input.add("battery", 1)
	Fixtures.run(w, 5, true)
	check(stand.level == 2 and stand.value() == 500.0, "given its level's price and materials, it grows: now worth $500")
	check(is_equal_approx(stand.equity.stake, 0.048) and stand.investable() == 225.0, "the $24 is 4.8% of it, and $225 more can be had")
	check(w.events.any(func(e): return e.contains("worth $500 now")), "and the feed says so")
	var printed := w.ledger.printed
	var hit := w.gun.hit_contract(w.gun.fire_contract(), v)
	check(hit.result == "invest" and hit.amount == 225.0 and is_equal_approx(stand.equity.stake, 249.0 / 500.0) and is_equal_approx(w.ledger.printed, printed + 225.0), "one shot: $249 of $500")


func test_contracts_are_not_money_and_never_land() -> void:
	note("contracts: an offer, not cash. Reaching a business it buys a stake; anywhere else it is void")
	var w := World.new()
	var vendor := w.add_vendor("bakery", Vector2(0, 0), 0.0, false, false)
	var drifter := w.add_person(Vector2(5, 0))
	var c :=w.gun.fire_contract()
	check(w.bills.is_empty() and w.ledger.printed == 0.0, "spitting a contract prints nothing and puts nothing on the ground")
	var r := w.gun.hit_contract(c, vendor)
	check(r.result == "invest" and is_equal_approx(r.stake, 0.48) and vendor.wallet == 24.0 and is_equal_approx(w.ledger.printed, 24.0), "a contract that hits a vendor buys 48% of the new stand with $24, and that $24 is printed")
	var r2 := w.gun.hit_contract(w.gun.fire_contract(), drifter)
	check(r2.result == "void" and r2.stake == -1.0 and drifter.wallet == 0.0 and w.bills.is_empty(), "one that hits a drifter has nothing to buy into: void, not dropped")
	w.gun.discard(w.gun.fire_contract())
	check(w.bills.is_empty() and is_equal_approx(w.ledger.printed, 24.0) and is_equal_approx(w.total_money(), w.ledger.printed), "a contract that misses is void: nothing printed, nothing left behind, money conserved")


func test_stake_earns_a_share_of_takings_forever() -> void:
	note("invest: the stake gets its share of the takings on every sale, with no end")
	var w := World.new()
	var v := w.add_vendor("bakery", Vector2(0, 0))
	var bakery := w.machine_of(v)
	bakery.price = 6.0
	bakery.input.caps["leftovers"] = 100
	bakery.input.add("leftovers", 100)  # (stocked up, so the bakery can keep baking)
	var stake0 := w.gun.invest(v, 40.0)
	Fixtures.hungry_crowd(w, 6)
	Fixtures.run(w, 300)
	note("    %d sales, takings %.2f, player cash %.2f, stake %.2f" % [bakery.sold_total, bakery.revenue_total, w.ledger.player_cash, bakery.equity.stake])
	check(bakery.sold_total > 0 and w.ledger.player_cash > 0.0, "the player earns cash flow")
	check(is_equal_approx(w.ledger.player_cash, bakery.equity.stake * bakery.revenue_total), "exactly their stake of the takings on those sales")
	var after_first := w.ledger.player_cash
	Fixtures.hungry_crowd(w, 6)
	Fixtures.run(w, 600)
	check(w.ledger.player_cash > after_first, "and it keeps coming: there is no debt to pay off")
	check(bakery.equity.stake == stake0, "the stake never shrinks")
	check(is_equal_approx(w.total_money(), w.ledger.printed), "no money appeared or vanished")


func test_investing_gets_a_broken_stand_going() -> void:
	note("invest: the money lets a broken-down vendor open for business")
	var w := World.new()
	var v := w.add_vendor("bakery", Vector2(0, 0), 20.0, false, false)
	var stand := w.machine_of(v)
	Fixtures.run(w, 30, true)
	check(not stand.working, "short of the money, the stand stays shut")
	w.gun.invest(v)
	Fixtures.run(w, 3, true)
	check(not stand.working, "$24 of investment is not the price of a repair")
	w.gun.gift(v, stand.repair_cost)
	Fixtures.run(w, 3, true)
	check(stand.working and is_equal_approx(w.ledger.sunk, stand.repair_cost), "given the money, it was repaired")
	Fixtures.run(w, 200, true)
	check(stand.stock() > 0 and is_equal_approx(stand.equity.stake, 0.48), "and it makes bread, 48% of whose takings belong to the player")


## A bill that comes down on a roof, in a building's footprint or inside a stand, is put on the nearest open ground: nobody can walk
## to it where it fell (people used to press against the wall trying to fetch money that had gone through the roof).
func test_a_bill_that_lands_where_nobody_can_stand_ends_up_in_the_street() -> void:
	var w := World.new()
	w.add_vendor("bakery", Vector2(0, 0), 5.0)  # (a solid, so the zone has a grid)
	w.nav.add_static("district", PackedVector2Array([Vector2(10, -10), Vector2(30, -10), Vector2(30, 10), Vector2(10, 10)]))  # a building
	var printed := w.ledger.printed
	var b := w.gun.fire(5.0, "cash")
	var laid := w.gun.land(b, Vector2(20, 0))  # right in the middle of it
	check(laid.loose and not w.nav.unreachable("district", laid.pos), "a bill dropped in the middle of a building comes to rest outside it (%s)" % str(laid.pos))
	check(laid.pos.distance_to(Vector2(20, 0)) >= 9.0 and laid.pos.distance_to(Vector2(20, 0)) <= 12.0, "at the nearest edge: about ten metres off, not across town")
	var stand := w.gun.land(w.gun.fire(2.0, "cash"), Vector2(0.2, 0.1))  # in the bakery's counter
	check(not w.nav.unreachable("district", stand.pos), "one dropped on a stand's counter is put beside it")
	var plain := w.gun.land(w.gun.fire(1.0, "cash"), Vector2(-20, 5))
	check(plain.pos == Vector2(-20, 5), "but a bill on open ground stays exactly where it fell")
	check(is_equal_approx(w.ledger.printed - printed, 8.0) and is_equal_approx(w.total_money(), w.ledger.printed), "and the money is all accounted for")
	var bare := World.new()
	var free := bare.gun.land(bare.gun.fire(3.0, "cash"), Vector2(5, 5))
	check(free.pos == Vector2(5, 5), "with nothing solid in the world, nothing moves")
