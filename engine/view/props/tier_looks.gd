## VIEW PART. What a business looks like as it climbs, by tier (its level): stands for 1 to 3 (MachineView's own stall and
## kiosk, a little bigger each level), committed stalls for 4 to 6 (Stalls: the food and drink trades), trucks and trailers for
## 7 to 9 (Trucks), and above those storefronts (not drawn yet). A level's `look` names its model "<kind>_t<tier>", say
## "bakery_t5"; MachineView asks `has` first and draws it with `build`, else it draws its own stand.
class_name TierLooks
extends RefCounted


## The look of trade `kind` at `tier`.
static func name_of(kind: String, tier: int) -> String:
	return "%s_t%d" % [kind, tier]


## The trade of a look name ("" if it is not one of these).
static func kind_of(look: String) -> String:
	var at := look.rfind("_t")
	return look.substr(0, at) if at > 0 and look.substr(at + 2).is_valid_int() else ""


## The tier of a look name (0 if it is not one of these).
static func tier_of(look: String) -> int:
	return int(look.substr(look.rfind("_t") + 2)) if kind_of(look) != "" else 0


## Is there a model for this look name?
static func has(look: String) -> bool:
	var kind := kind_of(look)
	var tier := tier_of(look)
	return Stalls.has(kind, tier) or Trucks.has(kind, tier)


## Draws the model for a look name into `parent`.
static func build(parent: Node3D, look: String) -> void:
	var kind := kind_of(look)
	var tier := tier_of(look)
	var kit := Kit.new(parent)
	if Stalls.has(kind, tier):
		Stalls.build(kit, kind, tier)
	elif Trucks.has(kind, tier):
		Trucks.build(kit, kind, tier)
	kit.bake(look)
