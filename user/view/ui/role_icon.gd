## VIEW. The badge of a kind of worker (Workers' roles, and the tent keeper): a pictogram of what they do on a paper disc,
## ringed in that trade's colour.
class_name RoleIcon
extends Control

## role -> its colour, and the item pictured for it (ItemIcon; "" for the two drawn here).
const ROLES := {
	"bottle_depot": {"colour": Color(0.28, 0.58, 0.36), "item": "recyclables"},
	"first_aid": {"colour": Color(0.84, 0.24, 0.24), "item": ""},
	"runner": {"colour": Color(0.9, 0.68, 0.14), "item": ""},
	"lemonade_stand": {"colour": Color(0.86, 0.78, 0.18), "item": "lemonade"},
	"bakery": {"colour": Color(0.86, 0.5, 0.2), "item": "bread"},
	"thrift_stall": {"colour": Color(0.55, 0.36, 0.62), "item": "coat"},
	"scrap_camp": {"colour": Color(0.55, 0.34, 0.24), "item": "skateboard"},
	"farmer": {"colour": Color(0.42, 0.52, 0.2), "item": "grain"},
	"tent": {"colour": Color(0.3, 0.46, 0.7), "item": "tent"},
}

var role := ""


func _init(role_id := "", px := 36.0) -> void:
	role = role_id
	custom_minimum_size = Vector2(px, px)
	size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var item: String = ROLES.get(role, {}).get("item", "")
	if item != "":
		var icon := ItemIcon.new(item, px * 0.68)
		icon.position = Vector2(px, px) * 0.16
		icon.size = Vector2(px, px) * 0.68
		add_child(icon)


## The colour of `role_id`'s trade (grey for one with none).
static func colour(role_id: String) -> Color:
	return ROLES.get(role_id, {}).get("colour", Color(0.55, 0.55, 0.55))


func _draw() -> void:
	var s := minf(size.x, size.y)
	var middle := size * 0.5
	draw_circle(middle, s * 0.5, Color(1, 0.98, 0.93))
	draw_arc(middle, s * 0.46, 0, TAU, 32, colour(role), s * 0.09)
	var o := middle - Vector2(s, s) * 0.5
	match role:
		"first_aid":  # a red cross
			draw_rect(Rect2(o + Vector2(0.41, 0.22) * s, Vector2(0.18, 0.56) * s), colour(role))
			draw_rect(Rect2(o + Vector2(0.22, 0.41) * s, Vector2(0.56, 0.18) * s), colour(role))
		"runner":  # a hand cart, loaded
			draw_rect(Rect2(o + Vector2(0.32, 0.26) * s, Vector2(0.2, 0.18) * s), Color(0.55, 0.45, 0.35))
			draw_rect(Rect2(o + Vector2(0.24, 0.42) * s, Vector2(0.46, 0.22) * s), colour(role))
			draw_rect(Rect2(o + Vector2(0.24, 0.42) * s, Vector2(0.46, 0.22) * s), Ui.INK, false, s * 0.04)
			draw_line(o + Vector2(0.7, 0.46) * s, o + Vector2(0.84, 0.32) * s, Ui.INK, s * 0.05)
			for x in [0.33, 0.6]:
				draw_circle(o + Vector2(x, 0.72) * s, s * 0.085, Ui.INK)
