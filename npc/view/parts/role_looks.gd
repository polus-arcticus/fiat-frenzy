## VIEW PART. How each trade looks, in one table, by role (Workers' roles, and the tent keeper): the outfit its worker wears
## (Outfits), and its badge (RoleIcon): its colour, and the item pictured on it ("" for the two the badge draws itself).
class_name RoleLooks
extends RefCounted

const TABLE := {
	"bottle_depot": {"outfit": "attendant", "colour": Color(0.28, 0.58, 0.36), "item": "recyclables"},
	"first_aid": {"outfit": "medic", "colour": Color(0.84, 0.24, 0.24), "item": ""},
	"runner": {"outfit": "runner", "colour": Color(0.9, 0.68, 0.14), "item": ""},
	"water_stand": {"outfit": "lemonade", "colour": Color(0.86, 0.78, 0.18), "item": "lemonade"},
	"bakery": {"outfit": "bakery", "colour": Color(0.86, 0.5, 0.2), "item": "bread"},
	"thrift_stall": {"outfit": "thrift", "colour": Color(0.55, 0.36, 0.62), "item": "coat"},
	"scrap_camp": {"outfit": "camp", "colour": Color(0.55, 0.34, 0.24), "item": "skateboard"},
	"electronics_bench": {"outfit": "electronics", "colour": Color(0.17, 0.44, 0.56), "item": "battery"},
	"compost_toilet": {"outfit": "wasteman", "colour": Color(0.36, 0.5, 0.24), "item": "compost"},
	"book_stall": {"outfit": "wizard", "colour": Color(0.28, 0.18, 0.5), "item": "book"},
	"farmer": {"outfit": "farmer", "colour": Color(0.42, 0.52, 0.2), "item": "grain"},
	"grain_gardener": {"outfit": "farmer", "colour": Color(0.42, 0.52, 0.2), "item": "grain"},
	"fruit_gardener": {"outfit": "farmer", "colour": Color(0.72, 0.26, 0.28), "item": "fruit"},
	"tent": {"outfit": "tent", "colour": Color(0.3, 0.46, 0.7), "item": "tent"},
}


static func of(role: String) -> Dictionary:
	return TABLE.get(role, {})


## What someone of `role` wears (a builder's work clothes, for a role with nothing of its own).
static func outfit(role: String) -> String:
	return of(role).get("outfit", "builder")
