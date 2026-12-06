## VIEW. A title's cover (Shelf), drawn from its number alone, so no two look alike and one always looks the same: its colour,
## the device on its front, and where its title band sits.
class_name BookCover
extends RefCounted

const DEVICES := 7


static func colour(n: int) -> Color:
	return Color.from_hsv(fposmod(n * 0.618034, 1.0), 0.55 + 0.1 * (n % 3), 0.45 + 0.09 * (n % 4))


## Paints title `n` over `at` on `on`. `held`: false for one not read yet, a faint place kept for it.
static func paint(on: CanvasItem, at: Rect2, n: int, held := true) -> void:
	if not held:
		on.draw_rect(at, Color(Look.INK, 0.08))
		on.draw_rect(at, Color(Look.INK, 0.25), false, 1.0)
		return
	var ink := Color(0.97, 0.93, 0.8)
	on.draw_rect(at, colour(n))
	on.draw_rect(Rect2(at.position, Vector2(at.size.x * 0.14, at.size.y)), colour(n).darkened(0.35))  # (the spine)
	var w := at.size.x
	var h := at.size.y
	var mid := at.position + Vector2(w * 0.57, h * (0.62 if n % 2 == 0 else 0.38))
	var band := at.position + Vector2(w * 0.28, h * (0.18 if n % 2 == 0 else 0.72))
	on.draw_rect(Rect2(band, Vector2(w * 0.58, maxf(1.0, h * 0.09))), ink)
	var r := w * 0.22
	match n % DEVICES:
		0:
			on.draw_circle(mid, r, ink)
		1:
			on.draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -r * 1.3), mid + Vector2(r, 0), mid + Vector2(0, r * 1.3), mid + Vector2(-r, 0)]), ink)
		2:
			on.draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -r), mid + Vector2(r, r), mid + Vector2(-r, r)]), ink)
		3:
			on.draw_arc(mid, r, 0.0, TAU, 20, ink, maxf(1.0, w * 0.07))
		4:
			for k in 3:
				on.draw_rect(Rect2(mid + Vector2(-r, (k - 1) * r * 0.9), Vector2(r * 2.0, maxf(1.0, h * 0.05))), ink)
		5:
			on.draw_rect(Rect2(mid - Vector2(r, r), Vector2(r, r) * 2.0), ink, false, maxf(1.0, w * 0.07))
		6:
			on.draw_circle(mid + Vector2(-r * 0.6, 0), r * 0.55, ink)
			on.draw_circle(mid + Vector2(r * 0.6, 0), r * 0.55, ink)
	on.draw_rect(at, Look.INK, false, 1.0)
