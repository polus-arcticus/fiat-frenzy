## Headless probe: can a hero with nothing live by hauling? A scripted hero in the atom grown without its runner (no gun, no cash, a heel of bread and a bottled water) forages the bins, hands bottles in, drinks at the tap, hauls water and leftovers to the stands for the runner's fee, buys bread and warms at the fire, for six days; it reports what she earned, her worst bars and her spells down. (Every leg takes its real walking time.)
##   godot --headless --path . --script tools/probe_hauler.gd
extends SceneTree
# A scripted hero with nothing: forages and hauls, eats, drinks. Does she live, and what does she earn?
var w: World
func at(p: Vector2) -> void:
	var d := w.player.pos.distance_to(p)
	wait(d / 4.5 + 1.0)
	w.player.pos = p + Vector2(1, 0)
func bin(kind: String) -> WasteBin:
	for b in w.bins:
		if b.kind == kind and b.zone == "atom":
			return b
	return null
func stand(kind: String) -> Machine:
	for m in w.machines:
		if m.kind == kind and m.zone == "atom":
			return m
	return null
func wait(s: float) -> void:
	for i in int(s / 0.5):
		w.tick(0.5)
func _initialize() -> void:
	w = World.new()
	var city := Atom.seed(w, "atom", Vector2.ZERO)
	Atom.grow(w, city, -1, ["runner"])
	w.add_player(Vector2.ZERO, 0.0)
	w.player.carry.counts = {"bread": 1, "bottled_water": 1}
	w.begin_play()
	Fixtures.fund(w, "atom")
	w.player.pos = w.fires[0].pos + Vector2(1, 0)  # (warm, while the town opens)
	w.player.zone = "atom"
	wait(200.0)
	var days := 6
	var t_end := w.clock.time + days * Clock.DAY_SECONDS
	var worst := {"hunger": 1.0, "thirst": 1.0, "warmth": 1.0}
	var task := 0
	var delivered := 0
	var starved := 0
	var log := []
	var day_mark := w.clock.time
	var fire: BarrelFire = w.fires[0]
	while w.clock.time < t_end:
		var p := w.player
		for k in worst:
			worst[k] = minf(worst[k], p.bars[k])
		if p.care != "":
			starved += 1
			wait(30.0)
			continue
		# needs first
		if p.bars.thirst < 0.5:
			at(bin("fountain").pos); w.foraging.drink(bin("fountain")); wait(5.0)
		if p.bars.hunger < 0.5:
			var bk := stand("bakery")
			at(bk.pos)
			if bk.output.count("bread") > 0 and w.ledger.player_cash >= bk.price_of("bread"):
				w.commerce.buy(bk, "bread")
			if p.carry.count("bread") > 0:
				w.commerce.consume("bread")
			wait(5.0)
		if p.bars.warmth < 0.5:
			at(fire.pos); wait(20.0)
		# work
		match task % 3:
			0:
				at(bin("fountain").pos)
				w.commerce.take_from(bin("fountain"), "water")
				at(stand("water_stand").pos)
				var r := w.commerce.deliver(stand("water_stand"), "water")
				if r.ok: delivered += 1
			1:
				at(bin("organics").pos)
				w.commerce.take_from(bin("organics"), "leftovers")
				at(stand("bakery").pos)
				var r2 := w.commerce.deliver(stand("bakery"), "leftovers")
				if r2.ok: delivered += 1
			2:
				at(bin("recycling").pos)
				w.commerce.take_from(bin("recycling"), "recyclables")
				at(w.bottle_depots[0].pos)
				w.foraging.hand_in(w.bottle_depots[0])
		task += 1
		wait(8.0)
		if w.clock.time - day_mark >= Clock.DAY_SECONDS:
			day_mark = w.clock.time
			log.append("day cash $%.2f  hunger %.2f thirst %.2f warm %.2f  delivered %d  bread=%d" % [w.ledger.player_cash, p.bars.hunger, p.bars.thirst, p.bars.warmth, delivered, p.carry.count("bread")])
	print("PROBE ", "\n".join(log))
	print("PROBE worst ", worst, " down-spells ", starved, " deliveries ", delivered, " hauled ", w.commerce.hauled, " cash $", snappedf(w.ledger.player_cash, 0.01))
	print("PROBE collapses ", w.events.filter(func(e): return "collapse" in e).size(), " accounted ", Fixtures.accounted(w))
	quit()
