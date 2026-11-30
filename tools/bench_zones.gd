## Headless benchmark: how the sim's cost grows with the number of working markets (each a grown atom, funded and trading:
## eight people, five businesses), all in one zone, a zone each, and a zone each with only the first running.
##   godot --headless --path . --script tools/bench_zones.gd
extends SceneTree

const WARM := 1200    # ticks of half a second: ten minutes to get trading
const TICKS := 3000   # ticks of a tenth, timed
const APART := 120.0  # metres between markets


func _build(n: int, mode: String) -> World:
	var w := World.new(false)
	var zones: Array[String] = []
	for k in n:
		var zone := "atom" if mode == "one zone" else "atom%d" % k
		var city := Atom.seed(w, zone, Vector2(k * APART, 0))
		Atom.grow(w, city, -1)
		if not zone in zones:
			zones.append(zone)
	w.begin_play()
	for zone in zones:
		Fixtures.fund(w, zone)
	if mode == "fenced":
		w.zones.active = [zones[0]] as Array[String]
	return w


func _initialize() -> void:
	print("markets  mode        people  businesses  ms a 0.1 s tick  sales while warming up")
	for n in [1, 4, 8, 16]:
		for mode in ["one zone", "zone each", "fenced"]:
			var w := _build(n, mode)
			for i in WARM:
				w.tick(0.5)
			var sold := 0
			for m in w.machines:
				sold += m.sold_total
			var from := Time.get_ticks_usec()
			for i in TICKS:
				w.tick(0.1)
			print("%7d  %-10s %7d  %10d  %15.3f  %22d" % [n, mode, w.drones.size(), w.machines.size(), (Time.get_ticks_usec() - from) / 1000.0 / TICKS, sold])
	quit()
