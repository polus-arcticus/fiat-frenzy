## Windowed screenshots of books (Shelf, BookBox, the book errands, Books): a street box, the doom wizard's blanket, the
## wizard's card with the town's library, a reader's card with their collage, and the bag with books in it.
##   godot --path . --script tools/capture_books.gd -- <output dir>
extends CaptureTool


func _run() -> void:
	await _frames(20)
	var w: World = game.world
	w.player.make_needless()
	game.advance(2.0)
	var tent: Machine = w.machine_of(game.scenario.cast.tent)
	var near := w.boxes.duplicate()
	near.sort_custom(func(a, b): return a.pos.distance_squared_to(tent.pos) < b.pos.distance_squared_to(tent.pos))
	var box: BookBox = near[0]
	_stand(box.pos + box.front * 2.0 + box.front.orthogonal() * 0.6, box.pos, 1.2)
	await _shot("1_box", 90)
	var at := tent.pos + tent.front * 9.0
	var wizard := w.add_stall("book_stall", at, tent.front, 5.0)
	w.arrivals.append(w.machine_of(wizard))
	w.arrivals.append(wizard)
	wizard.aloof = true  # (stands for the picture)
	for n in range(0, 100, 3):
		wizard.books_read.append(Shelf.id(n))
	game.advance(0.5)
	_stand(at + tent.front * 4.2 + tent.front.orthogonal() * 0.8, at, 1.0)
	await _shot("2_wizard", 90)
	var side := tent.front.orthogonal()
	for k in [1.0, -1.0]:
		_stand(at + tent.front * 3.4 + side * 1.6 * k, at + side * 1.5 * k, 0.9)
		await _shot("2_pitch_%s" % ("left" if k > 0.0 else "right"), 40)
	_stand(wizard.pos + tent.front * 3.0, wizard.pos, 1.3)
	await _shot("3_wizard_card", 40)
	var reader: Drone = w.drones.filter(func(d): return d.kind == "runner")[0]
	reader.aloof = true
	reader.books_read = [Shelf.id(0), Shelf.id(3), Shelf.id(8), Shelf.id(21), Shelf.id(44), Shelf.id(45), Shelf.id(61), Shelf.id(90)]
	reader.education = reader.books_read.size() * Shelf.POINTS
	reader.book = Shelf.id(63)
	_stand(reader.pos + Vector2(0, 3.0), reader.pos, 1.3)
	await _shot("4_reader_card", 40)
	for n in [3, 17, 42, 63, 88]:
		w.player.carry.add(Shelf.id(n), 1)
	game.interaction.open_player()
	await _shot("5_bag", 30)
	quit()
