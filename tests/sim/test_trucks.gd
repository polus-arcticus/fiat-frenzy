## Sim tests: the fourth-tier looks (Trucks): every trade has one, each is built of many parts and stays inside a sensible
## space round the stall it replaces, and a look is named and told apart by its "_t4".
extends TestCase


func test_every_trade_has_a_truck_that_stays_near_its_stall() -> void:
	for kind in Trucks.KINDS:
		var holder := Node3D.new()
		Trucks.build(holder, kind)
		var parts := 0
		var lo := Vector3(INF, INF, INF)
		var hi := Vector3(-INF, -INF, -INF)
		var queue: Array = [holder]
		while not queue.is_empty():
			var n: Node = queue.pop_back()
			queue.append_array(n.get_children())
			if n is MeshInstance3D:
				parts += 1
				var box: AABB = n.mesh.get_aabb()
				for corner in 8:
					var p: Vector3 = n.transform * box.get_endpoint(corner)
					lo = lo.min(p)
					hi = hi.max(p)
		check(parts > 25, "%s is built of boxes and more: %d" % [kind, parts])
		check(hi.x - lo.x < 9.0 and hi.z - lo.z < 4.5 and hi.y < 5.0 and lo.y > -0.1, "%s is no bigger than a short lorry: %s" % [kind, hi - lo])
		holder.free()
	check(Trucks.has(Trucks.name_of("bakery")) and not Trucks.has("bakery") and not Trucks.has("hostel_t4"), "a look is a truck's by its name")
