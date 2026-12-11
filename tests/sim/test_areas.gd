## Sim tests: areas (Areas) and the wasteman's compost toilet: what a working business does to the ground round it. Gardens near
## him get more from their compost; passers-by who go by his pretty street carry more, which is money from outside and is
## counted so; none of it while his toilet is wrecked.
extends TestCase


func _garden_world() -> Array:
	var w := World.new(false)
	var near := w.machine_of(w.add_garden("grain", Vector2(10, 0), Vector2(0, 1)))
	var far := w.machine_of(w.add_garden("grain", Vector2(200, 0), Vector2(0, 1)))
	var toilet := w.machine_of(w.add_stall("compost_toilet", Vector2(0, 0), Vector2(0, 1), 5.0))
	return [w, near, far, toilet]


func test_the_wasteman_is_a_chosen_worker_and_makes_compost() -> void:
	var row := Workers.row("compost_toilet")
	check(not row.is_empty() and row.get("chosen", false) and row.group == "services", "a worker for a tent, only ever chosen")
	check(not "compost_toilet" in Workers.default_roles(), "and not one a town grows by itself")
	var def := Catalog.machine("compost_toilet")
	check(def.item == "compost" and def.inputs == {"leftovers": 3} and Catalog.item("compost").price > 0.0, "he makes compost, of leftovers, at $%.2f" % Catalog.item("compost").price)
	check(Catalog.keeper_of("compost_toilet") == "Wasteman", "his keeper is called a wasteman")


func test_gardens_in_his_area_need_less_compost() -> void:
	var s := _garden_world()
	var w: World = s[0]
	var near: Machine = s[1]
	var far: Machine = s[2]
	w.areas.step(Areas.EVERY)
	check(is_equal_approx(near.compost_bonus, 0.5) and far.compost_bonus == 0.0, "the garden in range has the bonus (%.1f), the far one none" % near.compost_bonus)
	for g in [near, far]:
		g.input.add("leftovers", 2)
		g.output.take(g.item, g.output.count(g.item))
		g._compost()
	check(near.output.count(near.item) == 1 and near.input.count("leftovers") == 0, "two leftovers make a crop there, not three")
	check(far.output.count(far.item) == 0 and far.input.count("leftovers") == 2, "and nothing at the one out of his reach")
	s[3].working = false
	w.areas.step(Areas.EVERY)
	check(near.compost_bonus == 0.0, "a wrecked toilet does nothing")


func test_a_pretty_street_makes_passers_by_carry_more_and_it_is_counted() -> void:
	var s := _garden_world()
	var w: World = s[0]
	var d := w.passersby.arrive("district", Vector2(-40, 0), Vector2(40, 0))
	var brought := w.ledger.brought
	var wallet := d.wallet
	d.pos = Vector2(-40, 0)
	w.passersby._go(d, 0.1)
	check(not d.pleased and d.wallet == wallet, "far from it, nothing")
	d.pos = Vector2(5, 3)
	w.passersby._go(d, 0.1)
	var extra := d.wallet - wallet
	check(d.pleased and extra > 0.0 and absf(extra - wallet * 0.25) <= 0.05, "by it they carry a quarter more (%.2f on %.2f)" % [extra, wallet])
	check(is_equal_approx(w.ledger.brought - brought, extra), "all of it money from outside: counted as brought")
	w.passersby._go(d, 0.1)
	check(is_equal_approx(d.wallet - wallet, extra), "and only once")
	check(Fixtures.accounted(w), "the money still adds up")
	s[3].working = false
	var e := w.passersby.arrive("district", Vector2(-40, 0), Vector2(40, 0))
	e.pos = Vector2(5, 3)
	var before := e.wallet
	w.passersby._go(e, 0.1)
	check(e.wallet == before, "a wrecked toilet leaves them as they were")


func test_a_crowd_in_summary_passes_by_it_too() -> void:
	var s := _garden_world()
	var w: World = s[0]
	var before := w.passersby.prettified
	w.passersby._pass_through("district", Vector2(-60, 0), Vector2(60, 0))
	check(w.passersby.prettified > before, "one whose way runs by it carries more (%.2f)" % (w.passersby.prettified - before))
	var was := w.passersby.prettified
	w.passersby._pass_through("district", Vector2(-60, 90), Vector2(60, 90))
	check(w.passersby.prettified == was, "one whose way keeps clear does not")


func test_a_town_with_a_wasteman_keeps_itself_going() -> void:
	var w := World.new(false)
	var city := Fixtures.grown_atom(w)
	city.residence.tents_cap = Atom.size() + 1
	w.lodging.add_tent(city, "compost_toilet")
	w.lodging.arrive(city)
	w.begin_play()
	Fixtures.fund(w, "atom")
	Fixtures.run(w, int(Clock.DAY_SECONDS) * 20)
	var down := w.events.filter(func(e): return "collapsed" in e).size()
	var toilet: Machine = w.machines.filter(func(m): return m.kind == "compost_toilet")[0]
	check(down == 0 and Fixtures.accounted(w), "twenty days: %d collapses, and the money adds up" % down)
	check(toilet.crafted_total >= 1, "he has made %d compost" % toilet.crafted_total)
