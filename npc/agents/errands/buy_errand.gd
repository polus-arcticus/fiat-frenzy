## Buying one of something from a stand, and using it up: what answers a bar that is eaten (Drone.BARS).
class_name BuyErrand
extends Errand

var _cls := ""  # the class of goods it is after (ItemDef.cls)


func _init(world: World = null, cls := "") -> void:
	super(world)
	_cls = cls


func id() -> String:
	return _cls


func queued() -> bool:
	return true


func job(d: Drone) -> Dictionary:
	var offer := _w.logistics.supply.best_offer(d, _cls)
	return {} if offer.is_empty() else {"for": _cls, "target": offer.machine, "item": offer.item}


## One item from the shelf through their hands, paying for it.
func complete(d: Drone, job_: Dictionary) -> void:
	var t: Machine = job_.target
	var item: String = job_.item
	var price: float = t.price_of(item)
	if d.wallet < price:
		return
	t.output.move_to(d.carry, item, 1)
	d.wallet -= price
	_w.logistics.pay_supplier(t, price)
	d.carry.take(item, 1)  # and use it
	_use(d, item)


func _use(d: Drone, item: String) -> void:
	_w.needs.eat(d, item)
