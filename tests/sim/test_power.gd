## Sim tests: power (SolarPanel, Phone): the solar panel the electronics bench builds at its fifth level, put down in the
## street, a socket for the hero's phone while the sun is up.
extends TestCase


func _world() -> World:
	var w := World.new()
	w.add_player(Vector2.ZERO).make_needless()
	w.loadout.receive(Phone.ITEM)
	return w


func test_a_solar_panel_is_built_at_the_benchs_fifth_level_and_put_down() -> void:
	var item := Catalog.item("solar_panel")
	check(item.use() == "place" and item.price > Catalog.item(Phone.ITEM).price, "a panel is put down, and dearer than the phone: $%.2f" % item.price)
	check(Catalog.machine("electronics_bench").ladder.opening("solar_panel") == 5, "opened by the bench's level 5")


func test_a_panel_put_down_is_a_socket_by_day() -> void:
	var w := _world()
	w.player.carry.add("solar_panel", 1)
	var r := w.placing.place("solar_panel", Vector2(3, 0), Vector2(0, 1))
	check(r.ok and w.panels.size() == 1 and w.player.carry.count("solar_panel") == 0 and w.arrivals.has(w.panels[0]), "out of the bag, and the views are told (%s)" % r.text)
	var panel := w.panels[0]
	check(not w.phone.outlet_near(Vector2.ZERO).is_finite(), "nothing to plug into at the hero's feet")
	w.player.pos = panel.port_pos() + Vector2(0, 0.5)
	check(w.phone.outlet_near(w.player.pos) == panel.port_pos(), "its socket stands on its front")
	check(w.phone.plug_in().ok, "and by day the phone plugs in")
	w.clock.time = (Clock.NIGHT_FROM + 0.05) * Clock.DAY_SECONDS
	check(not w.phone.outlet_near(w.player.pos).is_finite(), "after dark there is nothing there")
	w.tick(0.1)
	check(not w.phone.plugged, "and a phone plugged in is pulled out when the sun goes")


func test_a_panel_is_solid_and_keeps_its_room() -> void:
	var w := _world()
	w.player.carry.add("solar_panel", 2)
	w.placing.place("solar_panel", Vector2(3, 0))
	check(not w.placing.can_place("solar_panel", Vector2(4, 0)), "no second panel beside it: %s" % w.placing.why_not("solar_panel", Vector2(4, 0)))
	check(w.zones.solids_in(w.player.zone).size() > 0, "and people keep out of it")


func test_a_charge_bank_is_crafted_of_batteries_and_a_panel() -> void:
	var w := _world()
	check(Catalog.item(Phone.BANK).gear, "a bank is gear: it takes a loadout slot")
	check(not w.crafting.can_craft(Phone.BANK) and not w.crafting.craft(Phone.BANK).ok, "nothing to make it of")
	w.player.carry.add("battery", 2)
	check(not w.crafting.can_craft(Phone.BANK), "two batteries are not enough")
	w.player.carry.add("solar_panel", 1)
	var r := w.crafting.craft(Phone.BANK)
	check(r.ok and w.player.gear.count(Phone.BANK) == 1 and w.player.carry.count("battery") == 0 and w.player.carry.count("solar_panel") == 0, "the parts go in and a bank is in the loadout (%s)" % r.text)
	check(w.crafting.parts_text(Phone.BANK) == "2 batteries and 1 solar panel", "it says what it takes: %s" % w.crafting.parts_text(Phone.BANK))


func test_banks_make_the_phone_last_charge_and_recover() -> void:
	var plain := _world()
	var banked := _world()
	banked.player.gear.add(Phone.BANK, 1)
	check(banked.phone.banks() == 1 and plain.phone.banks() == 0, "one bank, and none")
	for w in [plain, banked]:
		w.clock.time = (Clock.NIGHT_FROM + 0.05) * Clock.DAY_SECONDS  # (after dark: no sun to charge by)
		w.phone.charge = 1.0
	Fixtures.run(plain, 150.0, true)  # (not so long that the night is over)
	Fixtures.run(banked, 150.0, true)
	var lost_plain: float = 1.0 - plain.phone.charge
	var lost_banked: float = 1.0 - banked.phone.charge
	check(lost_banked > 0.0 and is_equal_approx(lost_banked * 2.0, lost_plain), "a bank doubles how long a battery lasts: %.3f lost against %.3f" % [lost_banked, lost_plain])
	for w in [plain, banked]:
		w.clock.time = 0.1 * Clock.DAY_SECONDS  # (day)
		w.phone.charge = 0.2
	Fixtures.run(plain, 120.0, true)
	Fixtures.run(banked, 120.0, true)
	check(plain.phone.charge < 0.2 and banked.phone.charge > 0.2, "and by day it charges itself, where a plain one only runs down: %.3f against %.3f" % [banked.phone.charge, plain.phone.charge])
	var at_outlet := _world()
	at_outlet.player.gear.add(Phone.BANK, 1)
	at_outlet.phone.charge = 0.0
	at_outlet.phone.mains = func(_at): return [Vector2(1, 0)]
	at_outlet.phone.plug_in()
	Fixtures.run(at_outlet, Phone.CHARGE_SECONDS * 0.5 + 2.0, true)
	check(at_outlet.phone.charge >= 1.0, "and at an outlet it fills in half the time")


