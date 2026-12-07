## Sim tests: the tiers above a stand (TierLooks): a committed stall for each food and drink trade at tiers 4 to 6 (Stalls),
## each wider and finer than the one before, and a truck for every trade at tiers 7 to 9 (Trucks), each with more out in front;
## all of them built of many parts and kept to a sensible space, and a look told by its name.
extends TestCase


# How many parts a model is built of, and the box they fill.
func _measure(look: String) -> Dictionary:
	var holder := Node3D.new()
	TierLooks.build(holder, look)
	var parts := 0  # what it is built of: its corners in hundreds (a Kit merges every piece into one mesh)
	var meshes := 0
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	var queue: Array = [holder]
	while not queue.is_empty():
		var n: Node = queue.pop_back()
		queue.append_array(n.get_children())
		if n is MeshInstance3D:
			meshes += 1
			parts += (n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 10
			var box: AABB = n.mesh.get_aabb()
			for corner in 8:
				var p: Vector3 = n.transform * box.get_endpoint(corner)
				lo = lo.min(p)
				hi = hi.max(p)
	holder.free()
	return {"parts": parts, "meshes": meshes, "size": hi - lo, "lo": lo, "hi": hi}


func test_every_trade_has_a_truck_that_stays_near_its_stall() -> void:
	for kind in Trucks.KINDS:
		var last := 0
		for tier in range(Trucks.FIRST, Trucks.LAST + 1):
			var m := _measure(TierLooks.name_of(kind, tier))
			check(m.meshes <= 10, "%s at tier %d is a few meshes (its one body, and the odd old bike), not a node a box: %d" % [kind, tier, m.meshes])
			check(m.parts > 30 and m.parts >= last, "%s at tier %d is built of boxes and more, and no less than the tier below: %d" % [kind, tier, m.parts])
			check(m.size.x < 11.0 and m.size.z < 8.0 and m.hi.y < 5.0 and m.lo.y > -0.1, "%s at tier %d is no bigger than a lorry and its tables: %s" % [kind, tier, m.size])
			last = m.parts


func test_the_food_and_drink_trades_have_stalls_that_grow_more_committed() -> void:
	for kind in Stalls.KINDS:
		var last := 0
		var wide := 0.0
		for tier in range(Stalls.FIRST, Stalls.LAST + 1):
			var m := _measure(TierLooks.name_of(kind, tier))
			check(m.meshes == 1 and m.parts > 3 and m.parts > last,"%s at tier %d has more to it than the tier below: %d" % [kind, tier, m.parts])
			check(m.size.x > wide and m.size.x < 8.0 and m.size.y < 4.5, "and is wider, but still a stall: %s" % [m.size])
			last = m.parts
			wide = m.size.x


func test_a_look_is_a_tier_by_its_name() -> void:
	check(TierLooks.kind_of("bakery_t5") == "bakery" and TierLooks.tier_of("bakery_t5") == 5, "kind and tier come out of the name")
	check(TierLooks.kind_of("water_stand_t9") == "water_stand" and TierLooks.tier_of("water_stand_t9") == 9, "a kind with an underscore too")
	check(TierLooks.kind_of("hostel") == "" and TierLooks.tier_of("bake_shop") == 0 and not TierLooks.has("bake_shop"), "other looks are not")
	check(TierLooks.has("bakery_t6") and TierLooks.has("bakery_t8") and not TierLooks.has("bakery_t3") and not TierLooks.has("bakery_t10"), "a model for tiers 4 to 9")
	check(TierLooks.has("tent_t7") and not TierLooks.has("tent_t5") and not TierLooks.has("thrift_stall_t4"), "and only where one is drawn: stalls for food and drink, trucks for all")


func test_the_first_stands_are_each_their_own_trade_s_and_one_mesh() -> void:
	var seen := []
	for kind in Stands.KINDS:
		var holder := Node3D.new()
		var kit := Kit.new(holder)
		Stands.build(kit, kind)
		var mi := kit.bake("Stand")
		check(holder.get_child_count() >= 1 and mi != null and mi.mesh.get_aabb().size.x < 4.0 and mi.mesh.get_aabb().size.y < 4.2, "%s's stand is a mesh no bigger than a stall: %s" % [kind, mi.mesh.get_aabb().size if mi != null else "none"])
		var verts: int = (mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		check(verts not in seen, "%s's stand is not the same shape as another trade's (%d corners)" % [kind, verts])
		seen.append(verts)
		check(Stands.TRADES[kind].words != "" and TierLooks.kind_of(kind + "_t4") == kind, "and says what it does")
		holder.free()
