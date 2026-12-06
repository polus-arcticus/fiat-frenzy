## Sim tests: the upgrade rooms (see Banks, BankBranches): which buildings of a tile have a way up, going up and coming down
## again, and fitting the gun earned at the bench.
extends TestCase


## A tile's map: a street along the south of the tile's middle, and the given buildings, each a square [x, y, side, extra].
func _map(squares: Array, banks := []) -> Dictionary:
	var mid := TileKey.rect(Fixtures.tile_key()).get_center()
	var buildings: Array = []
	for i in squares.size():
		var s: Array = squares[i]
		var c := mid + Vector2(s[0], s[1])
		var h: float = s[2] * 0.5
		var pts := [c.x - h, c.y - h, c.x + h, c.y - h, c.x + h, c.y + h, c.x - h, c.y + h]
		buildings.append({"id": i + 1, "poly": pts}.merged(s[3]))
	return {"buildings": buildings, "roads": [{"pts": [mid.x - 100.0, mid.y + 30.0, mid.x + 100.0, mid.y + 30.0]}],
		"banks": banks.map(func(p): return [mid.x + p.x, mid.y + p.y])}


func test_a_bank_has_a_door_on_the_wall_by_the_street() -> void:
	var map := _map([[0, 0, 10, {"kind": "yes", "bank": true}], [40, 0, 30, {"kind": "office"}]])
	var doors := BankBranches.of(map, Fixtures.tile_key())
	var mid := TileKey.rect(Fixtures.tile_key()).get_center()
	check(doors.size() == 1 and doors[0].name == "bank" and doors[0].building == 1, "the building tagged a bank, not the bigger office")
	check(doors[0].at.is_equal_approx(mid + Vector2(0, 5)) and doors[0].facing.is_equal_approx(Vector2(0, 1)), "on the wall that faces the street")


func test_a_bank_mapped_as_a_point_is_the_building_it_is_in() -> void:
	var map := _map([[0, 0, 10, {"kind": "yes"}], [40, 0, 30, {"kind": "yes"}]], [Vector2(1, 1)])
	var doors := BankBranches.of(map, Fixtures.tile_key())
	check(doors.size() == 1 and doors[0].building == 1, "the one round the point")


func test_with_no_bank_the_largest_offices_do() -> void:
	var map := _map([[-40, 0, 10, {"kind": "commercial"}], [0, 0, 20, {"kind": "office"}], [40, 0, 30, {"kind": "apartments"}]])
	var doors := BankBranches.of(map, Fixtures.tile_key())
	check(doors.size() == 1 and doors[0].name == "offices" and doors[0].building == 2, "the largest commercial or office building, whatever else is bigger")
	check(BankBranches.of(_map([[0, 0, 10, {"kind": "house"}]]), Fixtures.tile_key()).is_empty(), "and with neither, no door")


func test_the_map_keeps_the_banks_and_asks_for_them() -> void:
	check("node[\"amenity\"=\"bank\"]" in TileSource.query(Fixtures.tile_key(), "land"), "bank points are asked for with the land")
	var district := {"buildings": [], "roads": [], "squares": [], "bounds": [0, 0, 0, 0]}
	var frame := MapFrame.tile(Fixtures.tile_key())
	var at := frame.lat_lon(frame.rect.get_center())
	OsmImport.add_land(district, {"elements": [{"type": "node", "id": 1, "lat": at[0], "lon": at[1], "tags": {"amenity": "bank"}}]}, frame)
	check(district.banks.size() == 1 and Vector2(district.banks[0][0], district.banks[0][1]).distance_to(frame.rect.get_center()) < 1.0, "and kept, in the tile's metres")


func test_up_to_the_room_and_back_down() -> void:
	var w := World.new()
	w.add_player(Vector2(10, 12))
	var door := {"at": Vector2(10, 10), "facing": Vector2(0, 1), "name": "bank", "building": 1}
	w.banks.build([door], Rect2(0, 0, 400, 400))
	check(w.banks.door_near(w.player.pos) == door and not w.banks.inside(), "at the door")
	var to := w.banks.enter(door)
	check(w.banks.inside() and w.player.zone == Banks.ZONE and w.player.pos == to and w.zones.zone_for(to, "district") == Banks.ZONE, "up: in the room, a zone of its own")
	check(w.heating.is_warm(to), "it is warm up there")
	check(not w.banks.exit_near(to) and w.banks.exit_near(w.banks.room.exit), "the way out is at the lift door")
	var data = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var w2 := World.new()
	w2.add_player(Vector2.ZERO)
	w2.banks.build([door], Rect2(-800, -800, 1200, 1200))  # (the world has grown a tile: the room stands elsewhere)
	Snapshot.new(w2).apply(data)
	w2.banks.settle()
	check(w2.banks.inside() and w2.player.pos == w2.banks.room.enter, "saved up there, loaded in the room wherever it is now")
	check(w2.banks.leave() == Vector2(10, 12) and not w2.banks.inside(), "and down again to where they went in")


func test_the_bench_is_where_the_earned_gun_is_fitted() -> void:
	var w := World.new()
	w.add_player(Vector2.ZERO)
	w.banks.build([{"at": Vector2(10, 10), "facing": Vector2(0, 1), "name": "bank", "building": 1}], Rect2(0, 0, 400, 400))
	var bench := w.banks.benches[0]
	check(w.banks.bench_near(bench + Vector2(0, 2.0)) and not w.banks.bench_near(w.banks.room.enter), "a bench in the room, across from the way in")
	w.gun.gift(w.add_person(Vector2(5, 0), 0.0), 200.0)
	check(w.gun_tree.fit() == "gun_smg" and w.gun_tree.held == "gun_smg", "and the gun earned is fitted")


func test_a_world_with_no_branch_has_no_room() -> void:
	var w := World.new()
	w.add_player(Vector2.ZERO)
	w.banks.build([], Rect2(0, 0, 400, 400))
	check(w.banks.room.is_empty() and w.banks.benches.is_empty() and not w.banks.exit_near(Vector2.ZERO), "nothing laid out")
