## Sim tests: a farm's crop (Crops, Crop): its stages, the farmer's work on it (Fieldwork), the harvest, compost, the level 2
## tractor, a town in summary, and saving.
extends TestCase


## A farm of `plots` growing `item`, with a depot, nobody else about; its farmer fed and warm for good unless `needs`.
func _farm(item := "grain", plots := 1, needs := false) -> Array:
	var w := World.new()
	w.add_bottle_depot(Vector2(30, 0))
	var farmer := w.add_farm(item, Vector2.ZERO, Vector2(0, 1), plots)
	farmer.needless = not needs
	w.begin_play()
	return [w, farmer, w.machine_of(farmer)]


## `m` runs until `harvests` more harvests are in, its work done for it as it comes. The stages it went through, in order,
## with the seconds in each.
func _grow(m: Machine, harvests := 1) -> Array:
	var seen: Array = []
	var until := m.crop.harvests + harvests
	for i in int(Crops.seconds(m.item) * harvests * 2):
		if m.crop.harvests >= until:
			break
		var id: String = m.crop.now(m).id
		if seen.is_empty() or seen[-1][0] != id:
			seen.append([id, 0])
		seen[-1][1] += 1
		m.crop.do_work(m, 1000.0)
		m.step(1.0)
	return seen


func test_every_crop_is_sound_data() -> void:
	for item in Crops.TABLE:
		var row := Crops.of(item)
		var stages: Array = row.stages
		check(Catalog.item(item) != null and row.name != "" and row.note != "" and row.days > 0.0, "%s: a known item, named, saying how time is squeezed" % item)
		check(is_equal_approx(stages.reduce(func(a, s): return a + float(s.share), 0.0), 1.0), "%s: its stages' shares are the whole year" % item)
		check(stages.all(func(s): return s.name != "" and s.when != "" and s.fact != "" and s.says != "" and FieldView.LOOKS.has(s.look)), "%s: every stage has a name, a time, a fact, a farmer's line and a look" % item)
		check(stages.all(func(s): return not s.has("work") or (s.job != "" and s.tool != "" and s.work > 0.0)), "%s: work says what it is and what the tractor carries" % item)
		check(stages.filter(func(s): return s.get("harvest", false)).size() == 1 and stages[-1].get("harvest", false) and stages[0].id == "sow", "%s: sown first, harvested last" % item)
		check(Catalog.machine(item + "_farm") != null, "%s has a farm" % item)


func test_the_stages_pass_in_order_and_in_proportion() -> void:
	for item in Crops.TABLE:
		var m: Machine = _farm(item)[2]
		var total := Crops.seconds(item)
		var seen := _grow(m)
		var stages: Array = Crops.of(item).stages
		check(seen.map(func(s): return s[0]) == stages.map(func(s): return s.id), "%s: %s" % [item, seen.map(func(s): return s[0])])
		check(range(stages.size()).all(func(i): return absf(seen[i][1] - stages[i].share * total) <= 2.0), "%s: each as long as its share (%s)" % [item, seen])
		check(m.crop.harvests == 1 and m.crop.stage == 0, "%s: then it is sown again" % item)


func test_a_long_step_grows_a_crop_as_many_short_ones_do() -> void:
	for item in ["grain", "wood", "coffee_beans"]:
		var a := _farm(item)[2] as Machine
		var b := _farm(item)[2] as Machine
		var year := Crops.seconds(item) * 2.5  # (the farmer's work is done as it comes in both)
		for i in int(year / 10.0):
			a.crop.do_work(a, 1000.0)
			a.step(10.0)
		var left := year - int(year / 10.0) * 10.0
		b.crop.work = 1e9  # (every stage's work is done in advance: only time passes)
		b.step(year - left)
		check(a.crop.harvests >= 1 and absi(a.crop.harvests - b.crop.harvests) <= 1, "%s: one long step brings in the harvests the short ones did (%d, %d)" % [item, a.crop.harvests, b.crop.harvests])


