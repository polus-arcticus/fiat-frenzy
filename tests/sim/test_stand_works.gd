## Sim tests: every first-level stand's works (StandWorks) show what the stand is really doing (Machine.making).
extends TestCase


func test_each_works_only_while_its_stand_can_make() -> void:
	for look in StandWorks.LOOKS:
		var m := Machine.new(look, "", Vector2.ZERO, true, false)
		m.input.counts.clear()  # (a new stand has a couple of crafts' worth in)
		var works := StandWorks.of(look).setup(m)
		var stores := Lockers.new().setup(m)
		var raw: String = m.recipe.keys()[0]
		check(not works.running and not stores.shows(raw) and not works.shows_goods() and not stores.shows(m.item), "%s with nothing: still, and nothing to see" % look)
		for r in m.recipe:
			m.input.add(r, m.recipe[r])
		works.show_now(0.1)
		stores.show_now()
		stores.show_now()
		check(works.running and stores.shows(raw), "%s with its materials: at work, and they show" % look)
		m.output.add(m.item, m.capacity())
		works.show_now(0.1)
		stores.show_now()
		check(not works.running and stores.shows(m.item) and (works.goods.is_empty() or works.shows_goods()), "%s with a full shelf: stopped, its goods out" % look)
		m.output.take(m.item, 1)
		m.working = false
		works.show_now(0.1)
		stores.show_now()
		check(not works.running, "%s wrecked: still" % look)
		works.free()
		stores.free()


func test_a_container_to_each_material() -> void:
	for two in [["water_stand", "lemonade", ["water", "fruit"]], ["thrift_stall", "coat", ["scrap", "cotton"]]]:
		var m := Machine.new(two[0], "", Vector2.ZERO, true, false)
		check(Lockers.of(m).map(func(c): return c.out) == [false, true], "%s at first: one in, one out" % two[0])
		Fixtures.raise(m)
		m.make(two[1])
		m.input.counts.clear()
		var found := Lockers.of(m)
		check(found.map(func(c): return c.item) == two[2] + [two[1]] and found[0].at.x > 0.0 and found[1].at.x > 0.0 and found[2].at.x < 0.0, "making %s: in on the left for %s, out on the right" % [two[1], two[2]])
		var stores := Lockers.new().setup(m)
		m.input.add(two[2][1], 1)
		stores.show_now()
		check(stores.shows(two[2][1]) and not stores.shows(two[2][0]), "each shows its own")
		stores.free()
