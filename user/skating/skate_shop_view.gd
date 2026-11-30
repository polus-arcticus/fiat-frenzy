## VIEW. The skate shop's room (ShopRoomView), next to the bike shop: decks hung along the walls, and a stack of boards by the
## counter with the price.
class_name SkateShopView
extends ShopRoomView

const DECKS: Array[Color] = [
	Color(0.9, 0.45, 0.2), Color(0.25, 0.55, 0.75), Color(0.85, 0.25, 0.35), Color(0.3, 0.7, 0.45),
	Color(0.95, 0.8, 0.25), Color(0.55, 0.35, 0.7), Color(0.2, 0.2, 0.25),
]


func setup(layout: Dictionary, m: Machine) -> SkateShopView:
	name = "SkateShop"
	_open(layout, m, "SKATE SHOP", Color(0.12, 0.12, 0.14), Color(0.9, 0.55, 0.2))
	_carpets(Color(0.2, 0.2, 0.24), Color(0.3, 0.42, 0.55))
	# decks hung on the side walls, standing on their ends, in rows
	var i := 0
	for lx in [-5.6, 5.6]:
		for lz in [2.5, 3.5, 4.5, 5.5, 6.5, 7.5, 8.5]:
			var at := _at(lx, lz)
			var deck := Node3D.new()
			deck.position = Vector3(at.x, 1.6, at.z)
			deck.rotation.y = atan2(_along.x, _along.y) + (PI / 2.0 if lx < 0.0 else -PI / 2.0)
			add_child(deck)
			Look.box(deck, Vector3(0.22, 0.8, 0.03), Vector3.ZERO, DECKS[i % DECKS.size()])
			Look.box(deck, Vector3(0.12, 0.28, 0.035), Vector3(0, 0.1, 0), DECKS[(i + 3) % DECKS.size()])
			i += 1
	# a low box and a short rail in the middle of the floor, to try the boards on
	_box(Vector3(2.4, 0.4, 1.0), -2.0, 10.5, Color(0.55, 0.52, 0.5))
	_box(Vector3(2.4, 0.06, 0.06), 2.0, 10.5, Color(0.8, 0.8, 0.82), 0.5)
	# the boards for sale, in a stack on the counter side, with their price
	var stand := _at(2.8, _counter_depth())
	for k in 3:
		var deck := Node3D.new()
		deck.position = Vector3(stand.x, 0.15 + k * 0.1, stand.z)
		deck.rotation.y = atan2(_along.x, _along.y) + 0.4 * k
		add_child(deck)
		Look.box(deck, Vector3(0.8, 0.05, 0.22), Vector3.ZERO, DECKS[(k * 2) % DECKS.size()])
	var tag_at := _at(2.8, _counter_depth() - 0.1)
	Look.label3d(self, "SKATEBOARD  $%d" % int(Catalog.base_price("skateboard")), Vector3(tag_at.x, 1.8, tag_at.z), 30, 25.0)
	_lights()
	return self