func test_a_stage_with_work_waits_for_it() -> void:
	var s := _farm()
	var m: Machine = s[2]
	var had := m.stock()
	for i in int(Crops.seconds("grain") * 2):
		m.step(1.0)
	check(m.crop.stage == 0 and m.stock() == had and m.crop.work_left(m) > 0.0, "unsown, nothing grows, however long")
	m.crop.do_work(m, m.crop.work_needed(m))
	m.step(1.0)
	check(m.crop.now(m).id == "tiller", "sown, it comes up at once, its time long past")
	m.working = false
	var at := m.crop.time
	m.step(30.0)
	check(m.crop.time == at, "and nothing grows while the stand is wrecked")


func test_the_harvest_comes_in_whole_and_compost_adds_to_it() -> void:
	for item in Crops.TABLE:
		var m: Machine = _farm(item)[2]
		var per_harvest := m.crop.yield_of(m)
		check(per_harvest == (15 if item == "grain" else 10) and m.capacity() == per_harvest * 2, "%s: %d a plot, on a shelf for two harvests" % [item, per_harvest])
		check(m.stock() == per_harvest, "%s: a new farm opens with last year's on the shelf" % item)
		m.output.take(item, m.stock())
		var most := 0
		while m.crop.harvests == 0:
			most = maxi(most, m.stock())
			m.crop.do_work(m, 1000.0)
			m.step(1.0)
		check(most == 0 and m.stock() == per_harvest, "%s: nothing till the harvest, then all of it (%d)" % [item, m.stock()])
		m.output.take(item, m.stock())
		var per: int = Catalog.COMPOST[item]
		m.input.add("leftovers", per + 1)
		m.step(1.0)
		check(m.stock() == 1 and m.input.count("leftovers") == 1, "%s: every %d of compost make one more, any time of the year (%d make one, one left over)" % [item, per, per + 1])
		m.output.add(item, m.capacity() - m.stock())
		m.input.add("leftovers", per)
		m.step(1.0)
		check(m.stock() == m.capacity() and m.input.count("leftovers") == per + 1, "%s: on a full shelf it waits" % item)



func test_what_the_shelf_cannot_hold_waits_in_the_field() -> void:
	var m: Machine = _farm()[2]
	for i in int(Crops.seconds("grain") * 3):
		m.crop.do_work(m, 1000.0)
		m.step(1.0)
	check(m.stock() == m.capacity() and m.crop.harvests == 1, "the shelf fills (%d, %d harvests)" % [m.stock(), m.crop.harvests])
	check(m.crop.standing == m.crop.yield_of(m) and m.crop.now(m).get("harvest", false), "the next crop stands in the field, and nothing is sown over it (%d)" % m.crop.standing)
	check(m.crafted_total == m.crop.yield_of(m), "only what is in is counted (%d)" % m.crafted_total)
	m.output.take("grain", 5)
	m.step(1.0)
	check(m.stock() == m.capacity() and m.crop.standing == m.crop.yield_of(m) - 5, "as some is sold, as much comes in")
	m.output.take("grain", m.stock())
	m.step(1.0)
	check(m.crop.standing == 0 and m.stock() == m.crop.yield_of(m) - 5 and m.crop.harvests == 2 and m.crop.stage == 0, "the rest comes in, and it is sown again")


func test_a_ripe_crop_is_left_standing_while_the_stall_is_full() -> void:
	var s := _farm()
	var w: World = s[0]
	var farmer: Drone = s[1]
	var m: Machine = s[2]
	farmer.needless = false
	farmer.bars = Fixtures.bars(1.0, 1.0, 1.0)
	m.output.add("grain", m.capacity())
	m.crop.stage = Crops.of("grain").stages.size() - 1
	m.crop.time = m.crop.duration(m)
	for i in 100:
		m.step(1.0)
	check(m.crop.held(m) and not m.crop.wants_work(m) and not w.needs.demands(farmer).has("field"), "nobody cuts it")
	check(m.crop.work == 0.0 and m.crop.standing == 0 and m.crop.now(m).get("harvest", false), "it stands ripe")
	m.output.take("grain", 1)
	check(not m.crop.held(m) and w.needs.demands(farmer).has("field"), "once something sells, the farmer goes out to cut it")


