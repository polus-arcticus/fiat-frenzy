## Sim tests: a runner's pay and the hero's stake in it (see Hauling). Cash on delivery: the shop pays the goods' worth into the
## town's fund and the runner's fee, the 30% hauling adds to the goods' price. A runner's cart is a business the hero can invest
## in, for a share of every fee.
extends TestCase


func test_the_fee_is_thirty_percent_of_what_is_carried() -> void:
	var rw := Fixtures.runner_world()
	var w: World = rw[0]
	var bakery: Machine = rw[3]
	var runner: Drone = rw[4]
	var cart := runner.runner
	Fixtures.until(w, func(): return cart.deliveries >= 1, 200)
	var first := cart.fees_earned
	var price := Catalog.base_price("leftovers")
	check(is_equal_approx(first, Hauling.fee_for(price, cart.delivered_total)), "a trip pays 30%% of what it carries: $%.2f for %d units at $%.2f" % [first, cart.delivered_total, price])
	var moved := cart.delivered_total
	bakery.input.take("leftovers", 6)  # a smaller shortfall: six
	rw[1].output.add("leftovers", 10)
	Fixtures.until(w, func(): return cart.deliveries >= 2, 300)
	check(cart.deliveries == 2 and is_equal_approx(cart.fees_earned, Hauling.fee_for(price, cart.delivered_total)) and cart.delivered_total > moved, "and six pays less than ten (%d trips, $%.2f)" % [cart.deliveries, cart.fees_earned])
	check(is_equal_approx(w.total_money(), w.ledger.printed), "no money went missing")


func test_the_hero_can_invest_in_a_runner() -> void:
	var rw := Fixtures.runner_world()
	var w: World = rw[0]
	var runner: Drone = rw[4]
	w.add_player(Vector2(50, 50))
	var wallet := runner.wallet
	var stake := w.gun.invest(runner)
	check(is_equal_approx(stake, 0.48), "one contract buys $24 of the $50 cart: 48%")
	check(is_equal_approx(runner.wallet, wallet + 24.0) and w.levels.share_of(runner) > 0.47, "the runner has the money in their business, and the share is yours")
	check(w.gun.invest(rw[5]) > 0.0 and w.machine_of(rw[5]).kind == "recycling_center", "a recycling center's attendant runs the sorting line: a stake in it can be bought")


func test_the_hero_takes_a_share_of_every_fee() -> void:
	var rw := Fixtures.runner_world()
	var w: World = rw[0]
	var runner: Drone = rw[4]
	w.add_player(Vector2(50, 50))
	var stake := w.gun.invest(runner)
	var pocket := w.ledger.player_cash
	var wallet := runner.wallet
	Fixtures.until(w, func(): return runner.runner.deliveries >= 1, 200)
	var fee: float = runner.runner.fees_earned
	var cut := stake * fee
	check(fee > 0.0 and is_equal_approx(w.ledger.player_cash - pocket, cut), "the hero's pocket gets their share of the fee: $%.2f" % cut)
	check(is_equal_approx(runner.wallet - wallet, fee - cut), "the runner keeps the rest (the goods' cost came back to it in full)")
	check(is_equal_approx(w.total_money(), w.ledger.printed), "no money went missing")


func test_a_runner_s_stake_is_bought_back_up_after_a_new_rig() -> void:
	var rw := Fixtures.runner_world()
	var w: World = rw[0]
	var runner: Drone = rw[4]
	w.add_player(Vector2(50, 50))
	var r := w.gun.invest_ex(runner, 1000.0)
	check(is_equal_approx(r.stake, 0.48) and r.accepted == 24.0, "never a majority: $%.0f of the $1000 went in" % r.accepted)
	runner.runner.rank.ordered_to = 2
	runner.wallet += Ladder.price(2)
	for item in Runner.LADDER.rows[1].materials:
		runner.runner.parts.add(item, int(Runner.LADDER.rows[1].materials[item]))
	w.levels.step(1.0)
	check(runner.runner.rank.level == 2 and is_equal_approx(runner.runner.equity.share(w.ledger.local), 0.048), "on a bike the cart is worth $500: the $24 is 4.8%")
	r = w.gun.invest_ex(runner)
	check(r.accepted == 225.0 and is_equal_approx(r.stake, 249.0 / 500.0), "and one shot makes it $249 of $500")


func test_the_stake_is_saved() -> void:
	var rw := Fixtures.runner_world()
	var w: World = rw[0]
	var runner: Drone = rw[4]
	w.add_player(Vector2(50, 50))
	var stake := w.gun.invest(runner)
	var data = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var w2: World = Fixtures.runner_world()[0]
	w2.add_player(Vector2(50, 50))
	Snapshot.new(w2).apply(data)
	var again := w2.drones.filter(func(d): return d.kind == "runner")[0] as Drone
	check(is_equal_approx(again.runner.equity.share(w2.ledger.local), stake), "a save keeps the hero's share of the cart (its Runner component, through JSON)")
	check(w2.drones.all(func(d): return (d.runner != null) == (d.kind == "runner")), "and someone who is not a runner has none")
