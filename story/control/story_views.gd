## CONTROLLER (construction only). The views of the story's own set pieces, laid out by the scenario: the bank's lift and the
## room it goes to, Mr. Nobody's house, the bank's security gate, the dressing of the two shops, and what sets Mr. Nobody
## apart. (Everything else in the world is drawn by WorldViews, which goes first.)
class_name StoryViews
extends RefCounted

const PIN_AT := Vector3(-0.02, 1.34, -0.2)  # on his left lapel: you only notice it close up


static func spawn(parent: Node, world: World, scenario: Scenario) -> void:
	for view in parent.get_children():
		if view is DroneView and view.drone == world.cast.sage:
			view.go_bare()  # he is not a thing with bars
			view.wear(Emblem.new(), PIN_AT)
	parent.add_child(StationFrontView.new().setup(scenario.district))
	parent.add_child(StationHallView.new().setup())
	parent.add_child(StationConcourseView.new().setup())
	for door in world.portals.all:  # (the one way through is the story's lift)
		parent.add_child(LiftView.new().setup(door))
	if not scenario.lift.is_empty():
		parent.add_child(UpgradeRoomView.new().setup(scenario.lift, world.gun_tree))
	if not scenario.sage_house.is_empty():
		parent.add_child(SageHouseView.new().setup(scenario.sage_house))
	if not scenario.ecb_gate.is_empty():
		parent.add_child(SecurityGateView.new().setup(world, scenario.ecb_gate))
	if scenario.cast.has("skate_shop"):
		parent.add_child(SkateShopView.new().setup(scenario.skate_shop, world.machine_of(scenario.cast.skate_shop)))
	if scenario.cast.has("bike_shop"):
		parent.add_child(ShopView.new().setup(scenario.bike_shop, world.machine_of(scenario.cast.bike_shop)))
