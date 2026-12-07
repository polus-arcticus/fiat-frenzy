## VIEW PART. How each trade looks, by role (Workers' roles, and the tent keeper): the `look` section of its row in Trades: the
## outfit its worker wears (Outfits), and its badge (RoleIcon): its colour, and the item pictured on it ("" for the two the badge
## draws itself).
class_name RoleLooks
extends RefCounted


## {outfit, colour, item}, or {}.
static func of(role: String) -> Dictionary:
	return Trades.of(role).get("look", {})


## What someone of `role` wears (a builder's work clothes, for a role with nothing of its own).
static func outfit(role: String) -> String:
	return of(role).get("outfit", "builder")
