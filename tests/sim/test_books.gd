## Sim tests: books and education (Shelf, BookBox, the book errands, Books): the doom wizard who sells them, reading each
## title once for its points, swapping at the street boxes, what the hero can do with one, and that a save keeps it all.
extends TestCase


# The atom (its doom wizard among it) with a book box by it. Returns the world, funded and playing.
func _town() -> World:
	var w := World.new(false)
	var city := Fixtures.grown_atom(w)
	w.add_book_box(city.pos + Vector2(12, 6), Vector2(0, -1), [Shelf.id(0), Shelf.id(1)], "atom#box0")
	w.begin_play()
	Fixtures.fund(w, "atom")
	return w


func test_the_shelf_is_a_hundred_books_worth_a_level() -> void:
	var seen := {}
	for title in Shelf.TITLES:
		seen[title] = true
	check(seen.size() == Shelf.size(), "%d titles, none twice" % Shelf.size())
	check(Shelf.size() * Shelf.POINTS == Shelf.LEVELS[0], "all of them make the first level exactly: %d points" % Shelf.LEVELS[0])
	check(Shelf.level(Shelf.LEVELS[0] - 1) == 0 and Shelf.level(Shelf.LEVELS[0]) == 1 and Shelf.level(Shelf.LEVELS[1]) == 2, "and the levels are ten times each")


func test_a_town_with_a_wizard_buys_reads_and_swaps_and_still_keeps_itself_going() -> void:
	var w := _town()
	Fixtures.run(w, int(Clock.DAY_SECONDS) * 20)
	var readers := w.drones.filter(func(d): return d.books_read.size() >= 5)
	check(readers.size() >= 5, "%d of %d have read five or more: %s" % [readers.size(), w.drones.size(), w.drones.map(func(d): return d.books_read.size())])
	check(w.drones.all(func(d): return d.education == d.books_read.size() * Shelf.POINTS), "points for each title, once")
	check(w.drones.all(func(d): return d.books_read.all(func(item): return d.books_read.count(item) == 1)), "and none read twice")
	var wizard: Drone = w.drones.filter(func(d): return w.profession_of(d) == "Doom wizard")[0]
	var stall := w.machine_of(wizard)
	check(stall.sold_total > w.drones.size(), "the wizard goes on selling: %d books" % stall.sold_total)
	var down := w.events.filter(func(e): return "collapsed" in e).size()
	check(down == 0 and Fixtures.accounted(w), "and nobody went down for it: %d collapses" % down)


func test_a_book_comes_after_everything_else() -> void:
	var w := World.new(false)
	var d := w.add_person(Vector2.ZERO)
	w.begin_play()
	d.bars = Fixtures.bars(1.0, 1.0, 1.0)
	check(not "read" in w.needs.demands(d), "nothing to read, no reading")
	d.book = Shelf.id(3)
	check(w.needs.demands(d).back() == "read", "with a book and nothing else to want, they read: %s" % [w.needs.demands(d)])
	d.bars = Fixtures.bars(0.1, 1.0, 1.0)
	check(w.needs.demands(d)[0] != "read", "hungry, food first: %s" % [w.needs.demands(d)])


func test_a_book_is_kept_open_at_the_page_and_counts_once() -> void:
	var w := World.new(false)
	var d := w.add_person(Vector2.ZERO)
	w.begin_play()
	d.book = Shelf.id(3)
	var errand := w.logistics.errand("read")
	var spells := 0
	while not d.book in d.books_read and spells < 10:
		var job := errand.job(d)
		while not errand.work(d, job, 1.0):
			pass
		spells += 1
	check(spells == ceili(ReadErrand.TIME / ReadErrand.SPELL) and d.reading == 0.0, "read over %d sittings" % spells)
	check(d.education == Shelf.POINTS and not errand.wants(d), "worth %d points, and not read again" % Shelf.POINTS)


func test_a_finished_book_is_swapped_for_a_new_one() -> void:
	var w := World.new(false)
	var d := w.add_person(Vector2.ZERO)
	var box := w.add_book_box(Vector2(5, 0), Vector2(0, 1), [Shelf.id(0), Shelf.id(1)])
	w.begin_play()
	var errand := w.logistics.errand("swap")
	check(errand.job(d).is_empty(), "with no book there is nothing to swap")
	d.book = Shelf.id(0)
	check(errand.job(d).is_empty(), "nor while they are on one")
	d.books_read = [Shelf.id(0)]
	var job := errand.job(d)
	check(job.get("item") == Shelf.id(1), "finished: for the one they haven't read")
	errand.complete(d, job)
	check(d.book == Shelf.id(1) and box.held.has(Shelf.id(0)) and box.held.size() == 2, "theirs left in its place")
	d.books_read = [Shelf.id(0), Shelf.id(1)]
	check(errand.job(d).is_empty(), "a box with nothing new, and no one selling: they keep it")