func _bench_world() -> World:
	var w := World.new()  # (a hero with needs: it is their hunger that pays)
	w.add_player(Vector2.ZERO)
	w.loadout.receive(Phone.ITEM)
	var d := w.add_stall("electronics_bench", Vector2(10, 0), Vector2(0, 1))
	w.player.pos = w.machine_of(d).pedal_pos()
	w.phone.charge = 0.2
	return w


func test_the_dealers_pedal_machine_charges_a_phone_for_hunger_and_wants_a_bike() -> void:
	var w := _bench_world()
	check(w.phone.pedal_near(w.player.pos).is_finite(), "the electronics dealer has a pedal machine beside the bench")
	check(not w.phone.start_pedalling().ok and not w.phone.pedalling, "with no bike in the loadout: %s" % w.phone.why_not_pedal())
	w.player.gear.add("old_bike", 1)
	check(w.phone.start_pedalling().ok and w.phone.pedalling, "with a bike they get on")
	w.player.bars.hunger = 3.0
	var hunger := 3.0
	var charge := w.phone.charge
	for i in 100:
		w.tick(0.1)
	var gained: float = w.phone.charge - charge
	check(is_equal_approx(gained, 10.0 / Phone.PEDAL_SECONDS), "it charges in %d s, faster than an outlet (%.3f in 10 s)" % [Phone.PEDAL_SECONDS, gained])
	var lost: float = hunger - w.player.bars.hunger
	var usual := 10.0 / float(Drone.BARS.hunger.seconds)
	check(lost > usual * (1.0 + Phone.PEDAL_HUNGER) - 0.01, "and costs hunger %d times as fast: %.3f lost in 10 s against %.3f" % [1 + int(Phone.PEDAL_HUNGER), lost, usual])


func _pedal_for(w: World, seconds: int) -> void:
	for i in seconds:
		w.player.bars.warmth = 1.0  # (the cold would have the test hero down)
		w.player.bars.thirst = 1.0
		w.tick(1.0)


func test_pedalling_stops_when_full_tired_or_away() -> void:
	var w := _bench_world()
	w.player.gear.add("old_bike", 1)
	w.player.bars.hunger = 3.0
	w.phone.start_pedalling()
	_pedal_for(w, int(Phone.PEDAL_SECONDS) + 5)
	check(w.phone.charge > 0.98 and not w.phone.pedalling, "full: it stops (charge %.3f, then the standby wears it down a little)" % w.phone.charge)
	w.phone.charge = 0.2
	w.player.bars.hunger = Phone.TIRED + 0.001
	check(w.phone.start_pedalling().ok, "just able to")
	_pedal_for(w, 5)
	check(not w.phone.pedalling and w.player.bars.hunger < Phone.TIRED + 0.001, "too hungry: it stops")
	check(not w.phone.start_pedalling().ok, "and they won't get on again: %s" % w.phone.why_not_pedal())
	w.player.bars.hunger = 3.0
	w.phone.start_pedalling()
	w.player.pos += Vector2(6, 0)
	w.tick(0.1)
	check(not w.phone.pedalling, "walking off ends it")


func test_a_save_keeps_the_panels() -> void:
	var w := _world()
	w.player.carry.add("solar_panel", 1)
	w.placing.place("solar_panel", Vector2(3, 0), Vector2(1, 0))
	var data = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var w2 := World.new()
	w2.add_player(Vector2.ZERO)
	Snapshot.new(w2).apply(data)
	check(w2.panels.size() == 1 and w2.panels[0].pos == Vector2(3, 0) and w2.panels[0].front == Vector2(1, 0), "put down again where it was, facing as it did")
