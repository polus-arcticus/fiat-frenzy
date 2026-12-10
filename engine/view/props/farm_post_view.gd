## VIEW. The post at a farm's edge (OsmFarms): a signboard on two legs saying what grows there and how much ground it has,
## where its produce will be handed over. It only reads the map's farm.
class_name FarmPostView
extends Node3D

const WOOD := Color(0.45, 0.33, 0.24)
const BOARDS := {"grain": Color(0.85, 0.70, 0.32), "cotton": Color(0.88, 0.88, 0.82), "fruit": Color(0.82, 0.30, 0.32), "wood": Color(0.55, 0.42, 0.28), "coffee_beans": Color(0.42, 0.28, 0.2)}


func setup(farm: Dictionary) -> FarmPostView:
	name = "FarmPost_%d" % int(farm.id)
	position = Ground.at(farm.post)
	var front: Vector2 = farm.front
	rotation.y = atan2(-front.x, -front.y)
	for x in [-0.55, 0.55]:
		Look.box(self, Vector3(0.09, 1.5, 0.09), Vector3(x, 0.75, 0), WOOD)
	Look.box(self, Vector3(1.35, 0.6, 0.07), Vector3(0, 1.35, 0), BOARDS.get(farm.crop, Color(0.5, 0.48, 0.44)))  # (mining ground: no crop: grey)
	Look.box(self, Vector3(0.6, 0.4, 0.5), Vector3(1.0, 0.2, 0.1), WOOD.lightened(0.25))  # a crate for its produce
	Look.label3d(self, OsmFarms.sign_of(farm), Vector3(0, 2.2, 0), 28, 30.0)
	return self
