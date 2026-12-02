## What victory gardens do to a grown atom, and what the atom's sources give against what its shops use, in summary, for a
## stretch of days. The hero funds it once. Gardeners are chosen the way the hero chooses them, tent by tent (Lodging), and take
## the tents of the thrift seller and the camp keeper first (an atom holds eight); any more are extra tents, so extra mouths.
## Allotment land is laid beside the town for them: this is about the economy, not the site.
##   godot --headless --path . --script tools/probe_gardens.gd -- [days=60] [grain=0] [fruit=0] [loaf] [lemonade] [watch]
##   grain, fruit  how many gardeners of each
##   loaf          the bakery levelled up and set to grain loaves
##   lemonade      the water stand levelled up and set to lemonade
##   watch         a line every five days: the shops, the people and the gardens
## Prints, per resource, what the town's sources make a day and what its shops took, and the collapses.
extends SceneTree

const ZONE := "atom"
const FREED := ["thrift_stall", "scrap_camp"]


func _arg(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return fallback


func _initialize() -> void:
	var days := _arg("days", "60").to_int()
	var roles: Array = []
	for crop in ["grain", "fruit"]:
		for i in _arg(crop, "0").to_int():
			roles.append(crop + "_gardener")
	var w := World.new(false)
	var city := Atom.seed(w, ZONE, Vector2.ZERO)
	var freed := mini(roles.size(), FREED.size())
	Atom.grow(w, city, -1, FREED.slice(0, freed))
	city.residence.tents_cap += maxi(0, roles.size() - freed)
	w.begin_play()
	w.farms = []
	for i in roles.size():
		w.farms.append({"kind": "allotment", "crop": "grain", "post": city.pos + Vector2(26.0 * (i + 1), 14.0), "front": Vector2(0, -1), "plots": 1})
	var gardens: Array[Machine] = []
	for role in roles:
		w.lodging.add_tent(city, role)
		var d := w.lodging.arrive(city)
		if d == null:
			print("nobody came for %s: %s" % [role, w.lodging.why_not(city, role)])
			continue
		gardens.append(w.machine_of(d))
	Fixtures.fund(w, ZONE)
	var bakery := _shop(w, "bakery")
	var water := _shop(w, "water_stand")
	if "loaf" in OS.get_cmdline_user_args():
		Fixtures.raise(bakery)
		bakery.make("grain_bread")
	if "lemonade" in OS.get_cmdline_user_args():
		Fixtures.raise(water)
		water.make("lemonade")
	Fixtures.hero_elsewhere(w)
	w.zones.active = ["elsewhere"] as Array[String]
	var made_before := {}
	for m in w.zones.machines_in(ZONE):
		made_before[m] = m.crafted_total
	var down := 0
	var seen := 0
	var steps := int(Clock.DAY_SECONDS)
	for day in days:
		for s in steps:
			w.tick(1.0)
		for i in range(seen, w.events.size()):
			if "collapsed" in w.events[i] or "goes down" in w.events[i]:
				down += 1
				if down <= 6:
					print("  down on day %d: %s" % [day + 1, w.events[i]])
		seen = w.events.size()
		if (day + 1) % 5 == 0 and "watch" in OS.get_cmdline_user_args():
			var hungry := w.zones.drones_in(ZONE).filter(func(d): return d.bars.hunger < 0.3).size()
			print("  day %2d: %d people; bakery shelf %d, owner $%.1f, sold %d; water shelf %d; %d under 0.3 hunger; down %d; fruit shelves %s" % [day + 1,
				w.zones.drones_in(ZONE).size(), bakery.stock(), w.drone(bakery.owner).wallet, bakery.sold_total, water.stock(), hungry, down,
				gardens.filter(func(g): return g.item == "fruit").map(func(g): return g.stock())])
	var minutes := days * Clock.DAY_SECONDS / 60.0
	print("PROBE %d days, %s; bakery on %s, water stand on %s" % [days, roles, bakery.item, water.item])
	for kind in WasteBin.KINDS:
		var bins: Array = w.zones.bins_in(ZONE).filter(func(b): return b.kind == kind and b.source != "litter")
		var made := 0.0
		for b: WasteBin in bins:
			made += b.per_minute(w.zones.heads_in(ZONE)) * minutes
		print("  source %-9s makes %6.1f a day; bins hold %s of %s now" % [kind, made / days, bins.map(func(b): return b.output.count(b.item)), bins.map(func(b): return b.output.caps[b.item])])
	for m in w.zones.machines_in(ZONE):
		var crafts: int = m.crafted_total - int(made_before[m])
		var took := ""
		for raw in m.recipe:
			took += " %s %.1f/day" % [raw, float(crafts) * m.recipe[raw] / days]
		print("  %-14s made %6.1f %s a day,%s; sold %d in all, price $%.2f" % [m.display_name(), float(crafts) / days, m.item, took if not took.is_empty() else " no inputs", m.sold_total, m.price])
	print("  gardens: %s; gardeners have %s; shelves %s" % [gardens.map(func(g): return "%s %d" % [g.item, g.crafted_total]), gardens.map(func(g): return "$%.1f" % w.drone(g.owner).wallet), gardens.map(func(g): return g.stock())])
	print("  collapses: %d" % down)
	quit()


func _shop(w: World, kind: String) -> Machine:
	for m in w.zones.machines_in(ZONE):
		if m.kind == kind:
			return m
	return null
