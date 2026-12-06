## Sim tests: how people look and what they are called: an outfit for each trade (Outfits), ways of walking on the same rig
## (Gaits), passersby dressed as what they are, and surnames that began as the trade (Names).
extends TestCase


func test_everyone_is_dressed_for_what_they_do() -> void:
	var w := World.new()
	var city := Fixtures.grown_atom(w)
	var worn := {}
	for d in w.lodging.housed(city):
		worn[w.lodging.role_of(d)] = Outfits.of(d, w)
	var wanted := {"tent": "tent", "bottle_depot": "attendant", "first_aid": "medic", "runner": "runner", "water_stand": "lemonade",
		"bakery": "bakery", "thrift_stall": "thrift", "scrap_camp": "camp", "electronics_bench": "electronics", "book_stall": "wizard"}
	check(worn.keys().all(func(r): return worn[r] == wanted.get(r)) and worn.size() == wanted.size(), "the atom's ten, each in their trade's clothes: %s" % [worn])
	check(wanted.keys().all(func(r): return RoleLooks.outfit(r) == wanted[r]), "and the same on the tent screen before they come")
	var idle := w.add_person(Vector2.ZERO)
	check(Outfits.of(idle, w) == "" and DroneView.MODELS.has(idle.kind), "someone out of work is as their model comes")
	check(Passersby.LOOKS.all(func(look): return Outfits.TABLE.has(look) and DroneView.GAIT_OF.has(look) and Gaits.TABLE.has(DroneView.GAIT_OF[look])), "every kind of passerby has clothes and a walk")


func test_the_same_person_looks_the_same_and_people_differ() -> void:
	var picks := {}
	for i in 200:
		picks[Outfits.key("tourist", "t#%d" % i)] = true
	check(Outfits.key("tourist", "t#7") == Outfits.key("tourist", "t#7") and picks.size() > 40, "by their uid: %d different tourists in 200" % picks.size())
	var model := Outfits.model("tourist", "t#7")
	var skeleton: Skeleton3D = model.find_child("Skeleton3D", true, false)
	check(skeleton.get_children().any(func(c): return c is BoneAttachment3D), "what they carry is pinned to their bones")
	var anim: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
	Gaits.add_to(anim, skeleton)
	check(Gaits.TABLE.keys().all(func(c): return anim.has_animation("gait/%s" % c)) and anim.has_animation("Walk"), "with the new walks beside the model's own")
	var stroll := anim.get_animation("gait/Stroll")
	check(stroll.loop_mode == Animation.LOOP_LINEAR and stroll.get_track_count() == 13, "each moving the whole rig, round and round")
	check(Gaits.rate("gait/Stroll", 1.4) == 1.0 and Gaits.rate("gait/Stroll", 9.0) < 1.5 and Gaits.rate("Walk", 9.0) == 1.0, "hurried a little for the quick, the labourer's walk as it is")
	model.free()


func test_a_trade_s_surnames_go_to_some_who_follow_it() -> void:
	for trade in Names.TRADES:
		var called := 0
		var theirs: Array = Names.TRADES[trade].map(func(e): return e[0])
		for i in 400:
			var name := Names.of("n#%d" % i, trade)
			if theirs.any(func(s): return name.ends_with(" " + s)):
				called += 1
		check(called > 160 and called < 260, "%s: about half are called after it (%d of 400)" % [trade, called])
	check(Names.of("n#3", "bakery") == Names.of("n#3", "bakery") and Names.of("n#3") == Names.of("n#3", "nobody"), "the same every time; no trade, an ordinary name")
	check(Names.meaning("Ilse Piekarz") == "Piekarz is Polish for baker." and Names.meaning("Ilse Nowhere") == "", "and the card can say what it meant: %s" % Names.meaning("Ilse Piekarz"))
	var w := World.new()
	var bakers := 0
	for i in 40:
		var d := w.add_vendor("bakery", Vector2(i * 5, 0))
		bakers += 1 if Names.meaning(d.label) != "" else 0
	check(bakers > 8, "bakers in town carry them (%d of 40)" % bakers)
