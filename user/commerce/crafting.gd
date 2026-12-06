## The hero's crafting, Planet Crafter's: putting things from the bag together into something new, anywhere (the bag screen
## lists the recipes). Free: the cost is the parts, which were bought. One table of recipes; a result that is gear goes into a
## free loadout slot, as anything bought does.
class_name Crafting
extends RefCounted

## What is made -> the parts it takes.
const RECIPES := {
	"charge_bank": {"battery": 2, "solar_panel": 1},  # a solar charge bank: it makes the phone last longer and charge itself (Phone)
}

var _w: World


func _init(world: World) -> void:
	_w = world


func can_craft(item: String) -> bool:
	return RECIPES.has(item) and RECIPES[item].keys().all(func(part): return _w.player.carry.count(part) >= RECIPES[item][part])


## Returns {ok, text}.
func craft(item: String) -> Dictionary:
	if not RECIPES.has(item):
		return {"ok": false, "text": "You can't make that."}
	if not can_craft(item):
		return {"ok": false, "text": "You are missing parts: it takes %s." % parts_text(item)}
	for part in RECIPES[item]:
		_w.player.carry.take(part, RECIPES[item][part])
	var where := _w.loadout.receive(item)
	var name := item.replace("_", " ")
	return {"ok": true, "text": "You make a %s: %s." % [name, "it's in your loadout" if where == "gear" else "it's in your bag (the loadout is full)"]}


## "2 batteries and 1 solar panel".
func parts_text(item: String) -> String:
	var out: Array[String] = []
	for part in RECIPES[item]:
		var n: int = RECIPES[item][part]
		var name := str(part).replace("_", " ")
		if n > 1:
			name = name.trim_suffix("y") + "ies" if name.ends_with("y") else name + "s"
		out.append("%d %s" % [n, name])
	return " and ".join(out)
