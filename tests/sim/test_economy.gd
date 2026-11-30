## Sim tests: economy. Each test_* method is run by tests/run.gd, which reseeds the RNG before it.
extends TestCase


func test_price_rule_per_craft() -> void:
	note("price rule, one craft at a time, with real inputs")
	var m := Machine.new("bakery", "", Vector2.ZERO, true, false)
	m.output.caps["bread"] = 20  # (a buffer of 2: a tenth of it)
	m.input.caps["leftovers"] = 100
	m.input.add("leftovers", 100)
	var p0 := m.price
	var floor := 2.0 * Catalog.base_price("leftovers")
	check(is_equal_approx(m.floor_price(), floor) and is_equal_approx(p0, floor), "bread's floor is its inputs: 2 leftovers at $%.2f" % Catalog.base_price("leftovers"))
	m.craft()
	check(is_equal_approx(m.price, p0 + m.tick) and m.stock() == 1, "empty output: price up one tick, unit made")
	m.craft()
	check(is_equal_approx(m.price, p0 + m.tick) and m.stock() == 2, "a little stock in the output (under a tenth): price holds")
	m.craft()
	check(m.stock() == 3 and is_equal_approx(m.price, p0), "a tenth left over (2 of 20 before it): price down one tick")
	m.output.add("bread", 17)
	m.craft()
	check(is_equal_approx(m.price, p0) and m.stock() == 20, "output full: no unit made, and the price stays at its floor")
	m.craft()
	check(is_equal_approx(m.price, p0), "never below the input cost")
	var before := m.input.count("leftovers")
	m.output.take("bread", 3)
	m.craft()
	check(m.input.count("leftovers") == before - 2, "a craft consumes the recipe's inputs")
	m.input.take("leftovers", 1000)
	var made := m.crafted_total
	m.craft()
	check(m.crafted_total == made, "with an input missing nothing is made")
	m.receive("leftovers", 4, 12.0)
	check(is_equal_approx(m.floor_price(), 24.0), "a dear delivery raises the floor: 2 leftovers at $12 is $24")
	m.output.take("bread", 3)
	m.craft()
	check(m.price >= 24.0, "and the next craft lifts the price to it")
func test_lemonade_needs_water_and_leftovers() -> void:
	note("lemonade: water from the fountain, and leftovers (the fruit) from the bins")
	var m := Machine.new("lemonade_stand", "", Vector2.ZERO, true, false)
	var floor := Catalog.base_price("water") + Catalog.base_price("leftovers")
	check(m.recipe == {"water": 1, "leftovers": 1} and is_equal_approx(m.floor_price(), floor), "the recipe, and a floor of their worth ($%.2f)" % floor)
	m.input.take("leftovers", 99)
	var made := m.crafted_total
	m.craft()
	check(m.crafted_total == made, "no leftovers, no lemonade")
	m.receive("leftovers", 2, 0.75)
	var water_before := m.input.count("water")
	var left_before := m.input.count("leftovers")
	m.craft()
	check(m.crafted_total == made + 1, "with both it makes a glass")
	check(m.input.count("water") == water_before - 1 and m.input.count("leftovers") == left_before - 1, "using one of each")


func test_a_small_town_runs() -> void:
	note("a small town: every business trades")
	var w := World.new()
	Fixtures.grown_atom(w, "t")
	w.add_player(Vector2(0, -20), 0.0).make_needless()  # (out in the cold three days, the hero would be carried off and robbed)
	w.begin_play()
	Fixtures.fund(w, "t")
	w.gun.invest(w.drone(w.machines.filter(func(m): return m.kind == "bakery")[0].owner), 30.0)
	Fixtures.run(w, int(Clock.DAY_SECONDS) * 3)
	var s := w.machines.map(func(m): return "%s %d" % [m.kind, m.sold_total])
	note("    sold: %s | player cash %.2f" % [s, w.ledger.player_cash])
	note("    prices now: %s" % [w.machines.map(func(m): return "%s %.2f (floor %.2f)" % [m.kind, m.price, m.floor_price()])])
	# The food and drink stands: the tent city's beds are free, and the thrift stall and the camp sell to the hero only.
	var food := w.machines.filter(func(m): return Catalog.class_of(m.item) in Drone.eaten_classes())
	check(food.size() == 2 and food.all(func(m): return m.sold_total > 0), "bakery and lemonade both did trade")
	check(w.ledger.player_cash > 0.0, "the player's share of the bakery paid out")
	check(is_equal_approx(w.total_money(), w.ledger.printed), "money is conserved over three days")
	check(w.machines.all(func(m): return m.price >= m.floor_price() - 0.0001), "no price ever fell below its input cost")
