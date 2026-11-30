## VIEW. The bike shop's room (ShopRoomView): bikes on display along the walls. The bike that is for sale stands by the counter
## with its price, until it is bought.
class_name ShopView
extends ShopRoomView

var _for_sale: Node3D
var _tag: Label3D


func setup(layout: Dictionary, m: Machine) -> ShopView:
	name = "BikeShop"
	_open(layout, m, "BIKE SHOP", Color(0.16, 0.34, 0.5), Color(0.95, 0.85, 0.5))
	_carpets(Color(0.3, 0.28, 0.3), Color(0.62, 0.3, 0.28), 0.04)
	# bikes on display along the side walls
	var i := 0
	for lx in [-5.5, 5.5]:
		for lz in [3.0, 6.0, 9.0]:
			if lx > 0.0 and lz > 6.5:
				continue
			_display(lx, lz, BikeModel.FRAMES[i % BikeModel.FRAMES.size()], PI / 2.0 if lx < 0.0 else -PI / 2.0)
			i += 1
	# the one for sale, by the counter
	var for_sale_at := _at(2.8, _counter_depth())
	_for_sale = BikeModel.build(BikeModel.FRAMES[0])
	_for_sale.position = for_sale_at
	_for_sale.rotation.y = atan2(_along.x, _along.y) + PI
	add_child(_for_sale)
	var tag_at := _at(2.8, _counter_depth() - 0.1)
	_tag = Look.label3d(self, "FOR SALE  $%d" % int(Catalog.bike_price()), Vector3(tag_at.x, 1.8, tag_at.z), 30, 25.0)
	_lights()
	return self


func _process(_delta: float) -> void:
	var on := shop.stock() >= 1
	_for_sale.visible = on
	_tag.visible = on


func _display(lx: float, lz: float, paint: Color, yaw_offset: float) -> void:
	var b := BikeModel.build(paint)
	var p := _at(lx, lz)
	b.position = Vector3(p.x, 0.04, p.z)
	b.rotation.y = atan2(_along.x, _along.y) + yaw_offset
	add_child(b)
