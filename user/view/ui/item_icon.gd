## VIEW. A small pictogram for an item, drawn in code in the same flat, paper-and-ink style as the HUD:
## a loaf, a cup, a flour sack, a bottle and so on. An item with no picture of its own is a crate in its colour (ItemLooks).
class_name ItemIcon
extends Control

const INK := Look.INK
const RUST := Color(0.55, 0.32, 0.22)  # the old, scrap-built things (a camp's)

var item := ""


func _init(item_id := "", px := 48.0) -> void:
	item = item_id
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var s := minf(size.x, size.y)
	var o := (size - Vector2(s, s)) * 0.5
	match item:
		"grain":  # a tied sheaf
			for k in 3:
				var x := 0.3 + 0.2 * k
				draw_line(o + Vector2(0.5, 0.85) * s, o + Vector2(x, 0.35) * s, INK, s * 0.04)
				_blob(o, s, Vector2(x, 0.3), Vector2(0.09, 0.16), Color(0.86, 0.70, 0.30))
		"metal_scrap":  # a bent grey bar and a bolt
			draw_colored_polygon(PackedVector2Array([o + Vector2(0.14, 0.62) * s, o + Vector2(0.5, 0.3) * s, o + Vector2(0.86, 0.5) * s, o + Vector2(0.8, 0.62) * s, o + Vector2(0.5, 0.48) * s, o + Vector2(0.2, 0.76) * s]), Color(0.62, 0.64, 0.68))
			draw_polyline(PackedVector2Array([o + Vector2(0.14, 0.62) * s, o + Vector2(0.5, 0.3) * s, o + Vector2(0.86, 0.5) * s, o + Vector2(0.8, 0.62) * s, o + Vector2(0.5, 0.48) * s, o + Vector2(0.2, 0.76) * s, o + Vector2(0.14, 0.62) * s]), INK, 2.0)
			draw_circle(o + Vector2(0.72, 0.56) * s, 0.05 * s, Color(0.35, 0.36, 0.4))
		"fabric_scrap":  # a torn purple rag
			var rag := PackedVector2Array([o + Vector2(0.2, 0.3) * s, o + Vector2(0.78, 0.24) * s, o + Vector2(0.84, 0.5) * s, o + Vector2(0.7, 0.58) * s, o + Vector2(0.8, 0.78) * s, o + Vector2(0.28, 0.8) * s, o + Vector2(0.22, 0.56) * s])
			draw_colored_polygon(rag, Color(0.62, 0.42, 0.7))
			draw_polyline(PackedVector2Array([rag[0], rag[1], rag[2], rag[3], rag[4], rag[5], rag[6], rag[0]]), INK, 2.0)
			_line(o, s, Vector2(0.34, 0.42), Vector2(0.62, 0.4), Color(0.85, 0.75, 0.9), 2.0)
		"electronic_scrap":  # a scrap of green circuit board
			draw_rect(Rect2(o + Vector2(0.18, 0.28) * s, Vector2(0.64, 0.46) * s), Color(0.25, 0.55, 0.38))
			draw_rect(Rect2(o + Vector2(0.18, 0.28) * s, Vector2(0.64, 0.46) * s), INK, false, 2.0)
			_line(o, s, Vector2(0.26, 0.44), Vector2(0.5, 0.44), Color(0.9, 0.8, 0.4), 2.0)
			_line(o, s, Vector2(0.5, 0.44), Vector2(0.5, 0.6), Color(0.9, 0.8, 0.4), 2.0)
			draw_rect(Rect2(o + Vector2(0.58, 0.4) * s, Vector2(0.16, 0.16) * s), Color(0.15, 0.17, 0.22))
		"compost":  # a sack of dark earth with a green leaf on it
			draw_colored_polygon(PackedVector2Array([o + Vector2(0.22, 0.85) * s, o + Vector2(0.26, 0.4) * s, o + Vector2(0.36, 0.25) * s, o + Vector2(0.64, 0.25) * s, o + Vector2(0.74, 0.4) * s, o + Vector2(0.78, 0.85) * s]), Color(0.36, 0.26, 0.17))
			_blob(o, s, Vector2(0.5, 0.58), Vector2(0.14, 0.09), Color(0.35, 0.7, 0.3))
			_line(o, s, Vector2(0.4, 0.66), Vector2(0.6, 0.5), INK, 2.0)
		"charge_bank":  # a cell with a little panel on its face
			draw_rect(Rect2(o + Vector2(0.2, 0.3) * s, Vector2(0.6, 0.5) * s), Color(0.3, 0.7, 0.4))
			draw_rect(Rect2(o + Vector2(0.2, 0.3) * s, Vector2(0.6, 0.5) * s), INK, false, 2.0)
			draw_rect(Rect2(o + Vector2(0.42, 0.2) * s, Vector2(0.16, 0.1) * s), Color(0.8, 0.8, 0.82))
			draw_rect(Rect2(o + Vector2(0.28, 0.4) * s, Vector2(0.44, 0.28) * s), Color(0.16, 0.28, 0.55))
			_line(o, s, Vector2(0.5, 0.4), Vector2(0.5, 0.68), Color(0.75, 0.82, 0.95), 1.5)
			_line(o, s, Vector2(0.28, 0.54), Vector2(0.72, 0.54), Color(0.75, 0.82, 0.95), 1.5)
		"solar_panel":  # a tilted slab of blue cells
			var slab := PackedVector2Array([o + Vector2(0.14, 0.7) * s, o + Vector2(0.3, 0.3) * s, o + Vector2(0.88, 0.3) * s, o + Vector2(0.72, 0.7) * s])
			draw_colored_polygon(slab, Color(0.16, 0.28, 0.55))
			draw_polyline(PackedVector2Array([slab[0], slab[1], slab[2], slab[3], slab[0]]), INK, 2.0)
			for k in 1:
				_line(o, s, Vector2(0.28, 0.5), Vector2(0.8, 0.5), Color(0.75, 0.82, 0.95), 1.5)
			_line(o, s, Vector2(0.43, 0.7), Vector2(0.59, 0.3), Color(0.75, 0.82, 0.95), 1.5)
			_line(o, s, Vector2(0.5, 0.7), Vector2(0.5, 0.88), INK, 3.0)
		"battery":  # a cell with its plus
			draw_rect(Rect2(o + Vector2(0.3, 0.3) * s, Vector2(0.4, 0.56) * s), Color(0.3, 0.7, 0.4))
			draw_rect(Rect2(o + Vector2(0.3, 0.3) * s, Vector2(0.4, 0.56) * s), INK, false, 2.0)
			draw_rect(Rect2(o + Vector2(0.42, 0.2) * s, Vector2(0.16, 0.1) * s), Color(0.8, 0.8, 0.82))
			_line(o, s, Vector2(0.5, 0.46), Vector2(0.5, 0.7), INK, 3.0)
			_line(o, s, Vector2(0.38, 0.58), Vector2(0.62, 0.58), INK, 3.0)
		"chip":  # a square with legs
			for k in 4:
				var y := 0.34 + k * 0.12
				_line(o, s, Vector2(0.18, y), Vector2(0.3, y), Color(0.75, 0.75, 0.78), 3.0)
				_line(o, s, Vector2(0.7, y), Vector2(0.82, y), Color(0.75, 0.75, 0.78), 3.0)
			draw_rect(Rect2(o + Vector2(0.3, 0.24) * s, Vector2(0.4, 0.5) * s), Color(0.2, 0.25, 0.32))
			draw_rect(Rect2(o + Vector2(0.3, 0.24) * s, Vector2(0.4, 0.5) * s), INK, false, 2.0)
			draw_circle(o + Vector2(0.38, 0.32) * s, 0.025 * s, Color(0.9, 0.9, 0.9))
		"flashlight":  # a torch: a barrel, a wider head and its beam
			draw_rect(Rect2(o + Vector2(0.14, 0.42) * s, Vector2(0.42, 0.18) * s), Color(0.8, 0.62, 0.2))
			draw_rect(Rect2(o + Vector2(0.56, 0.36) * s, Vector2(0.14, 0.3) * s), Color(0.22, 0.24, 0.3))
			draw_rect(Rect2(o + Vector2(0.14, 0.42) * s, Vector2(0.42, 0.18) * s), INK, false, 2.0)
			for k in [-1, 0, 1]:
				draw_line(o + Vector2(0.74, 0.51 + 0.09 * k) * s, o + Vector2(0.9, 0.51 + 0.2 * k) * s, Color(0.95, 0.8, 0.3), 2.0)
		"cellphone":  # a phone: a screen in a case
			draw_rect(Rect2(o + Vector2(0.32, 0.14) * s, Vector2(0.36, 0.72) * s), Color(0.22, 0.24, 0.3))
			draw_rect(Rect2(o + Vector2(0.32, 0.14) * s, Vector2(0.36, 0.72) * s), INK, false, 2.0)
			draw_rect(Rect2(o + Vector2(0.36, 0.22) * s, Vector2(0.28, 0.5) * s), Color(0.55, 0.8, 0.95))
			draw_circle(o + Vector2(0.5, 0.79) * s, 0.025 * s, Color(0.85, 0.85, 0.88))
		"buggy":  # two wheels under a bench and a canopy
			for x in [0.3, 0.7]:
				draw_arc(o + Vector2(x, 0.72) * s, 0.14 * s, 0.0, TAU, 20, INK, 3.0)
			draw_rect(Rect2(o + Vector2(0.28, 0.5) * s, Vector2(0.44, 0.12) * s), Color(0.72, 0.2, 0.18))
			draw_rect(Rect2(o + Vector2(0.2, 0.2) * s, Vector2(0.6, 0.09) * s), Color(0.98, 0.8, 0.12))
			for x in [0.28, 0.7]:
				_line(o, s, Vector2(x, 0.29), Vector2(x, 0.5), INK, 2.0)
		"fruit":  # a strawberry
			var berry := PackedVector2Array([o + Vector2(0.24, 0.36) * s, o + Vector2(0.76, 0.36) * s, o + Vector2(0.58, 0.84) * s, o + Vector2(0.42, 0.84) * s])
			draw_colored_polygon(berry, Color(0.85, 0.16, 0.2))
			draw_polyline(PackedVector2Array([berry[0], berry[1], berry[2], berry[3], berry[0]]), INK, 2.0)
			for at in [Vector2(0.4, 0.5), Vector2(0.6, 0.5), Vector2(0.5, 0.64)]:
				draw_circle(o + at * s, 0.025 * s, Color(0.98, 0.9, 0.5))
			for x in [0.36, 0.5, 0.64]:
				_line(o, s, Vector2(0.5, 0.36), Vector2(x, 0.24), Color(0.3, 0.6, 0.3), 3.0)
		"cup_of_water":  # a plain cup of clear water
			var glass := PackedVector2Array([o + Vector2(0.26, 0.24) * s, o + Vector2(0.74, 0.24) * s, o + Vector2(0.66, 0.84) * s, o + Vector2(0.34, 0.84) * s])
			draw_colored_polygon(glass, Color(0.78, 0.9, 0.98))
			draw_colored_polygon(PackedVector2Array([o + Vector2(0.28, 0.4) * s, o + Vector2(0.72, 0.4) * s, o + Vector2(0.66, 0.84) * s, o + Vector2(0.34, 0.84) * s]), Color(0.45, 0.7, 0.92))
			draw_polyline(PackedVector2Array([glass[0], glass[1], glass[2], glass[3], glass[0]]), INK, 2.0)
		"cotton":  # a boll
			draw_line(o + Vector2(0.5, 0.88) * s, o + Vector2(0.5, 0.6) * s, RUST, s * 0.05)
			for at in [Vector2(0.37, 0.5), Vector2(0.63, 0.5), Vector2(0.5, 0.34)]:
				_blob(o, s, at, Vector2(0.17, 0.16), Color(0.95, 0.95, 0.92))
		"bread", "grain_bread":  # (a grain loaf: browner, and flecked)
			var grain := item == "grain_bread"
			_blob(o, s, Vector2(0.5, 0.58), Vector2(0.4, 0.24), Color(0.62, 0.40, 0.20) if grain else Color(0.80, 0.56, 0.28))
			for k in 3:
				_line(o, s, Vector2(0.32 + k * 0.17, 0.42), Vector2(0.4 + k * 0.17, 0.62), Color(0.42, 0.26, 0.12) if grain else Color(0.62, 0.4, 0.18), 2.5)
			if grain:
				for at in [Vector2(0.3, 0.66), Vector2(0.48, 0.72), Vector2(0.68, 0.64)]:
					draw_circle(o + at * s, 0.03 * s, Color(0.95, 0.85, 0.55))
		"coffee_beans":  # two beans, each with its crease
			for at in [Vector2(0.38, 0.5), Vector2(0.62, 0.58)]:
				_blob(o, s, at, Vector2(0.17, 0.12), Color(0.4, 0.26, 0.18))
				_line(o, s, at + Vector2(-0.14, 0.0), at + Vector2(0.14, 0.0), Color(0.2, 0.12, 0.08), 2.0)
		"coffee":  # a mug, steaming
			draw_rect(Rect2(o + Vector2(0.24, 0.42) * s, Vector2(0.4, 0.42) * s), Color(0.95, 0.93, 0.86))
			draw_rect(Rect2(o + Vector2(0.24, 0.42) * s, Vector2(0.4, 0.42) * s), INK, false, 2.0)
			draw_rect(Rect2(o + Vector2(0.28, 0.45) * s, Vector2(0.32, 0.08) * s), Color(0.36, 0.22, 0.14))
			draw_arc(o + Vector2(0.64, 0.62) * s, 0.13 * s, -PI / 2.0, PI / 2.0, 12, INK, 2.5)
			for x in [0.34, 0.52]:
				_line(o, s, Vector2(x, 0.34), Vector2(x + 0.06, 0.16), INK, 1.5)
		"lemonade":
			var cup := PackedVector2Array([o + Vector2(0.26, 0.24) * s, o + Vector2(0.74, 0.24) * s, o + Vector2(0.66, 0.84) * s, o + Vector2(0.34, 0.84) * s])
			draw_colored_polygon(cup, Color(0.98, 0.9, 0.35))
			draw_polyline(PackedVector2Array([cup[0], cup[1], cup[2], cup[3], cup[0]]), INK, 2.0)
			_line(o, s, Vector2(0.58, 0.1), Vector2(0.5, 0.5), Color(0.85, 0.3, 0.3), 3.0)
		"bed", "tent":
			var tent := PackedVector2Array([o + Vector2(0.1, 0.8) * s, o + Vector2(0.5, 0.2) * s, o + Vector2(0.9, 0.8) * s])
			draw_colored_polygon(tent, Color(0.42, 0.55, 0.78))
			draw_polyline(PackedVector2Array([tent[0], tent[1], tent[2], tent[0]]), INK, 2.0)
			if item == "tent":  # (the open flap)
				draw_colored_polygon(PackedVector2Array([o + Vector2(0.5, 0.2) * s, o + Vector2(0.62, 0.8) * s, o + Vector2(0.38, 0.8) * s]), Color(0.2, 0.22, 0.3))
		"camp_kit":  # a tarp over a crate
			var tarp := PackedVector2Array([o + Vector2(0.08, 0.78) * s, o + Vector2(0.62, 0.2) * s, o + Vector2(0.92, 0.78) * s])
			draw_colored_polygon(tarp, Color(0.35, 0.5, 0.42))
			draw_polyline(PackedVector2Array([tarp[0], tarp[1], tarp[2]]), INK, 2.0)
			draw_rect(Rect2(o + Vector2(0.3, 0.56) * s, Vector2(0.32, 0.26) * s), RUST)
			draw_rect(Rect2(o + Vector2(0.3, 0.56) * s, Vector2(0.32, 0.26) * s), INK, false, 2.0)
		"barrel_fire":
			draw_rect(Rect2(o + Vector2(0.3, 0.42) * s, Vector2(0.4, 0.44) * s), RUST)
			draw_rect(Rect2(o + Vector2(0.3, 0.42) * s, Vector2(0.4, 0.44) * s), INK, false, 2.0)
			for y in [0.56, 0.72]:
				_line(o, s, Vector2(0.3, y), Vector2(0.7, y), INK, 1.5)
			var flame := PackedVector2Array([o + Vector2(0.34, 0.42) * s, o + Vector2(0.42, 0.22) * s, o + Vector2(0.5, 0.32) * s, o + Vector2(0.56, 0.12) * s, o + Vector2(0.66, 0.42) * s])
			draw_colored_polygon(flame, Color(0.98, 0.62, 0.2))
		"bicycle", "old_bike":
			var frame := Color(0.86, 0.24, 0.2) if item == "bicycle" else RUST
			for cx in [0.28, 0.72]:
				draw_arc(o + Vector2(cx, 0.66) * s, 0.17 * s, 0, TAU, 20, INK, 2.2)
			_line(o, s, Vector2(0.28, 0.66), Vector2(0.48, 0.4), frame, 2.5)
			_line(o, s, Vector2(0.48, 0.4), Vector2(0.72, 0.66), frame, 2.5)
			_line(o, s, Vector2(0.48, 0.4), Vector2(0.62, 0.38), frame, 2.5)
			_line(o, s, Vector2(0.62, 0.38), Vector2(0.72, 0.66), INK, 2.0)
			_line(o, s, Vector2(0.58, 0.3), Vector2(0.68, 0.3), INK, 2.5)
		"old_coat", "coat":
			var cloth := Color(0.55, 0.5, 0.38) if item == "old_coat" else Color(0.25, 0.38, 0.6)
			var body := PackedVector2Array([o + Vector2(0.36, 0.16) * s, o + Vector2(0.64, 0.16) * s, o + Vector2(0.88, 0.34) * s, o + Vector2(0.8, 0.5) * s, o + Vector2(0.7, 0.44) * s, o + Vector2(0.7, 0.86) * s, o + Vector2(0.3, 0.86) * s, o + Vector2(0.3, 0.44) * s, o + Vector2(0.2, 0.5) * s, o + Vector2(0.12, 0.34) * s])
			draw_colored_polygon(body, cloth)
			body.append(body[0])
			draw_polyline(body, INK, 2.0)
			_line(o, s, Vector2(0.5, 0.2), Vector2(0.5, 0.86), INK, 1.5)
			if item == "old_coat":  # a patch
				draw_rect(Rect2(o + Vector2(0.36, 0.56) * s, Vector2(0.1, 0.1) * s), Color(0.7, 0.35, 0.3))
		"skateboard", "old_skateboard":
			var deck := PackedVector2Array([o + Vector2(0.1, 0.5) * s, o + Vector2(0.22, 0.42) * s, o + Vector2(0.78, 0.42) * s, o + Vector2(0.9, 0.5) * s, o + Vector2(0.78, 0.56) * s, o + Vector2(0.22, 0.56) * s])
			draw_colored_polygon(deck, Color(0.9, 0.55, 0.2) if item == "skateboard" else RUST)
			draw_polyline(PackedVector2Array([deck[0], deck[1], deck[2], deck[3], deck[4], deck[5], deck[0]]), INK, 2.0)
			for wx in [0.3, 0.7]:
				draw_circle(o + Vector2(wx, 0.68) * s, 0.07 * s, Color(0.95, 0.95, 0.9))
				draw_arc(o + Vector2(wx, 0.68) * s, 0.07 * s, 0, TAU, 12, INK, 1.6)
		"leftovers":  # a crust, an apple core, a heel of something
			_blob(o, s, Vector2(0.38, 0.58), Vector2(0.22, 0.14), Color(0.85, 0.62, 0.32))
			_blob(o, s, Vector2(0.64, 0.52), Vector2(0.12, 0.18), Color(0.72, 0.82, 0.4))
			_blob(o, s, Vector2(0.52, 0.34), Vector2(0.14, 0.1), Color(0.62, 0.42, 0.26))
		"water":
			_blob(o, s, Vector2(0.5, 0.6), Vector2(0.24, 0.24), Color(0.55, 0.78, 0.95))
			var drop := PackedVector2Array([o + Vector2(0.5, 0.18) * s, o + Vector2(0.66, 0.5) * s, o + Vector2(0.34, 0.5) * s])
			draw_colored_polygon(drop, Color(0.55, 0.78, 0.95))
		"recyclables":  # two bottles
			for x in [0.32, 0.56]:
				draw_rect(Rect2(o + Vector2(x, 0.38) * s, Vector2(0.16, 0.46) * s), Color(0.3, 0.6, 0.35))
				draw_rect(Rect2(o + Vector2(x + 0.04, 0.2) * s, Vector2(0.08, 0.2) * s), Color(0.3, 0.6, 0.35))
		"bottled_water":
			draw_rect(Rect2(o + Vector2(0.34, 0.3) * s, Vector2(0.32, 0.56) * s), Color(0.6, 0.82, 0.96))
			draw_rect(Rect2(o + Vector2(0.43, 0.14) * s, Vector2(0.14, 0.18) * s), Color(0.6, 0.82, 0.96))
			draw_rect(Rect2(o + Vector2(0.42, 0.1) * s, Vector2(0.16, 0.06) * s), Color(0.2, 0.4, 0.8))
		"letter":
			draw_rect(Rect2(o + Vector2(0.14, 0.28) * s, Vector2(0.72, 0.46) * s), Color(0.97, 0.94, 0.86))
			draw_rect(Rect2(o + Vector2(0.14, 0.28) * s, Vector2(0.72, 0.46) * s), INK, false, 2.0)
			_line(o, s, Vector2(0.14, 0.28), Vector2(0.5, 0.54), INK, 2.0)
			_line(o, s, Vector2(0.86, 0.28), Vector2(0.5, 0.54), INK, 2.0)
			_blob(o, s, Vector2(0.5, 0.56), Vector2(0.06, 0.05), Color(0.78, 0.1, 0.12))
		"iron_ore", "copper_ore", "coal", "crude_oil", "rare_earth", "potash", "phosphate":  # a lump of it, in its own colour (a drop for oil)
			var tint := ItemLooks.tint(item)
			if item == "crude_oil":
				draw_colored_polygon(PackedVector2Array([o + Vector2(0.5, 0.18) * s, o + Vector2(0.72, 0.55) * s, o + Vector2(0.64, 0.8) * s, o + Vector2(0.36, 0.8) * s, o + Vector2(0.28, 0.55) * s]), tint)
			else:
				var lump := PackedVector2Array([o + Vector2(0.18, 0.72) * s, o + Vector2(0.26, 0.4) * s, o + Vector2(0.5, 0.26) * s, o + Vector2(0.78, 0.42) * s, o + Vector2(0.84, 0.74) * s])
				draw_colored_polygon(lump, tint)
				draw_polyline(PackedVector2Array([lump[0], lump[1], lump[2], lump[3], lump[4], lump[0]]), INK, 2.0)
				draw_line(o + Vector2(0.4, 0.45) * s, o + Vector2(0.55, 0.65) * s, tint.lightened(0.3), s * 0.04)
		"copper", "steel":  # a bar, and a second behind it
			var bar := ItemLooks.tint(item)
			for k in 2:
				var at := Vector2(0.2 + k * 0.12, 0.62 - k * 0.2)
				draw_colored_polygon(PackedVector2Array([o + at * s, o + (at + Vector2(0.5, 0.0)) * s, o + (at + Vector2(0.42, 0.2)) * s, o + (at + Vector2(-0.06, 0.2)) * s]), bar.lightened(0.12 * k))
				draw_polyline(PackedVector2Array([o + at * s, o + (at + Vector2(0.5, 0.0)) * s, o + (at + Vector2(0.42, 0.2)) * s, o + (at + Vector2(-0.06, 0.2)) * s, o + at * s]), INK, 2.0)
		"copper_wire":  # a coil
			for r in [0.3, 0.2, 0.1]:
				draw_arc(o + Vector2(0.5, 0.5) * s, r * s, 0.0, TAU, 24, ItemLooks.tint(item), s * 0.05)
			draw_line(o + Vector2(0.5, 0.2) * s, o + Vector2(0.86, 0.12) * s, ItemLooks.tint(item), s * 0.04)
		"magnet":  # a horseshoe, red with white tips
			draw_arc(o + Vector2(0.5, 0.5) * s, 0.24 * s, PI, TAU, 16, ItemLooks.tint(item), s * 0.14)
			for x in [0.26, 0.74]:
				draw_line(o + Vector2(x, 0.5) * s, o + Vector2(x, 0.76) * s, ItemLooks.tint(item), s * 0.14)
				draw_line(o + Vector2(x, 0.7) * s, o + Vector2(x, 0.8) * s, Color(0.95, 0.95, 0.95), s * 0.14)
		"fuel":  # a jerrycan
			draw_rect(Rect2(o + Vector2(0.28, 0.3) * s, Vector2(0.44, 0.52) * s), ItemLooks.tint(item))
			draw_rect(Rect2(o + Vector2(0.28, 0.3) * s, Vector2(0.44, 0.52) * s), INK, false, 2.0)
			draw_rect(Rect2(o + Vector2(0.34, 0.2) * s, Vector2(0.14, 0.1) * s), INK)
		"fertilizer":  # a sack
			_blob(o, s, Vector2(0.5, 0.58), Vector2(0.26, 0.3), ItemLooks.tint(item))
			draw_line(o + Vector2(0.36, 0.3) * s, o + Vector2(0.64, 0.3) * s, INK, 2.5)
		"motor":  # a drum with a shaft
			draw_rect(Rect2(o + Vector2(0.2, 0.34) * s, Vector2(0.46, 0.34) * s), ItemLooks.tint(item))
			draw_rect(Rect2(o + Vector2(0.2, 0.34) * s, Vector2(0.46, 0.34) * s), INK, false, 2.0)
			draw_line(o + Vector2(0.66, 0.51) * s, o + Vector2(0.84, 0.51) * s, INK, s * 0.05)
		"engine":  # a block with its pistons up top
			draw_rect(Rect2(o + Vector2(0.2, 0.46) * s, Vector2(0.6, 0.28) * s), ItemLooks.tint(item))
			for x in [0.28, 0.44, 0.6]:
				draw_rect(Rect2(o + Vector2(x, 0.3) * s, Vector2(0.1, 0.16) * s), ItemLooks.tint(item).lightened(0.25))
		"scrap":
			var junk := PackedVector2Array([o + Vector2(0.15, 0.7) * s, o + Vector2(0.3, 0.25) * s, o + Vector2(0.62, 0.38) * s, o + Vector2(0.85, 0.72) * s])
			draw_colored_polygon(junk, Color(0.55, 0.55, 0.6))
		"wood", "plank":  # a log end and its rings; planks, two boards stacked
			if item == "wood":
				_blob(o, s, Vector2(0.5, 0.52), Vector2(0.3, 0.3), ItemLooks.tint(item))
				draw_arc(o + Vector2(0.5, 0.52) * s, 0.16 * s, 0.0, TAU, 20, ItemLooks.tint(item).darkened(0.3), 1.5)
				draw_arc(o + Vector2(0.5, 0.52) * s, 0.07 * s, 0.0, TAU, 12, ItemLooks.tint(item).darkened(0.3), 1.5)
			else:
				for k in 2:
					var board := Rect2(o + Vector2(0.12 + 0.06 * k, 0.58 - 0.2 * k) * s, Vector2(0.7, 0.16) * s)
					draw_rect(board, ItemLooks.tint(item).lightened(0.1 * k))
					draw_rect(board, INK, false, 2.0)
		"wood_scrap":  # splinters
			for k in 3:
				_line(o, s, Vector2(0.2 + 0.12 * k, 0.78), Vector2(0.5 + 0.12 * k, 0.24 + 0.06 * k), ItemLooks.tint(item), s * 0.09)
		"plastic_scrap":  # a crushed bottle
			var crushed := PackedVector2Array([o + Vector2(0.22, 0.62) * s, o + Vector2(0.4, 0.4) * s, o + Vector2(0.56, 0.48) * s, o + Vector2(0.78, 0.3) * s, o + Vector2(0.84, 0.44) * s, o + Vector2(0.6, 0.7) * s, o + Vector2(0.42, 0.62) * s, o + Vector2(0.28, 0.76) * s])
			draw_colored_polygon(crushed, ItemLooks.tint(item))
			crushed.append(crushed[0])
			draw_polyline(crushed, INK, 2.0)
		"trailer":  # a cart: a bed on one wheel, and its drawbar
			draw_rect(Rect2(o + Vector2(0.2, 0.4) * s, Vector2(0.54, 0.22) * s), ItemLooks.tint(item))
			draw_rect(Rect2(o + Vector2(0.2, 0.4) * s, Vector2(0.54, 0.22) * s), INK, false, 2.0)
			_line(o, s, Vector2(0.74, 0.56), Vector2(0.92, 0.62), INK, 3.0)
			draw_arc(o + Vector2(0.46, 0.7) * s, 0.12 * s, 0.0, TAU, 20, INK, 3.0)
		_:  # a crate, in the item's colour or its class's
			draw_rect(Rect2(o + Vector2(0.2, 0.3) * s, Vector2(0.6, 0.5) * s), ItemLooks.tint(item))
			draw_rect(Rect2(o + Vector2(0.2, 0.3) * s, Vector2(0.6, 0.5) * s), INK, false, 2.0)
			_line(o, s, Vector2(0.2, 0.3), Vector2(0.8, 0.8), INK, 1.5)
			_line(o, s, Vector2(0.8, 0.3), Vector2(0.2, 0.8), INK, 1.5)


func _blob(o: Vector2, s: float, centre: Vector2, radii: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for k in 28:
		var a := TAU * k / 28.0
		pts.append(o + (centre + Vector2(cos(a) * radii.x, sin(a) * radii.y)) * s)
	draw_colored_polygon(pts, color)
	pts.append(pts[0])
	draw_polyline(pts, INK, 2.0)


func _line(o: Vector2, s: float, a: Vector2, b: Vector2, color: Color, width: float) -> void:
	draw_line(o + a * s, o + b * s, color, width)
