## What a recycling center does to a grown atom: its depot's sorting line raised to level 2 (as if the hero had paid for it), and
## the town run on its own in summary for a stretch of days. Prints what the line sorted, what the bench and the camp made of it,
## the scrap used, and the collapses.
##   godot --headless --path . --script tools/probe_sorting.gd -- [days=60] [raw]
##   raw   leave the sorting line at level 1, for comparison
extends SceneTree

const ZONE := "atom"


func _initialize() -> void:
	var days := 60
	for a in OS.get_cmdline_user_args():
		if a.begins_with("days="):
			days = a.substr(5).to_int()
	var w := World.new(false)
	Fixtures.grown_atom(w, ZONE)
	w.begin_play()
	Fixtures.fund(w, ZONE)
	var line: Machine = w.zones.machines_in(ZONE).filter(func(m): return m.kind == "recycling_center")[0]
	var bench: Machine = w.zones.machines_in(ZONE).filter(func(m): return m.kind == "electronics_bench")[0]
	var camp: Machine = w.zones.machines_in(ZONE).filter(func(m): return m.kind == "scrap_camp")[0]
	w.drone(line.owner).wallet += 100.0
	w.ledger.printed += 100.0
	if not ("raw" in OS.get_cmdline_user_args()):
		Fixtures.raise(line)
	Fixtures.hero_elsewhere(w)
	w.zones.active = ["elsewhere"] as Array[String]
	var down := 0
	var seen := 0
	for day in days:
		for s in int(Clock.DAY_SECONDS):
			w.tick(1.0)
		for i in range(seen, w.events.size()):
			if "collapsed" in w.events[i] or "goes down" in w.events[i]:
				down += 1
		seen = w.events.size()
	print("PROBE %d days, sorting line at level %d, bench %s, camp %s" % [days, line.level, "sorted" if bench.sorted else "raw", "sorted" if camp.sorted else "raw"])
	print("  line: %d sorted, shelf %s, scrap in store %d; its owner (the fund) has $%.2f" % [line.crafted_total, Catalog.SORTED.map(func(k): return line.output.count(k)), line.input.count("scrap"), w.drone(line.owner).wallet])
	print("  bench: %d made (%s), store %s; camp: %d made, store %s" % [bench.crafted_total, bench.item, bench.input.counts, camp.crafted_total, camp.input.counts])
	print("  scrap bins hold %s; collapses %d" % [w.zones.bins_in(ZONE).filter(func(b): return b.kind == "garbage").map(func(b): return b.output.count("scrap")), down])
	quit()
