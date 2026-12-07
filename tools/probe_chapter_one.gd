## Headless probe of chapter 1: builds the story's chapter 1 world, runs two simulated minutes and prints who is housed, which
## stands are mended and which lessons are open. No window.
##   godot --headless --path . --script tools/probe_chapter 1.gd
extends SceneTree


func _initialize() -> void:
	var sc := Scenario.new(StoryGround.load_tiles())
	sc.chapter = StoryChapters.GETTING_BY
	var w := sc.build()
	w.add_player(sc.start, 0.0, ChapterGettingBy.KIT)
	print("built; start ", sc.start, " ring ", sc.market_city.pos)
	var who := func(role: String) -> Drone: return sc.cast.get(role)
	w.quests.book.words.merge(ChapterGettingBy.words(w))
	w.quests.book.add(QuestBook.TUTORIAL, ChapterGettingBy.entry(who))
	for t in 1200:
		w.tick(0.1)
	print("housed ", w.lodging.housed(sc.market_city).map(w.lodging.role_of))
	for d in w.lodging.housed(sc.market_city):
		var m := w.machine_of(d)
		if m != null and m != sc.market_city:
			print(m.kind, " working ", m.working, " wallet ", snappedf(d.wallet, 0.01))
	var way := sc.roads.route(sc.start, sc.market_city.pos)
	var worst := 0.0  # the farthest any point of the walk is from a fire (a cold bar lasts about 50 s: 70 m at a walk)
	for p in way:
		var near := 1e9
		for f in sc.route_fires:
			near = minf(near, f.pos.distance_to(p))
		worst = maxf(worst, near)
	print("walk ", snappedf(Geo.length(way), 1.0), " m, ", sc.route_fires.size(), " fires, farthest from a fire ", snappedf(worst, 1.0), " m")
	print("runners ",w.drones.filter(func(d): return d.runner != null).size())
	print("open ", w.quests.open(QuestBook.TUTORIAL).map(func(o): return o.key))
	quit()
