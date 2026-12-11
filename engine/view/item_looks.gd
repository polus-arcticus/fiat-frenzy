## VIEW. How an item looks wherever it is drawn (a locker's goods, a pit's heap, the bag's pictogram, a miner's badge): its
## colour, what a locker's sign calls it, the vessel it is kept in and the piece it stands on a shelf as. One table for every
## item. An item it does not list still draws, in its class's colour: so a new item needs nothing here to be seen, only to
## be seen well.
class_name ItemLooks
extends RefCounted

const TINTS := {"water": Color(0.54, 0.56, 0.4), "leftovers": Color(0.74, 0.6, 0.34), "scrap": Color(0.58, 0.6, 0.65),
	"metal_scrap": Color(0.66, 0.68, 0.72), "fabric_scrap": Color(0.68, 0.62, 0.74), "electronic_scrap": Color(0.4, 0.62, 0.5),
	"wood_scrap": Color(0.62, 0.46, 0.3), "plastic_scrap": Color(0.9, 0.55, 0.3), "wood": Color(0.52, 0.4, 0.26),
	"plank": Color(0.76, 0.6, 0.4), "trailer": Color(0.45, 0.5, 0.42),
	"coffee_beans": Color(0.4, 0.27, 0.2), "copper": Color(0.78, 0.46, 0.28), "copper_wire": Color(0.85, 0.52, 0.3),
	"steel": Color(0.5, 0.55, 0.62), "magnet": Color(0.78, 0.2, 0.2), "fuel": Color(0.82, 0.3, 0.2),
	"fertilizer": Color(0.76, 0.74, 0.6), "motor": Color(0.35, 0.5, 0.45), "engine": Color(0.3, 0.32, 0.38),
	"iron_ore": Color(0.55, 0.32, 0.26), "copper_ore": Color(0.78, 0.5, 0.3), "coal": Color(0.22, 0.22, 0.24),
	"crude_oil": Color(0.18, 0.2, 0.14), "rare_earth": Color(0.62, 0.44, 0.72), "potash": Color(0.86, 0.55, 0.5),
	"phosphate": Color(0.64, 0.68, 0.34), "coffee": Color(0.5, 0.34, 0.24),
	"fruit": Color(0.8, 0.45, 0.42), "cotton": Color(0.94, 0.93, 0.9), "grain": Color(0.85, 0.73, 0.44),
	"cup_of_water": Color(0.6, 0.8, 0.94), "lemonade": Color(0.94, 0.85, 0.48), "bread": Color(0.84, 0.62, 0.36),
	"grain_bread": Color(0.66, 0.46, 0.28), "old_coat": Color(0.7, 0.6, 0.56), "coat": Color(0.56, 0.66, 0.78),
	"old_skateboard": Color(0.78, 0.56, 0.5), "old_bike": Color(0.58, 0.66, 0.72), "battery": Color(0.55, 0.76, 0.6),
	"compost": Color(0.5, 0.38, 0.28)}
## What an item of a class not in TINTS is drawn in.
const CLASS_TINTS := {"material": Color(0.6, 0.58, 0.54), "food": Color(0.8, 0.6, 0.38), "drink": Color(0.6, 0.8, 0.94),
	"clothes": Color(0.6, 0.6, 0.7), "camping": Color(0.42, 0.55, 0.5), "power": Color(0.3, 0.6, 0.45),
	"light": Color(0.8, 0.62, 0.2), "phone": Color(0.22, 0.24, 0.3), "vehicle": Color(0.58, 0.66, 0.72),
	"board": Color(0.78, 0.56, 0.5), "warmth": Color(0.42, 0.55, 0.78), "document": Color(0.97, 0.94, 0.86)}
const GREY := Color(0.62, 0.62, 0.64)
## What a locker's sign says, where it is not the item's name.
const SIGNS := {"water": "unfiltered water", "cup_of_water": "purified water", "old_skateboard": "skateboards",
	"old_bike": "bikes", "old_coat": "old coats", "coat": "coats", "battery": "batteries", "flashlight": "flashlights"}
## Kept in a barrel, going in (the rest in a crate).
const LIQUIDS := ["water"]
## Standing on a shelf like a bottle (as every drink does).
const CANS := ["battery"]


static func tint(item: String) -> Color:
	if TINTS.has(item):
		return TINTS[item]
	return CLASS_TINTS.get(_class(item), GREY)


static func sign(item: String) -> String:
	return SIGNS.get(item, item.replace("_", " "))


## "barrel" or "crate": what `item` is poured into, going in.
static func vessel_in(item: String) -> String:
	return "barrel" if item in LIQUIDS else "crate"


## "fridge" or "cabinet": what `item` is sold out of.
static func vessel_out(item: String) -> String:
	return "fridge" if _class(item) == "drink" else "cabinet"


## How one of `item` stands on a shelf: "can", "loaf" or "box".
static func piece(item: String) -> String:
	if item in CANS or _class(item) == "drink":
		return "can"
	return "loaf" if _class(item) == "food" else "box"


static func _class(item: String) -> String:
	return Catalog.class_of(item) if Catalog.knows(item) else ""