func test_the_hero_takes_leaves_and_gives_books() -> void:
	var w := World.new()
	var bin := w.add_bin("recycling", Vector2.ZERO)
	var box := w.add_book_box(Vector2(1, 0))
	var d := w.add_person(Vector2(2, 0))
	var hero := w.add_player(Vector2.ZERO)
	w.begin_play()
	hero.zone = bin.zone
	var books := w.books
	check(books.bin_near() == bin and books.take_from_bin(bin).ok and books.held() == 1 and bin.books == 0, "a book out of the recycling")
	check(books.bin_near() == null, "and no more there for now")
	Fixtures.run(w, int(WasteBin.BOOK_EVERY) + 5, true)
	check(bin.books == 1, "until someone throws another out")
	var first: String = books.titles()[0]
	check(books.leave_in_box(box).ok and box.held == [first] and books.held() == 0, "left in the box")
	d.aloof = false
	check(books.take_from_box(box).ok and books.titles() == [first], "taken out again")
	check(books.can_give(d) and books.give(d).ok and d.book == first and books.held() == 0, "and given to someone to read")
	books.take_from_bin(bin)
	check(not books.can_give(d), "who wants no other while they are on it")
	d.books_read = [first]
	d.aloof = true
	var second: String = books.titles()[0]
	if second != first:
		check(books.give(d).ok and second in d.books_read and books.titles() == [first], "one who keeps their post reads it at once, and hands the last back")


func test_the_hero_buys_a_title_off_the_blanket() -> void:
	var w := World.new()
	var wizard := w.add_stall("book_stall", Vector2.ZERO, Vector2(0, 1), 5.0)
	var hero := w.add_player(Vector2(1, 0))
	w.begin_play()
	var stall := w.machine_of(wizard)
	hero.zone = stall.zone
	stall.output.add(BookBuyErrand.ITEM, 1)
	w.ledger.player_cash = 10.0
	var sold := w.commerce.buy(stall, BookBuyErrand.ITEM)
	check(sold.ok and w.books.held() == 1 and hero.carry.count(BookBuyErrand.ITEM) == 0, "a book with a title: %s" % sold.text)


func test_a_level_waits_on_an_education() -> void:
	var w := World.new(false)
	Fixtures.grown_atom(w)
	w.begin_play()
	var r: Drone = w.drones.filter(func(d): return d.kind == "runner")[0]
	r.runner.rank.level = 2
	r.runner.rank.ordered_to = 2
	check(w.levels.lacks_education(r) == 0, "no level asks for education yet")
	var next: LevelDef = Runner.LADDER.next(2)
	next.education = 1  # (the rule is kept for later: made to ask here, for the test only)
	w.levels.give(r, 500.0)
	check(w.levels.lacks_education(r) == 1 and not r.runner.rank.ordered(), "one that does waits on an elementary education")
	r.education = Shelf.LEVELS[0]
	check(w.levels.lacks_education(r) == 0, "and a hundred books give it")
	next.education = 0


func test_a_save_keeps_the_boxes_and_what_people_read() -> void:
	var landing := Fixtures.tile_landing()
	var w := Fixtures.grown_tile(landing)
	w.begin_play()
	check(w.boxes.size() > 0, "a tile has %d book boxes" % w.boxes.size())
	var box := w.boxes[0]
	box.held = [Shelf.id(7), Shelf.id(9)]
	var d: Drone = w.drones[0]
	d.education = 4
	d.books_read = [Shelf.id(1), Shelf.id(2)]
	d.book = Shelf.id(5)
	var data = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var w2 := TileLanding.new(landing.key, Fixtures.tile_district(), landing.lat, landing.lon).build()
	check(w2.boxes.map(func(b): return b.pos) == w.boxes.map(func(b): return b.pos), "built again, they stand where they did")
	Snapshot.new(w2).apply(data)
	check(w2.boxes.size() == w.boxes.size() and w2.boxes[0].held == box.held, "and hold the same books")
	var d2 := w2.thing(d.uid) as Drone
	check(d2.education == 4 and d2.books_read == d.books_read and d2.book == d.book, "and people remember what they read")
	data.lists.erase("boxes")  # (a save from before there were any)
	var w3 := TileLanding.new(landing.key, Fixtures.tile_district(), landing.lat, landing.lon).build()
	var fresh := w3.boxes.size()
	Snapshot.new(w3).apply(data)
	check(w3.boxes.size() == fresh and fresh == w.boxes.size(), "an older save still gets its %d boxes" % fresh)