## `w` runs in full for `seconds`.
func _live(w: World, seconds: float) -> void:
	for i in int(seconds / 0.1):
		w.tick(0.1)


func test_the_farmer_does_the_work_in_the_field() -> void:
	var s := _farm()
	var w: World = s[0]
	var farmer: Drone = s[1]
	var m: Machine = s[2]
	farmer.needless = false
	farmer.bars = Fixtures.bars(1.0, 1.0, 1.0)
	check(w.needs.demands(farmer).has("field"), "an unsown field is on their mind")
	var furthest := 0.0
	var spells := 0
	for i in 1200:
		w.tick(0.1)
		if farmer.job.get("for", "") == "field":
			spells += 1
			furthest = maxf(furthest, farmer.pos.distance_to(m.pos))
	check(m.crop.work_left(m) == 0.0 or m.crop.stage > 0, "within two minutes the seed is in (%.0f s of work left)" % m.crop.work_left(m))
	check(spells > 0 and furthest > 3.0, "walked out over the land to do it (%.1f m)" % furthest)
	check(not w.needs.demands(farmer).has("field"), "and while it grows there's nothing to do")


func test_needs_come_before_the_crop() -> void:
	var s := _farm()
	var w: World = s[0]
	var farmer: Drone = s[1]
	farmer.needless = false
	farmer.bars = Fixtures.bars(0.1, 1.0, 1.0)
	var wants := w.needs.demands(farmer)
	check(wants.find("food") >= 0 and wants.find("food") < wants.find("field"), "hungry, they eat first (%s)" % [wants])


func test_a_collapsed_farmer_brings_no_harvest() -> void:
	var s := _farm()
	var w: World = s[0]
	var farmer: Drone = s[1]
	var m: Machine = s[2]
	farmer.needless = false
	farmer.bars = Fixtures.bars(0.0, 1.0, 1.0)
	w.rescue.go_down(farmer)
	_live(w, 120.0)
	check(m.crop.stage == 0 and m.crop.work == 0.0, "nobody sows")


func test_a_tractor_does_the_work_four_times_as_fast() -> void:
	var m: Machine = _farm("grain", 4)[2]
	var by_hand := m.crop.work_needed(m)
	var shelf := m.capacity()
	var rate := m.rate_per_min
	Fixtures.raise(m)
	check(is_equal_approx(m.crop.work_needed(m), by_hand / 4.0), "level 2: %.0f s of work for what took %.0f" % [m.crop.work_needed(m), by_hand])
	check(m.capacity() >= shelf and m.rate_per_min >= rate and m.products() == ["grain"], "and it grows the same crop")


func test_a_town_in_summary_works_its_fields() -> void:
	var s := _farm("grain", 2)
	var w: World = s[0]
	var farmer: Drone = s[1]
	var m: Machine = s[2]
	farmer.needless = false
	Fixtures.hero_elsewhere(w)
	farmer.bars = Fixtures.bars(1.0, 1.0, 1.0)
	for i in int(Crops.seconds("grain") * 1.2):
		farmer.bars = Fixtures.bars(1.0, 1.0, 1.0)  # (fed: this is about the work)
		w.tick(1.0)
	check(m.crop.harvests >= 1, "a harvest comes in while the hero is away (%d)" % m.crop.harvests)


func test_the_crop_is_saved_with_its_farm() -> void:
	var s := _farm("cotton", 2)
	var w: World = s[0]
	var m: Machine = s[2]
	for i in 500:
		m.crop.do_work(m, 1000.0)
		m.step(1.0)
	m.crop.do_work(m, 5.0)
	var before := [m.crop.stage, m.crop.time, m.crop.work, m.crop.harvests, m.stock()]
	var data: Dictionary = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var again := World.new()
	Snapshot.new(again).apply(data)
	var farm: Machine = again.machines.filter(func(x): return x.uid == m.uid)[0]
	var after := [farm.crop.stage, farm.crop.time, farm.crop.work, farm.crop.harvests, farm.stock()]
	check(after == before and before[0] > 0, "with the crop where it was (%s, was %s)" % [after, before])
