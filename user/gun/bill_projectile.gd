## VIEW. A printed bill in flight (see PaperProjectile), or a wad of them, thicker and bigger with the gun's size. One that hits
## a person is delivered by the model (Gun.hit); one that hits the ground or a wall comes down in the street as loose cash
## (Gun.land).
class_name BillProjectile
extends PaperProjectile

const BILL := preload("res://assets/models/bill.glb")

var bill: Bill
var size := 1.0


func launch(b: Bill, w: World, from: Vector3, vel: Vector3, hit_callback: Callable, of_size := 1.0) -> BillProjectile:
	bill = b
	size = of_size
	var model := Node3D.new()
	var notes := mini(roundi(b.value / maxf(w.gun_tree.bill_value(), 1.0)), 6)  # (a wad shows as a few notes stacked)
	for k in maxi(notes, 1):
		var note := Look.model(BILL)
		note.position.y = 0.012 * k
		model.add_child(note)
	model.scale = Vector3.ONE * 0.9 * size
	_start(w, model, from, vel, hit_callback)
	return self


func _scale_at(age: float) -> float:
	return lerpf(0.9, 3.0, clampf(age / 0.3, 0.0, 1.0)) * size  # small at the muzzle, so it doesn't fill the screen


func _deliver(d: Drone) -> void:
	var result := world.gun.hit(bill, d)
	if on_hit.is_valid():
		on_hit.call(d, result)


func _miss(at: Vector2) -> void:
	world.gun.land(bill, at)


func _miss_aboard(v: Vehicle, local: Vector2) -> void:
	world.gun.land_aboard(bill, v, local)
